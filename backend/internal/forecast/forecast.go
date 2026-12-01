// Package forecast fetches a 5-day weather forecast for the station position
// from Open-Meteo (free, no key). FieldClimate's own forecast can replace it
// later behind the same function.
package forecast

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"sync"
	"time"
)

// Day is one forecast day.
type Day struct {
	Date      time.Time
	TMinC     float64
	TMaxC     float64
	RainMM    float64
	WindMaxMS float64
}

// Client fetches and caches the forecast.
type Client struct {
	BaseURL string // default https://api.open-meteo.com/v1/forecast
	HTTP    *http.Client
	TTL     time.Duration // how long a fetched forecast is reused (default 1 h)

	mu    sync.Mutex
	key   string
	at    time.Time
	cache []Day
}

const Days = 5

// Get returns the forecast from today on, in loc.
func (c *Client) Get(ctx context.Context, lat, lon float64, loc *time.Location) ([]Day, error) {
	key := fmt.Sprintf("%.3f,%.3f,%s", lat, lon, loc)
	ttl := c.TTL
	if ttl == 0 {
		ttl = time.Hour
	}
	c.mu.Lock()
	if c.key == key && time.Since(c.at) < ttl {
		d := c.cache
		c.mu.Unlock()
		return d, nil
	}
	c.mu.Unlock()

	base := c.BaseURL
	if base == "" {
		base = "https://api.open-meteo.com/v1/forecast"
	}
	q := url.Values{}
	q.Set("latitude", strconv.FormatFloat(lat, 'f', 4, 64))
	q.Set("longitude", strconv.FormatFloat(lon, 'f', 4, 64))
	q.Set("daily", "temperature_2m_min,temperature_2m_max,precipitation_sum,wind_speed_10m_max")
	q.Set("wind_speed_unit", "ms")
	q.Set("timezone", loc.String())
	q.Set("forecast_days", strconv.Itoa(Days))
	hc := c.HTTP
	if hc == nil {
		hc = &http.Client{Timeout: 15 * time.Second}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, base+"?"+q.Encode(), nil)
	if err != nil {
		return nil, err
	}
	resp, err := hc.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("forecast: HTTP %d", resp.StatusCode)
	}
	var body struct {
		Daily struct {
			Time []string   `json:"time"`
			Min  []*float64 `json:"temperature_2m_min"`
			Max  []*float64 `json:"temperature_2m_max"`
			Rain []*float64 `json:"precipitation_sum"`
			Wind []*float64 `json:"wind_speed_10m_max"`
		} `json:"daily"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&body); err != nil {
		return nil, fmt.Errorf("forecast: %w", err)
	}
	d := body.Daily
	val := func(xs []*float64, i int) float64 {
		if i < len(xs) && xs[i] != nil {
			return *xs[i]
		}
		return 0
	}
	var out []Day
	for i, ts := range d.Time {
		t, err := time.ParseInLocation(time.DateOnly, ts, loc)
		if err != nil {
			return nil, fmt.Errorf("forecast: date %q: %w", ts, err)
		}
		if i >= len(d.Min) || d.Min[i] == nil || i >= len(d.Max) || d.Max[i] == nil {
			continue
		}
		out = append(out, Day{Date: t, TMinC: *d.Min[i], TMaxC: *d.Max[i], RainMM: val(d.Rain, i), WindMaxMS: val(d.Wind, i)})
	}
	c.mu.Lock()
	c.key, c.at, c.cache = key, time.Now(), out
	c.mu.Unlock()
	return out, nil
}
