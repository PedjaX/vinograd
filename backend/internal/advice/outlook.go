package advice

import (
	"math"
	"sort"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/parcel"
)

// Outlook is the disease risk of today's remaining hours and the coming days,
// computed by the same models from the weather forecast. It never changes the
// assessment of today, which rests on the station's measurements only.
type Outlook struct {
	Days    []OutlookDay
	Warning *OutlookWarning // nil: nothing new to prepare for
	Note    *i18n.Message   // set when the vine is out of season (no risk to forecast)

	// Today is the time for the spraying that today's assessment proposes;
	// TodayNone says there is none. The assessment itself does not change.
	Today     *SprayWindow
	TodayNone *i18n.Message
}

// OutlookDay is one day's expected level per disease (low, medium, high).
type OutlookDay struct {
	Date  time.Time
	Risks []DiseaseRisk
}

// OutlookWarning is the most urgent expected infection and the organic measure
// that prevents it.
type OutlookWarning struct {
	Date    time.Time // the day the conditions are expected
	ActBy   time.Time // the last good day for the measure (not after Date)
	Disease string
	Level   string
	Action  Action
	Why     []i18n.Message

	Window   *SprayWindow  // the best time for the spraying, by ActBy
	NoWindow *i18n.Message // set when the forecast has no suitable time; both nil: nothing to spray or no data
}

const (
	// DryDayMaxRainMM: up to this much rain a day still counts as dry enough to spray.
	DryDayMaxRainMM = 1.0
	// NewRainMM: a forecast day needs at least this much rain of its own to count
	// as a new 3-10 infection (the rule also sums the day before).
	NewRainMM = 1.0
	// MaxDataLag: forecast hours may fill the last hours the station has not sent yet.
	MaxDataLag = 3 * time.Hour
)

var diseases = []string{models.DiseaseDowny, models.DiseasePowdery, models.DiseaseGreyMould}

// withForecast appends the forecast after the last measured hour. Older gaps
// in the measurements stay gaps.
func withForecast(in Input, fc []models.Hour) []models.Hour {
	from := in.Now.Add(-MaxDataLag).Truncate(time.Hour)
	var all []models.Hour
	for _, h := range in.Hours {
		if h.Forecast || !h.TS.Before(in.Now) || h.TS.Before(in.Now.Add(-Lookback)) {
			continue
		}
		if h.Measured() && !h.TS.Before(from) {
			from = h.TS.Add(time.Hour)
		}
		all = append(all, h)
	}
	for len(all) > 0 && !all[len(all)-1].TS.Before(from) {
		all = all[:len(all)-1]
	}
	for _, h := range fc {
		if !h.TS.Before(from) {
			h.Forecast = true
			all = append(all, h)
		}
	}
	return all
}

// risk of one disease on one day, with the reasons.
type cell struct {
	level models.Level
	why   []i18n.Message
	// lasting: a state that builds up over days (powdery mildew index), not a
	// new infection; it is news only when it gets worse or protection runs out.
	lasting bool
}

