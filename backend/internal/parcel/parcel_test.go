package parcel

import (
	"math"
	"testing"
	"time"
)

func TestParseLatLon(t *testing.T) {
	p, err := ParseLatLon(" 45.25510, 19.84520 ")
	if err != nil || p.Lat != 45.2551 || p.Lon != 19.8452 {
		t.Fatalf("got %+v, %v", p, err)
	}
	for _, bad := range []string{"45.2", "a, b", "95, 19"} {
		if _, err := ParseLatLon(bad); err == nil {
			t.Errorf("expected error for %q", bad)
		}
	}
}

func TestPlantingArea(t *testing.T) {
	p := Planting{Rows: 40, RowLengthM: 100, RowSpacingM: 2.8, VineSpacingM: 0.8}
	a, err := p.AreaM2()
	if err != nil || a != 11200 {
		t.Fatalf("area = %v, %v", a, err)
	}
	if v := p.Vines(); v != 40*125 {
		t.Fatalf("vines = %d", v)
	}
	if _, err := (Planting{}).AreaM2(); err == nil {
		t.Fatal("expected error")
	}
}

func TestPolygonAreaSquare(t *testing.T) {
	// ~100 m × ~100 m square near Sremski Karlovci (45.2° N).
	lat, lon := 45.2, 19.9
	dLat := 100 / 111195.0
	dLon := 100 / (111195.0 * math.Cos(lat*math.Pi/180))
	a, err := PolygonAreaM2([]Point{{lat, lon}, {lat, lon + dLon}, {lat + dLat, lon + dLon}, {lat + dLat, lon}})
	if err != nil {
		t.Fatal(err)
	}
	if math.Abs(a-10000) > 50 {
		t.Fatalf("area = %.1f m², want ≈ 10000", a)
	}
}

func TestCopperBudget(t *testing.T) {
	d := func(y, m int) time.Time { return time.Date(y, time.Month(m), 1, 0, 0, 0, 0, time.UTC) }
	apps := []CopperApplication{
		{Date: d(2019, 5), ProductKgHa: 2, CopperShare: 0.5}, // outside window for 2026
		{Date: d(2020, 5), ProductKgHa: 4, CopperShare: 0.5}, // 2.0
		{Date: d(2026, 5), ProductKgHa: 3, CopperShare: 0.5}, // 1.5
	}
	asOf := d(2026, 12)
	if got := CopperUsedKgHa(apps, asOf); math.Abs(got-3.5) > 1e-9 {
		t.Fatalf("used = %v", got)
	}
	if got := CopperRemainingKgHa(apps, asOf); math.Abs(got-24.5) > 1e-9 {
		t.Fatalf("remaining = %v", got)
	}
}
