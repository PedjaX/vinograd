package advice

import (
	"math"
	"sort"
	"time"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
)

// Comparing what the grower saw with the risk computed for the days before.
// Symptoms appear only after the incubation, so an observation says something
// about the weather one to three weeks earlier, not about the same day.

// Incubation windows in days before the observation. Starting values to review
// with the agronomist, like the model thresholds.
type symptomWindow struct {
	Min  int // the quickest symptoms after an infection
	Sure int // by now an infection should be visible: only then can "nothing seen" call a warning false
	Max  int // the slowest symptoms after an infection
}

// Downy mildew: FieldClimate's range of 5–21 days (see IncubationDays). Grey
// mould can also stay hidden from flowering until the berries ripen, which no
// window covers: such a late rot may be reported as missed.
var symptomWindows = map[string]symptomWindow{
	models.DiseaseDowny:     {Min: 5, Sure: 14, Max: 21},
	models.DiseasePowdery:   {Min: 5, Sure: 14, Max: 21},
	models.DiseaseGreyMould: {Min: 3, Sure: 14, Max: 21},
}

// AccuracyLookback is how much history before an observation the comparison reads.
const AccuracyLookback = 23*24*time.Hour + Lookback

// MinCoverage: with fewer measured hours in the window there is no verdict.
const MinCoverage = 0.7

// Verdicts of a comparison.
const (
	VerdictHit        = "hit"         // seen, and the risk was raised before it
	VerdictMissed     = "missed"      // seen, but the risk stayed low
	VerdictFalseAlarm = "false_alarm" // risk raised, unprotected, and nothing seen in time
	VerdictQuiet      = "quiet"       // nothing seen and no risk
	VerdictProtected  = "protected"   // nothing seen, but a spraying was on: says nothing about the risk
	VerdictTooEarly   = "too_early"   // nothing seen yet, the incubation may still be running
	VerdictOngoing    = "ongoing"     // the same outbreak as in the previous observation
	VerdictNoData     = "no_data"     // the station did not measure enough
)

// Check is one disease of one observation compared with the computed risk.
type Check struct {
	EntryID string
	Date    time.Time // day of the observation
	Disease string
	Amount  journal.Amount
	Verdict string
	Level   models.Level // highest risk in the window
	// First and last day with a raised risk in the window (zero: none).
	RiskFrom, RiskTo time.Time
	RecheckOn        time.Time // too early: look again from this day
}

// CompareSymptoms checks every symptom in the journal of one place. in.Hours
// must reach AccuracyLookback before the first observation; in.Now is ignored.
// shown gives the risk the app showed on a day (false: not recorded, then it is
// computed with the same models and measurements as Today's screen).
func CompareSymptoms(in Input, shown func(day time.Time, disease string) (models.DayRisk, bool)) []Check {
	if in.Loc == nil {
		in.Loc = time.UTC
	}
	var obs []journal.Entry
	for _, e := range in.Journal {
		if e.BlockID == in.BlockID && e.Kind == journal.Observation && len(e.Symptoms) > 0 {
			obs = append(obs, e)
		}
	}
	sort.SliceStable(obs, func(i, j int) bool { return obs[i].Start.Before(obs[j].Start) })

	risk := map[time.Time]map[string]models.DayRisk{}
	riskAt := func(day time.Time, disease string) models.DayRisk {
		if shown != nil {
			if r, ok := shown(day, disease); ok {
				return r
			}
		}
		if risk[day] == nil {
			risk[day] = riskOn(in, day)
		}
		return risk[day][disease]
	}

	type history struct {
		seen   bool      // the last observation found the disease
		judged time.Time // risk days up to here are already explained by earlier observations
		year   int
	}
	last := map[string]history{}
	var out []Check
	for _, e := range obs {
		s := e.Start.In(in.Loc)
		day := time.Date(s.Year(), s.Month(), s.Day(), 0, 0, 0, 0, in.Loc)
		for _, x := range e.Symptoms {
			w, ok := symptomWindows[x.Disease]
			if !ok {
				continue
			}
			prev := last[x.Disease]
			if prev.year != day.Year() {
				prev = history{year: day.Year()}
			}
			c := Check{EntryID: e.ID, Date: day, Disease: x.Disease, Amount: x.Amount}
			from, to := day.AddDate(0, 0, -w.Max), day.AddDate(0, 0, -w.Min)
			sure := day.AddDate(0, 0, -w.Sure)
			if !x.Seen() && !prev.judged.Before(from) {
				from = prev.judged.AddDate(0, 0, 1)
			}
			var raised []time.Time
			for d := from; !d.After(to); d = d.AddDate(0, 0, 1) {
				r := riskAt(d, x.Disease)
				if r.Level == models.Low || !x.Seen() && !r.Fresh {
					continue
				}
				raised = append(raised, d)
				c.Level = maxLevel(c.Level, r.Level)
			}
			if len(raised) > 0 {
				c.RiskFrom, c.RiskTo = raised[0], raised[len(raised)-1]
			}

			enough := coverage(in.Hours, day.AddDate(0, 0, -w.Max), to.AddDate(0, 0, 1)) >= MinCoverage
			switch {
			case x.Seen() && prev.seen:
				c.Verdict = VerdictOngoing
			case x.Seen() && len(raised) > 0:
				c.Verdict = VerdictHit
			case !enough:
				c.Verdict = VerdictNoData
			case x.Seen():
				c.Verdict = VerdictMissed
			case len(raised) == 0:
				c.Verdict = VerdictQuiet
			case protectedOnAny(in, x.Disease, raised):
				c.Verdict = VerdictProtected
			case raised[0].After(sure):
				c.Verdict = VerdictTooEarly
				c.RecheckOn = raised[0].AddDate(0, 0, w.Sure)
			default:
				c.Verdict = VerdictFalseAlarm
			}
			out = append(out, c)

			prev.seen = x.Seen()
			upTo := sure
			if x.Seen() {
				upTo = to
			}
			if c.Verdict == VerdictFalseAlarm {
				// One warning lasts for days: count it once, to its last day.
				for d := upTo.AddDate(0, 0, 1); d.Before(day) && riskAt(upTo, x.Disease).Level > models.Low && riskAt(d, x.Disease).Level > models.Low; d = d.AddDate(0, 0, 1) {
					upTo = d
				}
			}
			if upTo.After(prev.judged) {
				prev.judged = upTo
			}
			last[x.Disease] = prev
		}
	}
	return out
}

