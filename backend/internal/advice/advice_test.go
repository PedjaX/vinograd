package advice

import (
	"math"
	"strings"
	"testing"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/parcel"
)

var now = time.Date(2026, 6, 10, 9, 0, 0, 0, time.UTC)

func series(n int, f func(i int, ts time.Time) models.Hour) []models.Hour {
	start := now.Add(-time.Duration(n) * time.Hour)
	out := make([]models.Hour, n)
	for i := range out {
		ts := start.Add(time.Duration(i) * time.Hour)
		h := f(i, ts)
		h.TS = ts
		out[i] = h
	}
	return out
}

func dry(i int, ts time.Time) models.Hour {
	return models.Hour{TempC: 15 + 8*math.Sin(float64(ts.Hour())/24*2*math.Pi), RH: 60, RainMM: 0, LeafWetMin: 0}
}

func budbreak() []journal.Entry {
	return []journal.Entry{{BlockID: "b", Kind: journal.Observation, Start: now.AddDate(0, 0, -40), Phenophase: PhaseBudbreak}}
}

func risk(a Assessment, d string) string {
	for _, r := range a.Risks {
		if r.Disease == d {
			return r.Level
		}
	}
	return "?"
}

func assertTranslated(t *testing.T, a Assessment) {
	t.Helper()
	c := i18n.MustLoad()
	msgs := []i18n.Message{a.Action.Title, a.Action.Reason}
	msgs = append(msgs, a.Notes...)
	for _, r := range a.Risks {
		msgs = append(msgs, r.Why...)
	}
	for _, m := range msgs {
		for _, lang := range []string{"sr-Latn", "en"} {
			if txt := c.T(lang, m); txt == m.Key || strings.Contains(txt, "{") {
				t.Errorf("%s: message %q not translated or missing a parameter: %q", lang, m.Key, txt)
			}
		}
	}
}

func TestDormantInWinter(t *testing.T) {
	winter := time.Date(2026, 12, 1, 18, 0, 0, 0, time.UTC)
	a := Assess(Input{Now: winter, BlockID: "b", Hours: series(48, dry)})
	if a.Phase != PhaseDormant || a.Action.Kind != "none" {
		t.Fatalf("got phase %q action %q", a.Phase, a.Action.Kind)
	}
	if len(a.Notes) == 0 || a.Notes[0].Key != "advice.note.no_phase" {
		t.Fatal("must ask for the phenophase")
	}
	assertTranslated(t, a)
}

func TestDryWeatherLowRisk(t *testing.T) {
	a := Assess(Input{Now: now, BlockID: "b", Journal: budbreak(), Hours: series(30*24, dry)})
	for _, d := range []string{models.DiseaseDowny, models.DiseasePowdery, models.DiseaseGreyMould} {
		if risk(a, d) != "low" {
			t.Errorf("%s = %s in dry weather", d, risk(a, d))
		}
	}
	if a.Action.Kind != "none" || a.GDDSinceBudbreak <= 0 {
		t.Fatalf("action %+v gdd %v", a.Action, a.GDDSinceBudbreak)
	}
	assertTranslated(t, a)
}

// Two days ago: 15 mm rain on a warm day, wet night → 3-10 primary infection,
// and a long wet period → ascospores and botrytis conditions.
func wetSpell(i int, ts time.Time) models.Hour {
	h := dry(i, ts)
	if ts.After(now.Add(-56*time.Hour)) && ts.Before(now.Add(-36*time.Hour)) {
		h.TempC, h.RH, h.RainMM, h.LeafWetMin = 19, 98, 0.8, 60
	}
	return h
}

