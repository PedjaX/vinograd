package parcel

import (
	"math"
	"testing"
	"time"
)

func TestPlantingVines(t *testing.T) {
	p := Planting{Rows: 40, RowLengthM: 100, RowSpacingM: 2.8, VineSpacingM: 0.8}
	if v := p.Vines(); v != 40*125 {
		t.Fatalf("vines = %d", v)
	}
	if v := (Planting{Rows: 1, RowLengthM: 100}).Vines(); v != 0 {
		t.Fatalf("no vine spacing: vines = %d", v)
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
