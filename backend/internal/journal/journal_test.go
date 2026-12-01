package journal

import (
	"math"
	"testing"
	"time"
	"vinograd/backend/internal/i18n"
)

var t0 = time.Date(2026, 6, 1, 7, 0, 0, 0, time.UTC)

func sample() []Entry {
	return []Entry{
		{ID: "1", BlockID: "zelenika", Kind: Pruning, Start: t0.AddDate(0, -4, 0)},
		{ID: "2", BlockID: "zelenika", Kind: Protection, Start: t0, Target: "plamenjaca",
			Products: []Product{{Name: "bakar-hidroksid 50%", DoseHa: 1.5, CopperShare: 0.5, Organic: true, PHIDays: 21}}},
		{ID: "3", BlockID: "zelenika", Kind: Fertilizing, Start: t0.AddDate(0, -2, 0),
			Products: []Product{{Name: "zgoreli stajnjak", DoseHa: 2000, NShare: 0.02, Organic: true}}},
		{ID: "4", BlockID: "panonija", Kind: Protection, Start: t0, Target: "pepelnica",
			Products: []Product{{Name: "sumpor 80%", DoseHa: 3, Organic: true, PHIDays: 5}}},
	}
}

func TestValidate(t *testing.T) {
	if err := (Entry{BlockID: "b", Kind: Protection, Start: t0}).Validate(); err == nil {
		t.Fatal("protection without products must fail")
	}
	if err := (Entry{BlockID: "b", Kind: Pruning, Start: t0, End: t0.Add(-time.Hour)}).Validate(); err == nil {
		t.Fatal("end before start must fail")
	}
	if err := sample()[1].Validate(); err != nil {
		t.Fatal(err)
	}
}

func TestProtection(t *testing.T) {
	e := sample()
	dry := func(_, _ time.Time) float64 { return 3 }
	wet := func(_, _ time.Time) float64 { return 30 }

	if s := ProtectionStatus(e, "zelenika", "plamenjaca", t0.AddDate(0, 0, 3), dry); !s.Protected {
		t.Fatalf("expected protected, got %+v", s)
	}
	if s := ProtectionStatus(e, "zelenika", "plamenjaca", t0.AddDate(0, 0, 3), wet); s.Protected || s.Message.Key != "protection.washed_off" {
		t.Fatalf("expected washed off, got %+v", s)
	}
	if s := ProtectionStatus(e, "zelenika", "plamenjaca", t0.AddDate(0, 0, 12), dry); s.Protected {
		t.Fatalf("expected expired, got %+v", s)
	}
	if s := ProtectionStatus(e, "zelenika", "pepelnica", t0.AddDate(0, 0, 1), dry); s.Protected {
		t.Fatalf("copper against downy mildew must not count for powdery mildew, got %+v", s)
	}
}

func TestTotalsAndHarvest(t *testing.T) {
	e := sample()
	tot := YearTotals(e, "zelenika", 2026)
	if math.Abs(tot.CopperKgHa-0.75) > 1e-9 || math.Abs(tot.NitrogenKgHa-40) > 1e-9 {
		t.Fatalf("totals = %+v", tot)
	}
	if got := HarvestAllowedFrom(e, "zelenika"); !got.Equal(t0.AddDate(0, 0, 21)) {
		t.Fatalf("harvest from = %v", got)
	}
	if l := LastOf(e, "zelenika", Pruning); l == nil || l.ID != "1" {
		t.Fatalf("last pruning = %+v", l)
	}
	tl := Timeline(e, "zelenika")
	if len(tl) != 3 || tl[0].ID != "2" || tl[2].ID != "1" {
		t.Fatalf("timeline order wrong: %+v", tl)
	}
}

func TestEveryKindHasLabel(t *testing.T) {
	c := i18n.MustLoad()
	keys := map[string]bool{}
	for _, k := range c.Keys() {
		keys[k] = true
	}
	for _, k := range AllKinds {
		if !keys[k.Label().Key] {
			t.Errorf("missing translation key %s", k.Label().Key)
		}
	}
}
