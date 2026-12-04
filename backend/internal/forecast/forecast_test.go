package forecast

import (
	"context"
	"net/http"
	"net/http/httptest"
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