// Forecast computes the outlook from today's assessment and forecast hours.
// It returns nil when there is no forecast.
func Forecast(in Input, today Assessment, fc []models.Hour) *Outlook {
	if in.Loc == nil {
		in.Loc = time.UTC
	}
	hours := withForecast(in, fc)
	if len(hours) == 0 || !hours[len(hours)-1].Forecast || !hours[len(hours)-1].TS.After(in.Now) {
		return nil
	}
	phase := today.Phase
	if phase == PhaseDormant || phase == PhaseHarvest {
		m := i18n.M("advice.why.out_of_season")
		return &Outlook{Note: &m}
	}
	days := models.Days(hours, in.Loc)
	first := 0
	for first < len(days) && !days[first].Forecast {
		first++
	}
	grid := map[string][]cell{}
	for _, d := range diseases {
		grid[d] = make([]cell, len(days))
	}
	raise := func(disease string, i int, lvl models.Level, lasting bool, why i18n.Message) {
		c := &grid[disease][i]
		if lvl > c.level {
			c.level = lvl
		}
		if lvl > models.Low {
			c.lasting = lasting && (c.lasting || len(c.why) == 0)
			c.why = append(c.why, why)
		}
	}
	// spread raises every forecast day an expected event touches.
	spread := func(ev models.Event, lvl models.Level, why i18n.Message) {
		if !ev.Forecast || !ev.End.After(in.Now) {
			return
		}
		for i := first; i < len(days); i++ {
			if ev.Start.Before(days[i].Date.AddDate(0, 0, 1)) && ev.End.After(days[i].Date) {
				raise(ev.Disease, i, lvl, false, why)
			}
		}
	}

	// --- Downy mildew: 3-10 rule, end of incubation, secondary infections ----
	gdd := make([]float64, len(days))
	bb, sum := budbreakDate(in), 0.0
	for i, d := range days {
		if !bb.IsZero() && !d.Date.Before(bb) {
			sum += d.GDD()
		}
		gdd[i] = sum
	}
	at := map[time.Time]int{}
	for i, d := range days {
		at[d.Date] = i
	}
	primary := models.Rule310(days, func(t time.Time) float64 {
		if shootsReady(in, phase, gdd[at[t]]) {
			return models.Rule310MinShootCM
		}
		return 0
	})
	knownToday := false // today's measurements alone already meet the rule
	for _, r := range today.Risks {
		for _, ev := range r.Events {
			if ev.Kind == "primary_310" && ev.Start.Equal(days[first].Date) {
				knownToday = true
			}
		}
	}
	rainOn := rainPerDay(hours, days, in.Loc)
	oilSpots := -1 // first day with oil spots expected
	for i, ok := range primary {
		if !ok {
			continue
		}
		if i >= first && rainOn[i] >= NewRainMM && !(i == first && knownToday) {
			mm := days[i].RainMM
			if i > 0 {
				mm += days[i-1].RainMM
			}
			raise(models.DiseaseDowny, i, models.Medium, false, i18n.M("outlook.why.primary_310", "rain_mm", math.Round(mm), "temp", math.Round(days[i].MeanTempC)))
		}
		if done, _ := models.Incubation(days, i); done >= 0 {
			if oilSpots < 0 || done < oilSpots {
				oilSpots = done
			}
			if done >= first {
				raise(models.DiseaseDowny, done, models.Medium, false, i18n.M("outlook.why.oil_spots"))
			}
		}
	}
	if oilSpots >= 0 {
		for _, ev := range models.SecondaryInfections(hours) {
			if !ev.End.After(days[oilSpots].Date) {
				continue
			}
			spread(ev, ev.Level, i18n.M("outlook.why.secondary", "hours", math.Round(ev.End.Sub(ev.Start).Hours())))
		}
	}

	// --- Powdery mildew: index and ascospores --------------------------------
	for i, idx := range models.GublerThomas(days) {
		if i >= first {
			raise(models.DiseasePowdery, i, models.GTLevel(idx), true, i18n.M("outlook.why.powdery_index", "index", idx))
		}
	}
	periods := models.WetPeriods(hours)
	if phaseOrder[phase] <= phaseOrder[PhaseFruitSet] {
		for _, ev := range models.AscosporeInfections(periods) {
			spread(ev, ev.Level, i18n.M("outlook.why.ascospore", "hours", ev.Severity))
		}
	}

	// --- Grey mould ----------------------------------------------------------
	if phaseOrder[phase] >= phaseOrder[PhaseFlowering] {
		for _, ev := range models.BotrytisInfections(periods) {
			lvl := ev.Level
			if phase != PhaseFlowering && phaseOrder[phase] < phaseOrder[PhaseVeraison] {
				lvl-- // least susceptible between fruit set and veraison, as today
			}
			spread(ev, lvl, i18n.M("outlook.why.grey_mould", "hours", math.Round(ev.End.Sub(ev.Start).Hours())))
		}
	}

	out := &Outlook{}
	for i := first; i < len(days); i++ {
		od := OutlookDay{Date: days[i].Date}
		for _, d := range diseases {
			c := grid[d][i]
			lvl := c.level
			if i == first { // today's column never shows less than the measured risk of today
				for _, r := range today.Risks {
					if r.Disease == d {
						lvl = maxLevel(lvl, levelOf(r.Level))
					}
				}
			}
			od.Risks = append(od.Risks, DiseaseRisk{Disease: d, Level: lvl.String(), Why: uniqueMessages(c.why)})
		}
		out.Days = append(out.Days, od)
	}
	out.Today, out.TodayNone = todayWindow(in, today, hours)
	out.Warning = outlookWarning(in, today, out.Today, hours, out.Days, grid, first, rainOn)
	return out
}