func TestWetSpellRaisesRiskAndAdvisesCopper(t *testing.T) {
	a := Assess(Input{Now: now, BlockID: "b", Journal: budbreak(), Hours: series(30*24, wetSpell)})
	if risk(a, models.DiseaseDowny) == "low" {
		t.Fatalf("downy must be raised after 3-10 conditions: %+v", a.Risks)
	}
	if risk(a, models.DiseasePowdery) == "low" {
		t.Fatalf("powdery ascospore infection expected: %+v", a.Risks)
	}
	if a.Action.Kind != "spray" || a.Action.Product != ProductCopperSulphur {
		t.Fatalf("both mildews raised: expected copper + sulphur, got %+v", a.Action)
	}
	assertTranslated(t, a)
}

func TestProtectionAndCopperBudget(t *testing.T) {
	j := append(budbreak(), journal.Entry{BlockID: "b", Kind: journal.Protection, Start: now.Add(-60 * time.Hour),
		Products: []journal.Product{{Name: "bakar", DoseHa: 2, CopperShare: 0.5}}})
	// Copper applied before the wet spell, but the spell brought 16 mm: still protected (< 25 mm).
	a := Assess(Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, wetSpell)})
	// Copper still covers downy mildew; powdery mildew is not covered by copper.
	if a.Action.Kind != "spray" || a.Action.Product != ProductSulphur {
		t.Fatalf("expected sulphur only (copper still protects), got %+v", a.Action)
	}
	// With copper + sulphur applied, both are covered: just keep watching.
	j[len(j)-1].Products[0].Name = "bakar_sumpor"
	a = Assess(Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, wetSpell)})
	if a.Action.Kind != "monitor" {
		t.Fatalf("expected monitor, got %+v", a.Action)
	}
	assertTranslated(t, a)

	// Budget used up: no copper proposed.
	used := []parcel.CopperApplication{{Date: now.AddDate(-1, 0, 0), ProductKgHa: 55.5, CopperShare: 0.5}}
	a = Assess(Input{Now: now, BlockID: "b", Journal: budbreak(), Hours: series(30*24, wetSpell), Copper: used})
	if strings.Contains(a.Action.Product, "bakar") {
		t.Fatalf("copper must not be proposed over budget: %+v", a.Action)
	}
	assertTranslated(t, a)
}

func TestSulphurTooHot(t *testing.T) {
	hot := func(i int, ts time.Time) models.Hour {
		// Long run of 6+ hours at 21–30 °C every day → Gubler-Thomas high; one hour at 33 °C today.
		h := models.Hour{TempC: 18, RH: 50, LeafWetMin: 0, RainMM: 0}
		if ts.Hour() >= 10 && ts.Hour() < 18 {
			h.TempC = 26
		}
		if ts.After(now.Add(-3 * time.Hour)) {
			h.TempC = 33
		}
		return h
	}
	j := []journal.Entry{{BlockID: "b", Kind: journal.Observation, Start: now.AddDate(0, 0, -20), Phenophase: PhaseFruitSet}}
	a := Assess(Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, hot)})
	if risk(a, models.DiseasePowdery) != "high" {
		t.Fatalf("powdery = %s", risk(a, models.DiseasePowdery))
	}
	if a.Action.Product != ProductKHCO3 {
		t.Fatalf("above 30 °C sulphur must give way to bicarbonate: %+v", a.Action)
	}
	assertTranslated(t, a)
}

func TestCovers(t *testing.T) {
	if !Covers(journal.Product{Name: "bakar_sumpor"}, models.DiseasePowdery) || !Covers(journal.Product{Name: "bakar_sumpor"}, models.DiseaseDowny) {
		t.Fatal("copper+sulphur covers both mildews")
	}
	if Covers(journal.Product{Name: "sumpor"}, models.DiseaseDowny) {
		t.Fatal("sulphur does not protect against downy mildew")
	}
}

