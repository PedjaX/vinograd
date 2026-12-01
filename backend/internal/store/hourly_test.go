package store

import (
	"context"
	"math"
	"os"
	"testing"
	"time"
)

func TestHourlySeries(t *testing.T) {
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
	h := time.Date(2026, 6, 1, 8, 0, 0, 0, time.UTC)
	temp := Sensor{Code: 506, Ch: 1, Name: "HC Air temperature", Unit: "°C"}
	rh := Sensor{Code: 507, Ch: 1, Name: "HC Relative humidity", Unit: "%"}
	rain := Sensor{Code: 6, Ch: 5, Name: "Precipitation", Unit: "mm"}
	leaf := Sensor{Code: 4, Ch: 6, Name: "Leaf Wetness", Unit: "min"}
	wind := Sensor{Code: 5, Ch: 1, Name: "Wind speed", Unit: "m/s"}
	bat := Sensor{Code: 7, Ch: 1, Name: "Battery", Unit: "mV"}
	var ms []Measurement
	for i := 0; i < 4; i++ { // four 15-minute records in the 08:00 hour
		ts := h.Add(time.Duration(i) * 15 * time.Minute)
		ms = append(ms,
			Measurement{temp, "avg", ts, 10 + float64(i)},
			Measurement{temp, "max", ts, 99},
			Measurement{rh, "avg", ts, 90},
			Measurement{rain, "sum", ts, 0.5},
			Measurement{leaf, "time", ts, 15},
			Measurement{wind, "avg", ts, 2},
			Measurement{wind, "max", ts, 3 + float64(i)},
			Measurement{bat, "last", ts, 6.4},
		)
	}
	if _, err := s.InsertMeasurements(ctx, "ST", ms); err != nil {
		t.Fatal(err)
	}
	hs, err := s.HourlySeries(ctx, "ST", h.Add(-time.Hour), h.Add(2*time.Hour))
	if err != nil {
		t.Fatal(err)
	}
	if len(hs) != 3 {
		t.Fatalf("hours = %d", len(hs))
	}
	if !math.IsNaN(hs[0].TempC) || !math.IsNaN(hs[2].RainMM) {
		t.Fatalf("hours without data must be NaN: %+v", hs)
	}
	got := hs[1]
	if got.TempC != 11.5 || got.RH != 90 || got.RainMM != 2 || got.LeafWetMin != 60 {
		t.Fatalf("08:00 hour = %+v", got)
	}
	if got.WindMS != 2 || got.WindMaxMS != 6 || math.Abs(got.BatteryV-6.4) > 1e-9 || !math.IsNaN(got.SolarW) {
		t.Fatalf("wind/battery = %+v", got)
	}
}