// riskOn is the risk the app computes at the end of a day.
func riskOn(in Input, day time.Time) map[string]models.DayRisk {
	at := in
	at.Now = day.AddDate(0, 0, 1).Add(-time.Minute)
	at.Hours = hoursBetween(in.Hours, at.Now.Add(-Lookback), at.Now)
	return DayRisks(Assess(at))
}

// DayRisks is an assessment's level for each disease, for the record.
func DayRisks(a Assessment) map[string]models.DayRisk {
	out := map[string]models.DayRisk{}
	for _, r := range a.Risks {
		d := models.DayRisk{Level: levelOf(r.Level), Fresh: r.Disease != models.DiseaseDowny}
		for _, m := range r.Why {
			d.Fresh = d.Fresh || m.Key == "risk.downy_mildew.primary_310" || m.Key == "risk.downy_mildew.secondary"
		}
		out[r.Disease] = d
	}
	return out
}

// hoursBetween cuts the hours (sorted by time) to [from, to).
func hoursBetween(hours []models.Hour, from, to time.Time) []models.Hour {
	i := sort.Search(len(hours), func(i int) bool { return !hours[i].TS.Before(from) })
	j := sort.Search(len(hours), func(i int) bool { return !hours[i].TS.Before(to) })
	return hours[i:j]
}

// coverage is the share of hours in [from, to) with a measured temperature.
func coverage(hours []models.Hour, from, to time.Time) float64 {
	n := 0
	for _, h := range hoursBetween(hours, from, to) {
		if !math.IsNaN(h.TempC) {
			n++
		}
	}
	return float64(n) / to.Sub(from).Hours()
}

func protectedOnAny(in Input, disease string, days []time.Time) bool {
	entries := protectingEntries(in.Journal, disease)
	rain := func(from, to time.Time) float64 {
		s := 0.0
		for _, h := range hoursBetween(in.Hours, from, to) {
			if !math.IsNaN(h.RainMM) {
				s += h.RainMM
			}
		}
		return s
	}
	for _, d := range days {
		if journal.ProtectionStatus(entries, in.BlockID, "", d.AddDate(0, 0, 1).Add(-time.Minute), rain).Protected {
			return true
		}
	}
	return false
}

// What the comparisons say about a disease's thresholds. Only information for
// the grower: thresholds never change by themselves.
const (
	HintFew    = "few"    // not enough observations yet
	HintOK     = "ok"     // predictions fit what was seen
	HintStrict = "strict" // outbreaks were missed: thresholds may be too strict
	HintLoose  = "loose"  // warnings without disease: thresholds may be too loose
)

// MinForHint is how many separate observations with a verdict a hint needs.
const MinForHint = 3

// Score counts the verdicts that say something about the thresholds.
type Score struct {
	Hits, Missed, FalseAlarms int
}

// Add counts one comparison.
func (s *Score) Add(verdict string) {
	switch verdict {
	case VerdictHit:
		s.Hits++
	case VerdictMissed:
		s.Missed++
	case VerdictFalseAlarm:
		s.FalseAlarms++
	}
}

// Hint sums a score up. The score should count each observation once, however
// many varieties it covers: they share the same weather.
func (s Score) Hint() string {
	switch {
	case s.Hits+s.Missed+s.FalseAlarms < MinForHint:
		return HintFew
	case s.Missed >= 2 && s.Missed >= s.FalseAlarms && 3*s.Missed >= s.Hits+s.Missed:
		return HintStrict
	case s.FalseAlarms >= 2 && s.FalseAlarms > s.Missed && 2*s.FalseAlarms >= s.Hits+s.FalseAlarms:
		return HintLoose
	}
	return HintOK
}
