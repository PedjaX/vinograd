// Package forecast fetches a 5-day weather forecast for the station position
// from Open-Meteo (free, no key). FieldClimate's own forecast can replace it
// later behind the same function.
package forecast

import (
	"context"
	"encoding/json"
	"fmt"
	"math"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"sync"
	"time"

	"vinograd/backend/internal/models"
)

// Day is one forecast day.
type Day struct {
	Date      time.Time
	TMinC     float64
	TMaxC     float64
	RainMM    float64
	WindMaxMS float64
	Sky       Sky // the day's dominant weather, from the WMO weather code
}

// Now is the weather at the moment (from the same request as the days).
type Now struct {
	Sky   Sky
	Night bool
}

// Forecast is the answer of one request: the days and the weather now.
type Forecast struct {
	Days  []Day
	Hours []models.Hour // hourly values for the disease models, from local midnight today
	Now   *Now          // nil when Open-Meteo did not send it

	At     time.Time // when it was fetched
	Source string    // position and height it was asked for: "45.1738,20.2166,140"
}

// Leaf wetness is not in the forecast, so it is estimated: an hour is wet when
// it rains or the air is nearly saturated.
const (
	WetRainMM = 0.2
	WetRH     = models.WetRHFallback
)

// hour builds a model hour; a missing temperature or humidity stays NaN.
func hour(ts time.Time, temp, rh, rain float64) models.Hour {
	h := models.NaNHour(ts)
	h.TempC, h.RH, h.RainMM, h.Forecast = temp, rh, rain, true
	h.LeafWetMin = leafWet(rh, rain)
	return h
}

// leafWet estimates the wet minutes of an hour; NaN when the humidity is unknown.
func leafWet(rh, rain float64) float64 {
	switch {
	case rain >= WetRainMM || rh >= WetRH: // false for NaN
		return 60
	case !math.IsNaN(rh):
		return 0
	}
	return math.NaN()
}

// Sky is what the app draws as the weather icon.
type Sky string

const (
	Unknown Sky = ""
	Clear   Sky = "clear"
	Partly  Sky = "partly" // mainly clear or partly cloudy
	Cloudy  Sky = "cloudy" // overcast
	Fog     Sky = "fog"
	Rain    Sky = "rain" // drizzle, rain, showers
	Snow    Sky = "snow"
	Storm   Sky = "storm" // thunderstorm
)

// SkyOf maps a WMO weather code (as Open-Meteo sends it) to a Sky.
func SkyOf(code *float64) Sky {
	if code == nil {
		return Unknown
	}
	switch c := int(*code); {
	case c == 0:
		return Clear
	case c == 1 || c == 2:
		return Partly
	case c == 3:
		return Cloudy
	case c == 45 || c == 48:
		return Fog
	case c >= 51 && c <= 67, c >= 80 && c <= 82:
		return Rain
	case c >= 71 && c <= 77, c == 85 || c == 86:
		return Snow
	case c >= 95 && c <= 99:
		return Storm
	}
	return Unknown
}

// Client fetches and caches the forecast.
type Client struct {
	BaseURL string // default https://api.open-meteo.com/v1/forecast
	HTTP    *http.Client
	TTL     time.Duration // how long a fetched forecast is reused (default 1 h)

	// Point is used instead of the position given to Get: the nearest grid point
	// of the weather model can lie on the wrong side of a hill. nil = as given.
	Point *Point
	// ElevationM is the real height of the station, to which the temperature is
	// adjusted; nil = Open-Meteo's terrain height at the requested position.
	ElevationM *float64

	mu    sync.Mutex
	key   string
	at    time.Time
	cache Forecast
}

const Days = 5

// Point is a position in degrees.
type Point struct{ Lat, Lon float64 }

// ParsePoint reads "45.173836,20.216644".
func ParsePoint(s string) (Point, error) {
	a, b, ok := strings.Cut(s, ",")
	lat, err1 := strconv.ParseFloat(strings.TrimSpace(a), 64)
	lon, err2 := strconv.ParseFloat(strings.TrimSpace(b), 64)
	// Written as "not inside" so that NaN is refused too.
	if !ok || err1 != nil || err2 != nil || !(math.Abs(lat) <= 90) || !(math.Abs(lon) <= 180) {
		return Point{}, fmt.Errorf("forecast: %q is not a position (latitude,longitude)", s)
	}
	return Point{lat, lon}, nil
}

