package advice

import (
	"math"
	"testing"
	"time"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
)

// daysAgo is midnight n days before now's day.
func daysAgo(n int) time.Time {
	return time.Date(now.Year(), now.Month(), now.Day()-n, 0, 0, 0, 0, time.UTC)
}

// rainyDays: 70 days of dry weather with 12 mm of rain (the 3-10 rule) on some days.
func rainyDays(days ...int) []models.Hour {
	return series(70*24, func(i int, ts time.Time) models.Hour {
		h := dry(i, ts)
		for _, d := range days {
			if ts.Hour() == 12 && ts.Truncate(24*time.Hour).Equal(daysAgo(d)) {
				h.RainMM = 12
			}
		}
		return h
	})
}

func saw(id string, ago int, a journal.Amount) journal.Entry {
	return journal.Entry{ID: id, BlockID: "b", Kind: journal.Observation, Start: daysAgo(ago),
		Symptoms: []journal.Symptom{{Disease: models.DiseaseDowny, Amount: a}}}
}

func verdicts(t *testing.T, hours []models.Hour, es ...journal.Entry) []Check {
	t.Helper()
	j := append([]journal.Entry{{BlockID: "b", Kind: journal.Observation, Start: daysAgo(65), Phenophase: PhaseBudbreak},
		{BlockID: "b", Kind: journal.Observation, Start: daysAgo(55), Phenophase: PhaseShoots}}, es...)
	return CompareSymptoms(Input{Loc: time.UTC, Hours: hours, Journal: j, BlockID: "b"}, nil)
}

func want(t *testing.T, cs []Check, vs ...string) {
	t.Helper()
	if len(cs) != len(vs) {
		t.Fatalf("checks = %+v, want %v", cs, vs)
	}
	for i, v := range vs {
		if cs[i].Verdict != v {
			t.Fatalf("check %d = %+v, want %s", i, cs[i], v)
		}
	}
}

func TestSymptomsSeen(t *testing.T) {
	cs := verdicts(t, rainyDays(12), saw("1", 2, journal.AmountFew))
	want(t, cs, VerdictHit)
	if cs[0].Level != models.Medium || !cs[0].RiskFrom.Equal(daysAgo(12)) {
		t.Fatalf("hit = %+v", cs[0])
	}
	want(t, verdicts(t, rainyDays(), saw("1", 2, journal.AmountMany)), VerdictMissed)
	// Rain two days before cannot explain spots that are already visible.
	want(t, verdicts(t, rainyDays(4), saw("1", 2, journal.AmountMany)), VerdictMissed)
	// The next walk still finds the same outbreak: it is not a second miss.
	want(t, verdicts(t, rainyDays(), saw("2", 2, journal.AmountMany), saw("1", 9, journal.AmountFew)), VerdictMissed, VerdictOngoing)
}

// What the app showed that day beats what the measurements give now.
func TestShownRiskWins(t *testing.T) {
	in := Input{Loc: time.UTC, Hours: rainyDays(12), Journal: []journal.Entry{saw("1", 2, journal.AmountFew)}, BlockID: "b"}
	low := func(time.Time, string) (models.DayRisk, bool) { return models.DayRisk{}, true }
	want(t, CompareSymptoms(in, low), VerdictMissed)
	high := func(d time.Time, _ string) (models.DayRisk, bool) {
		return models.DayRisk{Level: models.High, Fresh: true}, d.Equal(daysAgo(10))
	}
	if cs := CompareSymptoms(in, high); cs[0].Verdict != VerdictHit || cs[0].Level != models.High {
		t.Fatalf("shown = %+v", cs)
	}
}

func TestNothingSeen(t *testing.T) {
	want(t, verdicts(t, rainyDays(), saw("1", 2, journal.AmountNone)), VerdictQuiet)

	// A warning is false only after the incubation; before that, look again.
	cs := verdicts(t, rainyDays(12), saw("1", 2, journal.AmountNone))
	want(t, cs, VerdictTooEarly)
	if !cs[0].RecheckOn.Equal(daysAgo(-2)) {
		t.Fatalf("recheck on %v", cs[0].RecheckOn)
	}
	// Seen on the later walk: the warning was right.
	want(t, verdicts(t, rainyDays(20), saw("1", 12, journal.AmountNone), saw("2", 5, journal.AmountFew)), VerdictTooEarly, VerdictHit)
	// One warning counts as false once, however many walks find nothing.
	want(t, verdicts(t, rainyDays(30), saw("1", 14, journal.AmountNone), saw("2", 10, journal.AmountNone)), VerdictFalseAlarm, VerdictQuiet)

	spray := journal.Entry{BlockID: "b", Kind: journal.Protection, Start: daysAgo(31), Products: []journal.Product{{Name: ProductCopper}}}
	want(t, verdicts(t, rainyDays(30), spray, saw("1", 14, journal.AmountNone)), VerdictProtected)
	spray.Products[0].Name = ProductSulphur // does not protect against downy mildew
	want(t, verdicts(t, rainyDays(30), spray, saw("1", 14, journal.AmountNone)), VerdictFalseAlarm)
}

func TestStationWasOff(t *testing.T) {
	hours := rainyDays()
	for i := range hours {
		if d := hours[i].TS; d.After(daysAgo(20)) && d.Before(daysAgo(8)) {
			ts := d
			hours[i] = models.NaNHour(ts)
		}
	}
	if !math.IsNaN(hours[len(hours)-10*24].TempC) {
		t.Fatal("the gap is not where the test needs it")
	}
	want(t, verdicts(t, hours, saw("1", 2, journal.AmountFew)), VerdictNoData)
}

func TestHint(t *testing.T) {
	for _, c := range []struct {
		s    Score
		want string
	}{
		{Score{Hits: 2}, HintFew},
		{Score{Hits: 3}, HintOK},
		{Score{Hits: 5, Missed: 2}, HintOK},
		{Score{Hits: 2, Missed: 2}, HintStrict},
		{Score{Hits: 1, FalseAlarms: 3}, HintLoose},
		{Score{Hits: 5, FalseAlarms: 2}, HintOK},
	} {
		if got := c.s.Hint(); got != c.want {
			t.Errorf("%+v = %s, want %s", c.s, got, c.want)
		}
	}
}
