package store

import (
	"testing"
	"time"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
)

// The highest risk of the day stays, and it is found whatever the case of the variety.
func TestRiskDays(t *testing.T) {
	s, ctx := freshStore(t)
	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil {
		t.Fatal(err)
	}
	day := time.Date(2026, 6, 9, 23, 0, 0, 0, time.UTC)
	k := NewRiskKey(journal.Place{Vineyard: p.ID, Variety: "Panonija"}, models.DiseaseDowny, day)
	for _, r := range []models.DayRisk{{Level: models.High, Fresh: true}, {Level: models.Low}} {
		if err := s.SaveRisks(ctx, map[RiskKey]models.DayRisk{k: r}); err != nil {
			t.Fatal(err)
		}
	}
	got, err := s.Risks(ctx, p.VineyardID, day)
	if err != nil {
		t.Fatal(err)
	}
	same := NewRiskKey(journal.Place{Vineyard: p.ID, Variety: "panonija "}, models.DiseaseDowny, day)
	if len(got) != 1 || got[same] != (models.DayRisk{Level: models.High, Fresh: true}) {
		t.Fatalf("risks = %+v", got)
	}
	if got, _ := s.Risks(ctx, p.VineyardID, day.AddDate(0, 0, 1)); len(got) != 0 {
		t.Fatalf("older days = %+v", got)
	}
}