// Get returns the forecast from today on, in loc, and the weather now.
func (c *Client) Get(ctx context.Context, lat, lon float64, loc *time.Location) (Forecast, error) {
	if c.Point != nil {
		lat, lon = c.Point.Lat, c.Point.Lon
	}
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
	if c.ElevationM != nil {
		q.Set("elevation", strconv.FormatFloat(*c.ElevationM, 'f', -1, 64))
	}
	q.Set("daily", "temperature_2m_min,temperature_2m_max,precipitation_sum,wind_speed_10m_max,weather_code")
	q.Set("hourly", "temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m,wind_gusts_10m,shortwave_radiation")
	q.Set("current", "weather_code,is_day")
	q.Set("wind_speed_unit", "ms")
	q.Set("timezone", loc.String())
	q.Set("forecast_days", strconv.Itoa(Days))
	hc := c.HTTP
	if hc == nil {
		hc = &http.Client{Timeout: 15 * time.Second}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, base+"?"+q.Encode(), nil)
	if err != nil {
		return Forecast{}, err
	}
	resp, err := hc.Do(req)
	if err != nil {
		return Forecast{}, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return Forecast{}, fmt.Errorf("forecast: HTTP %d", resp.StatusCode)
	}
	var body struct {
		UTCOffset int `json:"utc_offset_seconds"`
		Hourly    struct {
			Time []string   `json:"time"`
			Temp []*float64 `json:"temperature_2m"`
			RH   []*float64 `json:"relative_humidity_2m"`
			Rain []*float64 `json:"precipitation"`
			Wind []*float64 `json:"wind_speed_10m"`
			Gust []*float64 `json:"wind_gusts_10m"`
			Sun  []*float64 `json:"shortwave_radiation"`
		} `json:"hourly"`
		Daily struct {
			Time []string   `json:"time"`
			Min  []*float64 `json:"temperature_2m_min"`
			Max  []*float64 `json:"temperature_2m_max"`
			Rain []*float64 `json:"precipitation_sum"`
			Wind []*float64 `json:"wind_speed_10m_max"`
			Code []*float64 `json:"weather_code"`
		} `json:"daily"`
		Current *struct {
			Code  *float64 `json:"weather_code"`
			IsDay *float64 `json:"is_day"`
		} `json:"current"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&body); err != nil {
		return Forecast{}, fmt.Errorf("forecast: %w", err)
	}
	d := body.Daily
	val := func(xs []*float64, i int) float64 {
		if i < len(xs) && xs[i] != nil {
			return *xs[i]
		}
		return 0
	}
	out := Forecast{At: time.Now(), Source: q.Get("latitude") + "," + q.Get("longitude") + "," + q.Get("elevation")}
	if cur := body.Current; cur != nil && cur.Code != nil {
		out.Now = &Now{Sky: SkyOf(cur.Code), Night: cur.IsDay != nil && *cur.IsDay == 0}
	}
	for i, ts := range d.Time {
		t, err := time.ParseInLocation(time.DateOnly, ts, loc)
		if err != nil {
			return Forecast{}, fmt.Errorf("forecast: date %q: %w", ts, err)
		}
		if i >= len(d.Min) || d.Min[i] == nil || i >= len(d.Max) || d.Max[i] == nil {
			continue
		}
		var code *float64
		if i < len(d.Code) {
			code = d.Code[i]
		}
		out.Days = append(out.Days, Day{Date: t, TMinC: *d.Min[i], TMaxC: *d.Max[i], RainMM: val(d.Rain, i), WindMaxMS: val(d.Wind, i), Sky: SkyOf(code)})
	}
	hv := func(xs []*float64, i int) float64 {
		if i < len(xs) && xs[i] != nil {
			return *xs[i]
		}
		return math.NaN()
	}
	for i, ts := range body.Hourly.Time {
		t, err := time.Parse("2006-01-02T15:04", ts)
		if err != nil {
			return Forecast{}, fmt.Errorf("forecast: hour %q: %w", ts, err)
		}
		// Open-Meteo's precipitation is the sum of the preceding hour, so the rain
		// of the hour starting at t is in the next value. The same goes for the
		// highest gust and the mean radiation.
		h := hour(t.Add(-time.Duration(body.UTCOffset)*time.Second),
			hv(body.Hourly.Temp, i), hv(body.Hourly.RH, i), hv(body.Hourly.Rain, i+1))
		h.WindMS, h.WindMaxMS, h.SolarW = hv(body.Hourly.Wind, i), hv(body.Hourly.Gust, i+1), hv(body.Hourly.Sun, i+1)
		out.Hours = append(out.Hours, h)
	}
	c.mu.Lock()
	c.key, c.at, c.cache = key, out.At, out
	c.mu.Unlock()
	return out, nil
}