func TestGreyMouldAtVeraison(t *testing.T) {
	j := []journal.Entry{{BlockID: "b", Kind: journal.Observation, Start: now.AddDate(0, 0, -5), Phenophase: PhaseVeraison},
		// both mildews covered by a recent copper + sulphur pass
		{BlockID: "b", Kind: journal.Protection, Start: now.Add(-60 * time.Hour), Products: []journal.Product{{Name: "bakar_sumpor", DoseHa: 1, CopperShare: 0.2}}}}
	a := Assess(Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, wetSpell)})
	if risk(a, models.DiseaseGreyMould) != "high" {
		t.Fatalf("grey mould = %s", risk(a, models.DiseaseGreyMould))
	}
	if a.Action.Product != ProductBiological {
		t.Fatalf("expected biological botrytis product, got %+v", a.Action)
	}
	assertTranslated(t, a)
}

func TestReasonsAreUnique(t *testing.T) {
	m := i18n.M("risk.downy_mildew.primary_310")
	got := uniqueMessages([]i18n.Message{m, i18n.M("risk.downy_mildew.oil_spots"), m})
	if len(got) != 2 {
		t.Fatalf("duplicates kept: %+v", got)
	}
}

func TestReportLabelsTranslated(t *testing.T) {
	c := i18n.MustLoad()
	keys := map[string]bool{}
	for _, k := range c.Keys() {
		keys[k] = true
	}
	want := []string{"level.low", "level.medium", "level.high",
		"event.primary_310", "event.secondary", "event.ascospore", "event.botrytis_infection"}
	for _, p := range []string{PhaseDormant, PhaseBudbreak, PhaseShoots, PhaseFlowering, PhaseFruitSet, PhaseVeraison, PhaseHarvest} {
		want = append(want, "phase."+p)
	}
	for _, k := range want {
		if !keys[k] {
			t.Errorf("missing translation key %s", k)
		}
	}
}

func TestLastYearMarksDoNotCount(t *testing.T) {
	spring := time.Date(2027, 5, 10, 9, 0, 0, 0, time.UTC)
	old := []journal.Entry{
		{BlockID: "b", Kind: journal.Observation, Start: time.Date(2026, 4, 12, 0, 0, 0, 0, time.UTC), Phenophase: PhaseBudbreak},
		{BlockID: "b", Kind: journal.Observation, Start: time.Date(2026, 9, 20, 0, 0, 0, 0, time.UTC), Phenophase: PhaseHarvest},
	}
	a := Assess(Input{Now: spring, BlockID: "b", Journal: old})
	if a.Phase != PhaseBudbreak || len(a.Notes) == 0 || a.Notes[0].Key != "advice.note.no_phase" {
		t.Fatalf("last year's harvest must not count this spring: phase %q notes %v", a.Phase, a.Notes)
	}
	if a.GDDSinceBudbreak != 0 {
		t.Fatalf("GDD counted from last year's budbreak: %v", a.GDDSinceBudbreak)
	}
}

func TestShootsMarkReplacesEstimate(t *testing.T) {
	// Budbreak 3 days ago: the heat sum is far below ShootGDD, so without the
	// shoots mark the 3-10 rule is not yet applied.
	j := []journal.Entry{{BlockID: "b", Kind: journal.Observation, Start: now.AddDate(0, 0, -3), Phenophase: PhaseBudbreak}}
	if shootsReadyFor(Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, dry)}) {
		t.Fatal("3 days after budbreak shoots must not be estimated 10 cm long")
	}
	j = append(j, journal.Entry{BlockID: "b", Kind: journal.Observation, Start: now.AddDate(0, 0, -1), Phenophase: PhaseShoots})
	in := Input{Now: now, BlockID: "b", Journal: j, Hours: series(30*24, dry)}
	if !shootsReadyFor(in) {
		t.Fatal("marked shoots must count as 10 cm")
	}
	if a := Assess(in); a.Phase != PhaseShoots {
		t.Fatalf("phase = %q", a.Phase)
	}
}

func shootsReadyFor(in Input) bool {
	a := Assess(in)
	return shootsReady(in, a.Phase, a.GDDSinceBudbreak)
}
