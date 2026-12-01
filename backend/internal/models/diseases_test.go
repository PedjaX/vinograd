package models

import (
	"math"
	"testing"
	"time"
)

var h0 = time.Date(2026, 6, 1, 0, 0, 0, 0, time.UTC)

// hours builds n hours starting at start with the given values.
func hours(start time.Time, n int, temp, rh, rain, wetMin float64) []Hour {
	out := make([]Hour, n)
	for i := range out {
		out[i] = Hour{TS: start.Add(time.Duration(i) * time.Hour), TempC: temp, RH: rh, RainMM: rain, LeafWetMin: wetMin}
	}
	return out
}

func TestIncubationDays(t *testing.T) {
	if d := IncubationDays(24); d != 4 {
		t.Fatalf("24 °C: %v", d)
	}
	if d := IncubationDays(14.5); math.Abs(d-11.75) > 1e-9 {
		t.Fatalf("14.5 °C: %v", d)
	}
	if !math.IsInf(IncubationDays(8), 1) || !math.IsInf(IncubationDays(31), 1) {
		t.Fatal("no development expected outside 10–29 °C")
	}
	days := []Day{{MeanTempC: 24}, {MeanTempC: 24}, {MeanTempC: 24}, {MeanTempC: 24}, {MeanTempC: 24}}
	if done, _ := Incubation(days, 0); done != 3 {
		t.Fatalf("4 days at 24 °C must finish on day index 3, got %d", done)
	}
	if done, p := Incubation(days[:2], 0); done != -1 || p != 50 {
		t.Fatalf("partial: %d %v", done, p)
	}
}

func TestDaysAndWetPeriods(t *testing.T) {
	hs := append(hours(h0, 10, 18, 98, 0.5, 60), hours(h0.Add(10*time.Hour), 14, 24, 60, 0, 0)...)
	ds := Days(hs, time.UTC)
	if len(ds) != 1 || ds[0].WetHours != 10 || math.Abs(ds[0].RainMM-5) > 1e-9 || ds[0].MinTempC != 18 || ds[0].MaxTempC != 24 {
		t.Fatalf("day = %+v", ds[0])
	}
	if g := ds[0].GDD(); g != 11 {
		t.Fatalf("GDD = %v", g)
	}
	ps := WetPeriods(hs)
	if len(ps) != 1 || ps[0].Hours != 10 || ps[0].MeanTempC != 18 {
		t.Fatalf("periods = %+v", ps)
	}
	// Without a leaf sensor RH ≥ 90% counts as wet.
	nos := hours(h0, 5, 15, 92, 0, math.NaN())
	if ps := WetPeriods(nos); len(ps) != 1 || ps[0].Hours != 5 {
		t.Fatalf("RH fallback: %+v", ps)
	}
	// A single dry hour does not split a period, two do.
	gap := append(append(hours(h0, 3, 15, 95, 0, 60), hours(h0.Add(3*time.Hour), 1, 15, 70, 0, 0)...), hours(h0.Add(4*time.Hour), 3, 15, 95, 0, 60)...)
	if ps := WetPeriods(gap); len(ps) != 1 || ps[0].Hours != 6 {
		t.Fatalf("one-hour gap: %+v", ps)
	}
}

func TestSecondaryInfections(t *testing.T) {
	// Night: 5 h at 14 °C, RH 98%: sporulation completes in the 4th hour (56 degree-hours).
	// Leaves stay wet 8 more hours at 16 °C: wetness after sporulation ≥ 100 degree-hours → high.
	hs := append(hours(h0, 5, 14, 98, 0, 60), hours(h0.Add(5*time.Hour), 8, 16, 97, 0, 60)...)
	hs = append(hs, hours(h0.Add(13*time.Hour), 3, 22, 60, 0, 0)...)
	ev := SecondaryInfections(hs)
	if len(ev) != 1 || ev[0].Level != High {
		t.Fatalf("events = %+v", ev)
	}
	// Too dry: RH 80% never sporulates.
	if ev := SecondaryInfections(hours(h0, 12, 18, 80, 0, 60)); len(ev) != 0 {
		t.Fatalf("expected none, got %+v", ev)
	}
}

func TestAscosporeInfections(t *testing.T) {
	wet := WetPeriod{Start: h0, End: h0.Add(10 * time.Hour), Hours: 10, MeanTempC: 14, RainMM: 4}
	if ev := AscosporeInfections([]WetPeriod{wet}); len(ev) != 1 || ev[0].Level != Medium {
		t.Fatalf("got %+v", ev)
	}
	wet.RainMM = 1
	if ev := AscosporeInfections([]WetPeriod{wet}); len(ev) != 0 {
		t.Fatal("too little rain must not release ascospores")
	}
	wet.RainMM, wet.MeanTempC = 4, 8
	if ev := AscosporeInfections([]WetPeriod{wet}); len(ev) != 0 {
		t.Fatal("too cold")
	}
}

func TestBroome(t *testing.T) {
	if i := BroomeIndex(24, 20); i < 0.9 {
		t.Fatalf("24 h at 20 °C should be near certain infection, got %v", i)
	}
	if i := BroomeIndex(4, 20); i > 0.1 {
		t.Fatalf("4 h should be low, got %v", i)
	}
	if BroomeIndex(16, 20) <= BroomeIndex(16, 30) {
		t.Fatal("20 °C must be more favourable than 30 °C")
	}
	ev := BotrytisInfections([]WetPeriod{{Hours: 16, MeanTempC: 20}, {Hours: 6, MeanTempC: 20}})
	if len(ev) != 1 || ev[0].Level != High {
		t.Fatalf("events = %+v", ev)
	}
}
