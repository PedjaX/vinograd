package advice

import (
	"reflect"
	"testing"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/parcel"
)

// ahead builds forecast hours from now (09:00 on 10 June) to the end of 14 June.
func ahead(f func(ts time.Time) models.Hour) []models.Hour {
	var out []models.Hour
	for ts := now; ts.Before(time.Date(2026, 6, 15, 0, 0, 0, 0, time.UTC)); ts = ts.Add(time.Hour) {
		h := f(ts)
		h.TS, h.Forecast = ts, true
		out = append(out, h)
	}
	return out
}

func dryAhead(ts time.Time) models.Hour { return dry(0, ts) }

// Rain all day on the 13th.
func rainOn13(ts time.Time) models.Hour {
	h := dry(0, ts)
	if ts.Day() == 13 {
		h.TempC, h.RH, h.RainMM, h.LeafWetMin = 17, 97, 0.7, 60
	}
	return h
}

func outlook(t *testing.T, in Input, fc []models.Hour) *Outlook {
	t.Helper()
	before := Assess(in)
	o := Forecast(in, before, fc)
	if !reflect.DeepEqual(before, Assess(in)) {
		t.Fatal("the outlook must not change today's assessment")
	}
	if o != nil && o.Warning != nil {
		a := Assessment{Action: o.Warning.Action, Notes: o.Warning.Why}
		for _, d := range o.Days {
			a.Risks = append(a.Risks, d.Risks...)
		}
		assertTranslated(t, a)
	}
	return o
}

func date(day int) time.Time { return time.Date(2026, 6, day, 0, 0, 0, 0, time.UTC) }

func input() Input {
	return Input{Now: now, BlockID: "b", Journal: budbreak(), Hours: series(30*24, dry)}
}

func TestOutlookDry(t *testing.T) {
	o := outlook(t, input(), ahead(dryAhead))
	if o == nil || len(o.Days) != 5 || o.Warning != nil {
		t.Fatalf("outlook = %+v", o)
	}
	for _, d := range o.Days {
		for _, r := range d.Risks {
			if r.Level != "low" {
				t.Errorf("%s %s = %s", d.Date, r.Disease, r.Level)
			}
		}
	}
}

func TestOutlookWarnsBeforeRain(t *testing.T) {
	in := input()
	if a := Assess(in); risk(a, models.DiseaseDowny) != "low" || a.Action.Kind != "none" {
		t.Fatalf("today must be calm: %+v", a)
	}
	o := outlook(t, in, ahead(rainOn13))
	w := o.Warning
	if w == nil || !w.Date.Equal(date(13)) || !w.ActBy.Equal(date(12)) {
		t.Fatalf("warning = %+v", w)
	}
	// The same rain brings downy mildew (3-10) and powdery mildew ascospores.
	if w.Action.Product != ProductCopperSulphur {
		t.Fatalf("action = %+v", w.Action)
	}
	if l := o.Days[2].Risks[0].Level; l != "low" {
		t.Fatalf("downy the day before the rain = %s", l)
	}
	if l := o.Days[3].Risks[0].Level; l != "medium" {
		t.Fatalf("downy on the rainy day = %s", l)
	}
}

func TestOutlookActsBeforeEarlierShower(t *testing.T) {
	fc := ahead(func(ts time.Time) models.Hour {
		h := rainOn13(ts)
		if ts.Day() == 12 && ts.Hour() == 15 {
			h.RainMM = 5
		}
		return h
	})
	w := outlook(t, input(), fc).Warning
	if w == nil || !w.ActBy.Equal(date(11)) {
		t.Fatalf("spray on the last dry day (11th): %+v", w)
	}
}

func TestOutlookProtection(t *testing.T) {
	in := input()
	sprayed := func(daysAgo int) []journal.Entry {
		return append(budbreak(), journal.Entry{BlockID: "b", Kind: journal.Protection, Start: now.AddDate(0, 0, -daysAgo),
			Products: []journal.Product{{Name: "bakar_sumpor", DoseHa: 1, CopperShare: 0.2}}})
	}
	in.Journal = sprayed(1)
	if w := outlook(t, in, ahead(rainOn13)).Warning; w == nil || w.Action.Kind != "monitor" {
		t.Fatalf("a fresh spraying covers the rain: %+v", w)
	}
	in.Journal = sprayed(8) // still valid today, expired by the 13th
	if w := outlook(t, in, ahead(rainOn13)).Warning; w == nil || w.Action.Kind != "spray" {
		t.Fatalf("protection runs out before the rain: %+v", w)
	}
	in.Journal = sprayed(-1) // planned for tomorrow, not done
	if w := outlook(t, in, ahead(rainOn13)).Warning; w == nil || w.Action.Kind != "spray" {
		t.Fatalf("planned work is not protection: %+v", w)
	}
}

func TestOutlookNoCopperLeft(t *testing.T) {
	in := input()
	in.Copper = []parcel.CopperApplication{{Date: now.AddDate(-1, 0, 0), ProductKgHa: 55.5, CopperShare: 0.5}}
	w := outlook(t, in, ahead(rainOn13)).Warning
	if w == nil || w.Action.Product == ProductCopper || w.Action.Product == ProductCopperSulphur {
		t.Fatalf("copper proposed over budget: %+v", w)
	}
}

