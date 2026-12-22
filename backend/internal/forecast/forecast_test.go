package forecast

import (
	"context"
	"math"
	"net/http"
	"net/http/httptest"
	"net/url"
	"testing"
	"time"
)

func TestGet(t *testing.T) {
	calls := 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls++
		if r.URL.Query().Get("timezone") != "Europe/Belgrade" || r.URL.Query().Get("wind_speed_unit") != "ms" {
			t.Errorf("query = %s", r.URL.RawQuery)
		}
		w.Write([]byte(`{"daily":{"time":["2026-12-02","2026-12-03"],
			"temperature_2m_min":[-1.5,null],"temperature_2m_max":[4.2,6],
			"precipitation_sum":[0.4,null],"wind_speed_10m_max":[3.1,2],"weather_code":[61,3]},
			"utc_offset_seconds":3600,
			"hourly":{"time":["2026-12-02T00:00","2026-12-02T01:00","2026-12-02T02:00"],
			"temperature_2m":[1,2,null],"relative_humidity_2m":[80,95,70],"precipitation":[9,0.5,0],
			"wind_speed_10m":[2,3,4],"wind_gusts_10m":[9,5,6],"shortwave_radiation":[0,20,30]},
			"current":{"weather_code":2,"is_day":0}}`))
	}))
	defer srv.Close()
	loc, _ := time.LoadLocation("Europe/Belgrade")
	c := &Client{BaseURL: srv.URL}
	d, err := c.Get(context.Background(), 45.1, 19.8, loc)
	if err != nil {
		t.Fatal(err)
	}
	if len(d.Days) != 1 || d.Days[0].TMinC != -1.5 || d.Days[0].RainMM != 0.4 || d.Days[0].Date.Day() != 2 || d.Days[0].Sky != Rain {
		t.Fatalf("days = %+v", d.Days)
	}
	if d.Now == nil || d.Now.Sky != Partly || !d.Now.Night {
		t.Fatalf("now = %+v", d.Now)
	}
	if d.Source != "45.1000,19.8000," || time.Since(d.At) > time.Minute {
		t.Fatalf("source %q at %v", d.Source, d.At)
	}
	if len(d.Hours) != 3 {
		t.Fatalf("hours = %+v", d.Hours)
	}
	// Local midnight is 23:00 UTC; the 0.5 mm sent for 01:00 fell from 00:00 to 01:00.
	if h := d.Hours[0]; !h.TS.Equal(time.Date(2026, 12, 1, 23, 0, 0, 0, time.UTC)) || h.TempC != 1 || h.RainMM != 0.5 || h.WindMS != 2 || !h.Wet() || !h.Forecast {
		t.Fatalf("first hour = %+v", h)
	}
	// Wind is the value at the hour; gusts and radiation are of the preceding hour, as rain.
	if h := d.Hours[0]; h.WindMS != 2 || h.WindMaxMS != 5 || h.SolarW != 20 {
		t.Fatalf("wind and sun = %+v", h)
	}
	if h := d.Hours[1]; h.RainMM != 0 || !h.Wet() {
		t.Fatalf("humid hour = %+v", h)
	}
	if h := d.Hours[2]; !math.IsNaN(h.TempC) || !math.IsNaN(h.RainMM) || h.Wet() {
		t.Fatalf("missing values must stay missing: %+v", h)
	}
	if _, err := c.Get(context.Background(), 45.1, 19.8, loc); err != nil || calls != 1 {
		t.Fatalf("second call must use the cache (calls %d, %v)", calls, err)
	}
}

func TestSkyOf(t *testing.T) {
	for code, want := range map[float64]Sky{0: Clear, 1: Partly, 2: Partly, 3: Cloudy, 45: Fog, 53: Rain, 66: Rain, 81: Rain, 73: Snow, 86: Snow, 95: Storm, 99: Storm, 42: Unknown} {
		if got := SkyOf(&code); got != want {
			t.Errorf("SkyOf(%v) = %q, want %q", code, got, want)
		}
	}
	if SkyOf(nil) != Unknown {
		t.Error("nil code must be unknown")
	}
}

func TestPointAndElevation(t *testing.T) {
	var got url.Values
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		got = r.URL.Query()
		w.Write([]byte(`{}`))
	}))
	defer srv.Close()
	if _, err := (&Client{BaseURL: srv.URL}).Get(context.Background(), 45.16467, 20.20703, time.UTC); err != nil {
		t.Fatal(err)
	}
	if got.Get("latitude") != "45.1647" || got.Has("elevation") {
		t.Fatalf("default query = %v", got)
	}
	p, err := ParsePoint("45.173836, 20.216644")
	if err != nil {
		t.Fatal(err)
	}
	h := 140.0
	if _, err := (&Client{BaseURL: srv.URL, Point: &p, ElevationM: &h}).Get(context.Background(), 45.16467, 20.20703, time.UTC); err != nil {
		t.Fatal(err)
	}
	if got.Get("latitude") != "45.1738" || got.Get("longitude") != "20.2166" || got.Get("elevation") != "140" {
		t.Fatalf("query = %v", got)
	}
	for _, bad := range []string{"", "45.17", "95,20", "a,b", "NaN,20"} {
		if _, err := ParsePoint(bad); err == nil {
			t.Errorf("ParsePoint(%q) must fail", bad)
		}
	}
}