// rainPerDay is the forecast part of each day's rain.
func rainPerDay(hours []models.Hour, days []models.Day, loc *time.Location) []float64 {
	byDay := map[string]float64{}
	for _, h := range hours {
		if h.Forecast && !math.IsNaN(h.RainMM) {
			byDay[h.TS.In(loc).Format(time.DateOnly)] += h.RainMM
		}
	}
	out := make([]float64, len(days))
	for i, d := range days {
		out[i] = byDay[d.Date.Format(time.DateOnly)]
	}
	return out
}

// threat is the first day a disease needs attention.
type threat struct {
	disease string
	day     int // index in Outlook.Days
	level   models.Level
	state   journal.ProtectionState
}

func outlookWarning(in Input, today Assessment, todaySpray *SprayWindow, hours []models.Hour, days []OutlookDay, grid map[string][]cell, first int, rainOn []float64) *OutlookWarning {
	rain := func(from, to time.Time) float64 {
		s := 0.0
		for _, h := range hours {
			if !h.TS.Before(from) && h.TS.Before(to) && !math.IsNaN(h.RainMM) {
				s += h.RainMM
			}
		}
		return s
	}
	// Work logged for a later date has not been done yet.
	var done []journal.Entry
	for _, e := range in.Journal {
		if !e.Start.After(in.Now) {
			done = append(done, e)
		}
	}
	var open, covered []threat
	for _, d := range diseases {
		todayLevel := models.Low
		for _, r := range today.Risks {
			if r.Disease == d {
				todayLevel = levelOf(r.Level)
			}
		}
		entries := protectingEntries(done, d)
		protectedNow := journal.ProtectionStatus(entries, in.BlockID, "", in.Now, rain).Protected
		var bare, safe *threat
		for i := range days {
			c := grid[d][first+i]
			if c.level == models.Low {
				continue
			}
			when := days[i].Date
			if when.Before(in.Now) {
				when = in.Now
			}
			t := threat{disease: d, day: i, level: c.level, state: journal.ProtectionStatus(entries, in.BlockID, "", when, rain)}
			switch {
			case t.state.Protected:
				if safe == nil {
					safe = &t
				}
			case c.lasting && !protectedNow && c.level <= todayLevel:
				// today's advice already says so
			case bare == nil:
				bare = &t
			case t.level > bare.level:
				bare.level = t.level // it gets worse later; the first day still sets the deadline
			}
		}
		if bare != nil {
			open = append(open, *bare)
		} else if safe != nil {
			covered = append(covered, *safe)
		}
	}
	urgent := func(ts []threat) {
		// Highest level first, then the earliest day; on ties downy mildew first.
		sort.SliceStable(ts, func(i, j int) bool {
			if ts[i].level != ts[j].level {
				return ts[i].level > ts[j].level
			}
			return ts[i].day < ts[j].day
		})
	}
	urgent(open)
	urgent(covered)
	if len(open) == 0 {
		if len(covered) == 0 {
			return nil
		}
		t := covered[0]
		return &OutlookWarning{Date: days[t.day].Date, ActBy: days[t.day].Date, Disease: t.disease, Level: t.level.String(), Why: days[t.day].Risks[index(t.disease)].Why,
			Action: Action{Kind: "monitor", Disease: t.disease, Title: i18n.M("outlook.action.monitor.title"),
				Reason: i18n.M("outlook.reason.protected", "days", t.state.DaysSince, "rain_mm", math.Round(t.state.RainSinceMM))}}
	}

	t := open[0]
	day := t.day
	why := append([]i18n.Message(nil), days[t.day].Risks[index(t.disease)].Why...)
	both := false // one pass with copper + sulphur against both mildews
	if t.disease != models.DiseaseGreyMould {
		for _, o := range open[1:] {
			if o.disease != models.DiseaseGreyMould {
				both = true
				day = min(day, o.day)
				why = append(why, days[o.day].Risks[index(o.disease)].Why...)
			}
		}
	}
	// The last dry day before the infection; rain in between would wash the product off.
	act := 0
	for i := day - 1; i > 0; i-- {
		if rainOn[first+i] < DryDayMaxRainMM {
			act = i
			break
		}
	}
	infection := days[day].Date
	window := bestWindow(hours, in.Now, days[act].Date.AddDate(0, 0, 1), infection, act == day)
	if window == nil && act < day {
		// No suitable time by then; the infection day itself, before the rain, is still in time.
		if window = bestWindow(hours, in.Now, infection.AddDate(0, 0, 1), infection, true); window != nil {
			for act < day && !window.From.Before(days[act+1].Date) {
				act++
			}
		}
	}
	var noWindow *i18n.Message
	if window == nil && hasSprayData(hours) {
		m := i18n.M("outlook.window.none", "tmin", SprayMinTempC, "tmax", SprayMaxTempC)
		noWindow = &m
	}
	sprayAt := days[act].Date.Add(12 * time.Hour)
	if window != nil {
		sprayAt = window.From
	}
	if sprayAt.Before(in.Now) {
		sprayAt = in.Now
	}
	copper := parcel.CopperRemainingKgHa(in.Copper, in.Now)
	actionAt := func(ts time.Time) Action {
		return preventive(t.disease, both, maxTemp(hours, ts, 72*time.Hour) > SulphurMaxTempC, copper)
	}
	action := actionAt(sprayAt)
	// The spraying due today, with the same preparation, also covers this: one time for both.
	if todaySpray != nil && !todaySpray.To.After(days[act].Date.AddDate(0, 0, 1)) {
		if a := actionAt(todaySpray.From); a.Product == today.Action.Product {
			action, window, noWindow = a, todaySpray, nil
		}
	}
	return &OutlookWarning{Date: days[day].Date, ActBy: days[act].Date, Disease: t.disease, Level: t.level.String(),
		Why: uniqueMessages(why), Action: action, Window: window, NoWindow: noWindow}
}

