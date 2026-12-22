package api

import (
	"context"
	"encoding/json"
	"testing"
	"time"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/store"
)

func TestAccuracyByVariety(t *testing.T) {
	s, fs := setup(t)
	fs.vineyard.Parcels[0].Varieties = []string{"Sremska zelenika", "Panonija"}
	h := s.Handler()
	get := func() AccuracyJSON {
		rec := do(t, h, "GET", "/api/accuracy", "")
		if rec.Code != 200 {
			t.Fatalf("accuracy: %d %s", rec.Code, rec.Body)
		}
		var a AccuracyJSON
		json.Unmarshal(rec.Body.Bytes(), &a)
		return a
	}
	if a := get(); a.Year != 0 || a.Places == nil || len(a.Places) != 0 {
		t.Fatalf("empty = %+v", a)
	}

	// 70 days at 15 °C with 12 mm of rain on 29 May.
	fs.hours = nil
	end := s.now()
	for ts := end.AddDate(0, 0, -70).Truncate(time.Hour); ts.Before(end); ts = ts.Add(time.Hour) {
		hr := models.NaNHour(ts.UTC())
		hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin = 15, 60, 0, 0
		if l := ts.In(loc); l.Month() == 5 && l.Day() == 29 && l.Hour() == 12 {
			hr.RainMM = 12
		}
		fs.hours = append(fs.hours, hr)
	}
	for _, b := range []string{
		`{"kind":"zapazanje","date":"2026-05-01","phase":"lastari"}`,
		`{"kind":"zapazanje","date":"2026-06-09","symptoms":[{"disease":"downy_mildew","amount":"few"},{"disease":"grey_mould","amount":"none"}],"places":[{"vineyard":1,"variety":"Panonija"}]}`,
		`{"kind":"zapazanje","date":"2025-06-09","symptoms":[{"disease":"downy_mildew","amount":"many"}]}`,
	} {
		if rec := do(t, h, "POST", "/api/journal", b); rec.Code != 201 {
			t.Fatalf("add: %d %s", rec.Code, rec.Body)
		}
	}
	a := get()
	if a.Year != 2026 || len(a.Places) != 1 || a.Places[0].Variety != "Panonija" || len(a.Places[0].Checks) != 2 {
		t.Fatalf("accuracy = %+v", a)
	}
	for _, c := range a.Places[0].Checks {
		switch c.Disease {
		case "downy_mildew":
			if c.Verdict != "hit" || c.Level != "medium" || c.RiskFrom == nil || *c.RiskFrom != "2026-05-29" || c.Amount != "few" {
				t.Fatalf("downy = %+v", c)
			}
		case "grey_mould":
			if c.Verdict != "quiet" || c.RiskFrom != nil {
				t.Fatalf("grey = %+v", c)
			}
		}
	}
	if d := a.Diseases[0]; d.Disease != "downy_mildew" || d.Hits != 1 || d.Hint != "few" {
		t.Fatalf("scores = %+v", a.Diseases)
	}

	// Today's risk is recorded for each variety, and a recorded day is what counts.
	if err := s.keepRisks(context.Background()); err != nil {
		t.Fatal(err)
	}
	pa := journal.Place{Vineyard: 1, Variety: "Panonija"}
	if _, ok := fs.risks[store.NewRiskKey(pa, "downy_mildew", s.now())]; !ok || len(fs.risks) != 6 {
		t.Fatalf("recorded = %+v", fs.risks)
	}
	fs.risks[store.NewRiskKey(pa, "grey_mould", time.Date(2026, 5, 24, 0, 0, 0, 0, loc))] = models.DayRisk{Level: models.High, Fresh: true}
	for _, c := range get().Places[0].Checks {
		if c.Disease == "grey_mould" && c.Verdict != "false_alarm" {
			t.Fatalf("recorded risk ignored: %+v", c)
		}
	}

	for _, bad := range []string{
		`{"kind":"rezidba","date":"2026-06-09","symptoms":[{"disease":"downy_mildew","amount":"few"}]}`,
		`{"kind":"zapazanje","date":"2026-06-09","symptoms":[{"disease":"rak","amount":"few"}]}`,
		`{"kind":"zapazanje","date":"2026-06-09","symptoms":[{"disease":"downy_mildew","amount":"5"}]}`,
		`{"kind":"zapazanje","date":"2026-06-09","symptoms":[{"disease":"downy_mildew","amount":"few"},{"disease":"downy_mildew","amount":"none"}]}`,
	} {
		if rec := do(t, h, "POST", "/api/journal", bad); rec.Code != 400 {
			t.Fatalf("%s: want 400, got %d", bad, rec.Code)
		}
	}
}
