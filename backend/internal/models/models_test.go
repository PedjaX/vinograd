package models

import (
	"testing"
	"time"
)

func day(n int, mean, rain float64, hourly ...float64) Day {
	return Day{Date: time.Date(2026, 5, n, 0, 0, 0, 0, time.UTC), MeanTempC: mean, RainMM: rain, HourlyTempC: hourly}
}

func TestRule310(t *testing.T) {
	days := []Day{day(1, 12, 4), day(2, 12, 7), day(3, 9, 15), day(4, 14, 0)}
	shoots := func(d time.Time) float64 {
		if d.Day() >= 2 {
			return 12
		}
		return 5
	}
	got := Rule310(days, shoots)
	want := []bool{false, true, false, true} // day 2: 4+7=11 mm; day 3 too cold; day 4: 15+0 mm in 48 h
	for i := range want {
		if got[i] != want[i] {
			t.Fatalf("day %d: got %v want %v", i+1, got[i], want[i])
		}
	}
}

func warm() []float64 {
	h := make([]float64, 24)
	for i := range h {
		h[i] = 18
	}
	for i := 10; i < 18; i++ { // 8 h at 25 °C
		h[i] = 25
	}
	return h
}

func cool() []float64 {
	h := make([]float64, 24)
	for i := range h {
		h[i] = 15
	}
	return h
}

func hot() []float64 {
	h := warm()
	h[19] = 34
	return h
}

func TestGublerThomas(t *testing.T) {
	days := []Day{
		day(1, 20, 0, warm()...),
		day(2, 20, 0, warm()...),
		day(3, 20, 0, warm()...), // start: 60
		day(4, 20, 0, warm()...), // 80
		day(5, 15, 0, cool()...), // 70
		day(6, 22, 0, hot()...),  // qualifies but too hot: 60
		day(7, 20, 0, warm()...), // 80
		day(8, 20, 0, warm()...), // 100
		day(9, 20, 0, warm()...), // capped 100
	}
	got := GublerThomas(days)
	want := []int{0, 0, 60, 80, 70, 60, 80, 100, 100}
	for i := range want {
		if got[i] != want[i] {
			t.Fatalf("day %d: got %d want %d (all: %v)", i+1, got[i], want[i], got)
		}
	}
}