func index(disease string) int {
	for i, d := range diseases {
		if d == disease {
			return i
		}
	}
	return 0
}

// preventive picks the organic measure to take before an expected infection.
func preventive(disease string, both, hot bool, copperLeft float64) Action {
	noCopper := copperLeft < CopperReserveKgHa
	remaining := i18n.M("copper.remaining", "remaining_kg", math.Round(copperLeft*10)/10)
	if both && !hot && !noCopper {
		return Action{Kind: "spray", Disease: models.DiseaseDowny, Product: ProductCopperSulphur, Title: i18n.M("outlook.action.both.title"), Reason: remaining}
	}
	switch disease {
	case models.DiseaseDowny:
		if noCopper {
			return Action{Kind: "canopy", Disease: disease, Product: ProductCOSOGA, Title: i18n.M("outlook.action.downy.no_copper.title"), Reason: i18n.M("copper.limit_reached")}
		}
		return Action{Kind: "spray", Disease: disease, Product: ProductCopper, Title: i18n.M("outlook.action.downy.title"), Reason: remaining}
	case models.DiseasePowdery:
		if hot {
			return Action{Kind: "spray", Disease: disease, Product: ProductKHCO3, Title: i18n.M("outlook.action.powdery.khco3.title"), Reason: i18n.M("advice.reason.too_hot_for_sulphur", "limit", SulphurMaxTempC)}
		}
		return Action{Kind: "spray", Disease: disease, Product: ProductSulphur, Title: i18n.M("outlook.action.powdery.title"), Reason: i18n.M("outlook.reason.sulphur")}
	default:
		return Action{Kind: "spray", Disease: disease, Product: ProductBiological, Title: i18n.M("outlook.action.grey.title"), Reason: i18n.M("outlook.reason.grey")}
	}
}
