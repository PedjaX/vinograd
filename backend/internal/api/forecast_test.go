package api

import (
	"context"
	"encoding/json"
	"errors"
	"testing"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/models"
)

// clockForecast says 5 °C more than the station of setup measures.
type clockForecast struct {
	s     *Server
	fs    *fakeStore
	calls int
	err   error
}

func (c *clockForecast) Get(context.Context, float64, float64, *time.Location) (forecast.Forecast, error) {
	c.calls++
	if c.err != nil {
		return forecast.Forecast{}, c.err
	}
	at := c.s.now()
	l := at.In(loc)
	f := forecast.Forecast{At: at, Source: "a"}
	first := time.Date(l.Year(), l.Month(), l.Day(), 0, 0, 0, 0, loc)
	for i := range 120 {
		h := models.NaNHour(first.Add(time.Duration(i) * time.Hour).UTC())
		h.TempC, h.RH, h.RainMM, h.LeafWetMin, h.Forecast = 25, 70, 0, 0, true
		f.Hours = append(f.Hours, h)
	}
	for i := range 5 {
		f.Days = append(f.Days, forecast.Day{Date: first.AddDate(0, 0, i), TMinC: 25, TMaxC: 25})
	}
	return f, nil
}

func TestForecastKeptAndCorrected(t *testing.T) {
	s, fs := setup(t)
	end := s.now()
	fs.hours = nil
	clock := end.AddDate(0, 0, -20)
	for h := clock.Truncate(time.Hour); h.Before(end); h = h.Add(time.Hour) {
		hr := models.NaNHour(h.UTC())
		hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin = 20, 70, 0, 0
		fs.hours = append(fs.hours, hr)
	}
	s.Now = func() time.Time { return clock }
	fc := &clockForecast{s: s, fs: fs}
	s.Forecast = fc
	get := func() (w WeatherJSON) {
		t.Helper()
		rec := do(t, s.Handler(), "GET", "/api/weather", "")
		if err := json.Unmarshal(rec.Body.Bytes(), &w); err != nil || rec.Code != 200 {
			t.Fatalf("%d %v", rec.Code, err)
		}
		return w
	}
	keepUntil := func(to time.Time) {
		for ; !clock.After(to); clock = clock.Add(keepCheck) {
			if err := s.keepForecast(context.Background()); err != nil {
				t.Fatal(err)
			}
		}
		clock = to
	}
	keepUntil(end.AddDate(0, 0, -15))
	if n := len(fs.runs); n != 41 { // every 3 h for 5 days
		t.Fatalf("stored %d forecasts", n)
	}
	if w := get(); w.ForecastFit == nil || w.ForecastFit.Temp || w.ForecastFit.TempErr != nil || w.Forecast[1].TMax != 25 {
		t.Fatalf("early: %+v %+v", w.ForecastFit, w.Forecast)
	}
	keepUntil(end)
	w := get()
	if f := w.ForecastFit; f == nil || !f.Temp || f.Humidity || *f.TempErr != 5 || w.Forecast[1].TMax >= 22 {
		t.Fatalf("late: %+v %+v", w.ForecastFit, w.Forecast)
	}
	// What is stored stays as it arrived.
	if fs.runs[len(fs.runs)-1].Hours[30].TempC != 25 {
		t.Fatal("a corrected forecast was stored")
	}
	n := len(fs.runs)
	fc.err = errors.New("offline")
	clock = clock.Add(4 * time.Hour)
	if s.keepForecast(context.Background()) == nil || len(fs.runs) != n {
		t.Fatal("a failed request must be reported and stored nothing")
	}
}
