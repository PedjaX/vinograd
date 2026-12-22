package store

import (
	"context"
	"math"
	"os"
	"testing"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/models"
)

func TestForecastRuns(t *testing.T) {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	s, err := Open(ctx, url)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	if _, err := s.DB.Exec(ctx, `DROP SCHEMA public CASCADE; CREATE SCHEMA public`); err != nil {
		t.Fatal(err)
	}
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err := s.EnsureStation(ctx, "ST"); err != nil {
		t.Fatal(err)
	}
	if last, err := s.LastForecast(ctx, "ST"); err != nil || !last.IsZero() {
		t.Fatalf("last = %v %v", last, err)
	}
	at := time.Date(2026, 12, 22, 15, 0, 0, 0, time.UTC)
	r := forecast.Run{IssuedAt: at, Source: "45.1738,20.2166,140"}
	for i := range 3 {
		h := models.NaNHour(at.Add(time.Duration(i) * time.Hour))
		h.TempC, h.RH, h.WindMS = 1.5+float64(i), 90, 2.5
		if i > 0 {
			h.RainMM = 0.5
		}
		r.Hours = append(r.Hours, h)
	}
	for range 2 { // the second time changes nothing
		if err := s.SaveForecast(ctx, "ST", r); err != nil {
			t.Fatal(err)
		}
	}
	if last, err := s.LastForecast(ctx, "ST"); err != nil || !last.Equal(at) {
		t.Fatalf("last = %v %v", last, err)
	}
	rs, err := s.Forecasts(ctx, "ST", r.Source, at.Add(-time.Hour))
	if err != nil || len(rs) != 1 || len(rs[0].Hours) != 3 {
		t.Fatalf("runs = %+v %v", rs, err)
	}
	h := rs[0].Hours
	if !h[1].TS.Equal(at.Add(time.Hour)) || h[1].TempC != 2.5 || h[1].RH != 90 || h[1].RainMM != 0.5 || h[1].WindMS != 2.5 || !math.IsNaN(h[0].RainMM) {
		t.Fatalf("hours = %+v", h)
	}
	if rs, _ := s.Forecasts(ctx, "ST", "other", at.Add(-time.Hour)); len(rs) != 0 {
		t.Fatal("forecasts for another position must not be mixed in")
	}
}