// Warm days raise the powdery mildew index ahead of time; in heat no sulphur.
func TestOutlookPowderyIndex(t *testing.T) {
	warm := func(peak float64) []models.Hour {
		return ahead(func(ts time.Time) models.Hour {
			h := models.Hour{TempC: 18, RH: 50}
			if ts.Hour() >= 10 && ts.Hour() < 18 {
				h.TempC = 27
			}
			if ts.Hour() == 18 {
				h.TempC = peak
			}
			return h
		})
	}
	cool := func(i int, ts time.Time) models.Hour { return models.Hour{TempC: 16, RH: 60} }
	in := Input{Now: now, BlockID: "b", Journal: budbreak(), Hours: series(30*24, cool)}
	w := outlook(t, in, warm(27)).Warning
	if w == nil || w.Disease != models.DiseasePowdery || w.Action.Product != ProductSulphur || !w.Date.Equal(date(12)) {
		t.Fatalf("warning = %+v", w)
	}
	if w := outlook(t, in, warm(31)).Warning; w == nil || w.Action.Product != ProductKHCO3 {
		t.Fatalf("too hot for sulphur: %+v", w)
	}
	// The index is already high today and nothing protects: today's advice covers it.
	hot := func(i int, ts time.Time) models.Hour {
		h := models.Hour{TempC: 18, RH: 50}
		if ts.Hour() >= 10 && ts.Hour() < 18 {
			h.TempC = 27
		}
		return h
	}
	in.Hours = series(30*24, hot)
	if a := Assess(in); risk(a, models.DiseasePowdery) != "high" {
		t.Fatalf("powdery today = %s", risk(a, models.DiseasePowdery))
	}
	o := outlook(t, in, warm(27))
	if o.Warning != nil || o.Days[2].Risks[1].Level != "high" {
		t.Fatalf("no repeated warning expected: %+v", o)
	}
}

// An infection measured two days ago keeps today raised; without new rain
// there is nothing to warn about.
func TestOutlookTodayColumnMatchesToday(t *testing.T) {
	in := input()
	in.Hours = series(30*24, wetSpell)
	a := Assess(in)
	o := outlook(t, in, ahead(dryAhead))
	for i, r := range o.Days[0].Risks {
		if r.Level != a.Risks[i].Level {
			t.Errorf("%s: today %s, outlook column %s", r.Disease, a.Risks[i].Level, r.Level)
		}
	}
	if o.Warning != nil && o.Warning.Date.Equal(date(10)) {
		t.Fatalf("the old infection is not a forecast: %+v", o.Warning)
	}
}

func TestOutlookGreyMouldNeedsBunches(t *testing.T) {
	long := ahead(func(ts time.Time) models.Hour {
		h := dry(0, ts)
		if ts.Day() == 12 || ts.Day() == 13 {
			h.TempC, h.RH, h.LeafWetMin = 19, 97, 60
		}
		return h
	})
	grey := func(phase string) string {
		in := input()
		in.Phase = phase
		return outlook(t, in, long).Days[2].Risks[2].Level
	}
	if g := grey(PhaseShoots); g != "low" {
		t.Errorf("before flowering = %s", g)
	}
	if g := grey(PhaseFruitSet); g != "medium" {
		t.Errorf("after fruit set = %s", g)
	}
	if g := grey(PhaseVeraison); g != "high" {
		t.Errorf("at veraison = %s", g)
	}
}

func TestOutlookOutOfSeasonAndWithoutForecast(t *testing.T) {
	in := input()
	if o := Forecast(in, Assess(in), nil); o != nil {
		t.Fatalf("no forecast must give no outlook: %+v", o)
	}
	in.Phase = PhaseDormant
	o := outlook(t, in, ahead(rainOn13))
	if o == nil || o.Note == nil || o.Warning != nil || len(o.Days) != 0 {
		t.Fatalf("outlook = %+v", o)
	}
	if o.Note.Key == i18n.MustLoad().T("sr-Latn", *o.Note) {
		t.Fatal("note not translated")
	}
}

func TestWithForecastFillsOnlyTheEnd(t *testing.T) {
	in := input()
	n := len(in.Hours)
	in.Hours[100] = models.NaNHour(in.Hours[100].TS)
	in.Hours[n-1] = models.NaNHour(in.Hours[n-1].TS) // not sent yet
	fc := ahead(dryAhead)
	fc = append([]models.Hour{{TS: now.Add(-2 * time.Hour), TempC: 99}, {TS: now.Add(-time.Hour), TempC: 20}}, fc...)
	all := withForecast(in, fc)
	for i, h := range all {
		if i > 0 && h.TS.Sub(all[i-1].TS) != time.Hour {
			t.Fatalf("hours are not consecutive at %s", h.TS)
		}
	}
	if all[100].Measured() || all[n-1].TempC != 20 || !all[n-1].Forecast || all[n-2].Forecast {
		t.Fatal("only the unsent last hour is filled")
	}
}
