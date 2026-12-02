// Package advice turns weather, disease models, phenology and the work log into
// today's risk per disease and one recommended action, using only measures
// allowed in organic production. Every sentence is an i18n.Message.
package advice

import (
	"fmt"
	"math"
	"sort"
	"strings"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/parcel"
)

// Phenophases in season order; the same codes as the app (Phases in models.dart).
const (
	PhaseDormant   = "mirovanje"
	PhaseBudbreak  = "pupanje"
	PhaseShoots    = "lastari" // shoots about 10 cm long (BBCH 12-13)
	PhaseFlowering = "cvetanje"
	PhaseFruitSet  = "zametanje"
	PhaseVeraison  = "sarak"
	PhaseHarvest   = "berba"
)

var phaseOrder = map[string]int{PhaseDormant: 0, PhaseBudbreak: 1, PhaseShoots: 2, PhaseFlowering: 3, PhaseFruitSet: 4, PhaseVeraison: 5, PhaseHarvest: 6}

// ShootGDD is the heat sum after budbreak at which shoots are taken to be 10 cm
// long (for the 3-10 rule). Used only until the grower marks PhaseShoots.
const ShootGDD = 60.0

// Lookback is how much history the assessment reads.
const Lookback = 30 * 24 * time.Hour

// RecentEvent is how far back an infection still drives today's risk.
const RecentEvent = 72 * time.Hour

// Input is everything the assessment needs for one variety block.
type Input struct {
	Now     time.Time
	Loc     *time.Location
	Hours   []models.Hour // measured hours (Lookback) followed by forecast hours, if any
	Journal []journal.Entry
	BlockID string
	Copper  []parcel.CopperApplication
	// Phase overrides the phenophase read from the journal (testing, what-if).
	Phase string
}

// DiseaseRisk is one disease's level today with the reasons.
type DiseaseRisk struct {
	Disease string         `json:"disease"`
	Level   string         `json:"level"`
	Why     []i18n.Message `json:"why"`
	Events  []models.Event `json:"events,omitempty"`
}

// Action is the one thing to do today.
type Action struct {
	Kind    string       `json:"kind"`    // spray, monitor, canopy, none
	Product string       `json:"product"` // product code from the organic list, "" if none
	Disease string       `json:"disease,omitempty"`
	Title   i18n.Message `json:"title"`
	Reason  i18n.Message `json:"reason"`
}

// Assessment is the result for one block today.
type Assessment struct {
	Date             time.Time      `json:"date"`
	Phase            string         `json:"phase"`
	Risks            []DiseaseRisk  `json:"risks"`
	Action           Action         `json:"action"`
	Notes            []i18n.Message `json:"notes"`
	LeafWetHours24   int            `json:"leaf_wet_hours_24h"`
	GDDSinceBudbreak float64        `json:"gdd_since_budbreak"`
}

// Product codes (organic list, EU 2021/1165 Annex I).
const (
	ProductCopper        = "bakar"
	ProductCopperSulphur = "bakar_sumpor"
	ProductSulphur       = "sumpor"
	ProductKHCO3         = "kalijum_bikarbonat"
	ProductBiological    = "bioloski_botritis" // Bacillus / Aureobasidium pullulans
	ProductCOSOGA        = "cos_oga"
)

// SulphurMaxTempC: above this, sulphur scorches leaves; use potassium bicarbonate.
const SulphurMaxTempC = 30.0

// CopperReserveKgHa: below this remaining 7-year budget, copper is no longer proposed.
const CopperReserveKgHa = 1.0

// thisSeason: phase marks count only in the calendar year they were made, so
// last year's harvest does not hide this spring's risk.
func thisSeason(in Input, e journal.Entry) bool {
	if in.Loc == nil {
		in.Loc = time.UTC
	}
	return e.BlockID == in.BlockID && e.Phenophase != "" && !e.Start.After(in.Now) &&
		e.Start.In(in.Loc).Year() == in.Now.In(in.Loc).Year()
}

func phaseOf(in Input) (string, time.Time) {
	if in.Phase != "" {
		return in.Phase, time.Time{}
	}
	var best *journal.Entry
	for i := range in.Journal {
		e := &in.Journal[i]
		if !thisSeason(in, *e) {
			continue
		}
		if best == nil || e.Start.After(best.Start) {
			best = e
		}
	}
	if best == nil {
		return "", time.Time{}
	}
	return best.Phenophase, best.Start
}

func budbreakDate(in Input) time.Time {
	var d time.Time
	for _, e := range in.Journal {
		if thisSeason(in, e) && e.Phenophase == PhaseBudbreak && (d.IsZero() || e.Start.After(d)) {
			d = e.Start
		}
	}
	return d
}

// shootsReady: shoots are 10 cm long once the grower marks it; until then it is
// estimated from the heat sum after budbreak (no budbreak mark: assume they are).
func shootsReady(in Input, phase string, gddSinceBudbreak float64) bool {
	return phaseOrder[phase] >= phaseOrder[PhaseShoots] || budbreakDate(in).IsZero() || gddSinceBudbreak >= ShootGDD
}

func maxLevel(a, b models.Level) models.Level {
	if b > a {
		return b
	}
	return a
}

// Assess computes today's assessment.
func Assess(in Input) Assessment {
	if in.Loc == nil {
		in.Loc = time.UTC
	}
	phase, _ := phaseOf(in)
	a := Assessment{Date: in.Now, Phase: phase}

	var measured, all []models.Hour
	for _, h := range in.Hours {
		if h.TS.Before(in.Now.Add(-Lookback)) {
			continue
		}
		all = append(all, h)
		if !h.Forecast && h.TS.Before(in.Now) {
			measured = append(measured, h)
		}
	}
	for _, h := range measured {
		if h.TS.After(in.Now.Add(-24*time.Hour)) && h.Wet() {
			a.LeafWetHours24++
		}
	}
	days := models.Days(all, in.Loc)

	if bb := budbreakDate(in); !bb.IsZero() {
		for _, d := range days {
			if !d.Date.Before(bb) && !d.Forecast {
				a.GDDSinceBudbreak += d.GDD()
			}
		}
	}

	if phase == "" {
		a.Notes = append(a.Notes, i18n.M("advice.note.no_phase"))
		m := in.Now.In(in.Loc).Month()
		if m < time.April || m > time.September {
			phase = PhaseDormant
		} else {
			phase = PhaseBudbreak // assume the season is on; ask the grower to log phases
		}
		a.Phase = phase
	}
	if phase == PhaseDormant || phase == PhaseHarvest {
		for _, d := range []string{models.DiseaseDowny, models.DiseasePowdery, models.DiseaseGreyMould} {
			a.Risks = append(a.Risks, DiseaseRisk{Disease: d, Level: models.Low.String(), Why: []i18n.Message{i18n.M("advice.why.out_of_season")}})
		}
		a.Action = Action{Kind: "none", Title: i18n.M("advice.action.none.title"), Reason: i18n.M("advice.action.none.dormant")}
		return a
	}

	recent := func(e models.Event) bool {
		return e.End.After(in.Now.Add(-RecentEvent))
	}
	shootsReady := shootsReady(in, phase, a.GDDSinceBudbreak)

	// --- Downy mildew -------------------------------------------------------
	downy := DiseaseRisk{Disease: models.DiseaseDowny}
	lvl := models.Low
	primary := models.Rule310(days, func(time.Time) float64 {
		if shootsReady {
			return models.Rule310MinShootCM
		}
		return 0
	})
	oilSpots := false
	for i, ok := range primary {
		if !ok {
			continue
		}
		ev := models.Event{Disease: models.DiseaseDowny, Kind: "primary_310", Start: days[i].Date, End: days[i].Date.Add(24 * time.Hour), Level: models.Medium, Forecast: days[i].Forecast}
		done, progress := models.Incubation(days, i)
		ev.Severity = progress
		downy.Events = append(downy.Events, ev)
		if recent(ev) || ev.Forecast {
			lvl = maxLevel(lvl, models.Medium)
			downy.Why = append(downy.Why, i18n.M("risk.downy_mildew.primary_310"))
		}
		if done >= 0 {
			oilSpots = true
		} else if progress >= 60 {
			lvl = maxLevel(lvl, models.Medium)
			downy.Why = append(downy.Why, i18n.M("risk.downy_mildew.incubation", "progress", math.Round(progress)))
		}
	}
	if oilSpots {
		downy.Why = append(downy.Why, i18n.M("risk.downy_mildew.oil_spots"))
		for _, ev := range models.SecondaryInfections(all) {
			downy.Events = append(downy.Events, ev)
			if recent(ev) || ev.Forecast {
				lvl = maxLevel(lvl, ev.Level)
				downy.Why = append(downy.Why, i18n.M("risk.downy_mildew.secondary", "hours", math.Round(ev.End.Sub(ev.Start).Hours())))
			}
		}
	}
	downy.Level = lvl.String()

	// --- Powdery mildew -----------------------------------------------------
	powdery := DiseaseRisk{Disease: models.DiseasePowdery}
	lvl = models.Low
	if gt := models.GublerThomas(days); len(gt) > 0 {
		idx := gt[len(gt)-1]
		// use the last measured day, not a forecast one
		for i := len(days) - 1; i >= 0; i-- {
			if !days[i].Forecast {
				idx = gt[i]
				break
			}
		}
		if l := models.GTLevel(idx); l > models.Low {
			lvl = maxLevel(lvl, l)
			key := "risk.powdery_mildew.index"
			if l == models.High {
				key = "risk.powdery_mildew.high"
			}
			powdery.Why = append(powdery.Why, i18n.M(key, "index", idx))
		}
	}
	periods := models.WetPeriods(all)
	if phaseOrder[phase] <= phaseOrder[PhaseFruitSet] { // ascospores matter early in the season
		for _, ev := range models.AscosporeInfections(periods) {
			powdery.Events = append(powdery.Events, ev)
			if recent(ev) || ev.Forecast {
				lvl = maxLevel(lvl, ev.Level)
				powdery.Why = append(powdery.Why, i18n.M("risk.powdery_mildew.ascospore", "hours", ev.Severity))
			}
		}
	}
	powdery.Level = lvl.String()

	// --- Grey mould ---------------------------------------------------------
	grey := DiseaseRisk{Disease: models.DiseaseGreyMould}
	lvl = models.Low
	susceptible := phase == PhaseFlowering || phaseOrder[phase] >= phaseOrder[PhaseVeraison]
	for _, ev := range models.BotrytisInfections(periods) {
		grey.Events = append(grey.Events, ev)
		if !(recent(ev) || ev.Forecast) {
			continue
		}
		l := ev.Level
		switch {
		case phaseOrder[phase] < phaseOrder[PhaseFlowering]:
			l = models.Low // no bunches yet
		case !susceptible && l > models.Low:
			l-- // berries are least susceptible between fruit set and veraison
		}
		lvl = maxLevel(lvl, l)
		grey.Why = append(grey.Why, i18n.M("risk.grey_mould.infection", "index", math.Round(ev.Severity*100)/100))
	}
	grey.Level = lvl.String()

	a.Risks = []DiseaseRisk{downy, powdery, grey}
	for i := range a.Risks {
		a.Risks[i].Why = uniqueMessages(a.Risks[i].Why)
	}
	a.Action = chooseAction(in, a, all)
	return a
}

// uniqueMessages drops repeated reasons (e.g. the 3-10 rule met on two recent days).
func uniqueMessages(ms []i18n.Message) []i18n.Message {
	seen := map[string]bool{}
	out := ms[:0]
	for _, m := range ms {
		k := fmt.Sprint(m.Key, m.Params)
		if !seen[k] {
			seen[k] = true
			out = append(out, m)
		}
	}
	return out
}

func levelOf(s string) models.Level {
	switch s {
	case "high":
		return models.High
	case "medium":
		return models.Medium
	}
	return models.Low
}

func chooseAction(in Input, a Assessment, hours []models.Hour) Action {
	risks := append([]DiseaseRisk(nil), a.Risks...)
	// Highest level first; on ties downy mildew (fastest, most damaging) first.
	sort.SliceStable(risks, func(i, j int) bool { return levelOf(risks[i].Level) > levelOf(risks[j].Level) })
	rainSince := func(from, to time.Time) float64 {
		s := 0.0
		for _, h := range hours {
			if !h.TS.Before(from) && h.TS.Before(to) && !math.IsNaN(h.RainMM) {
				s += h.RainMM
			}
		}
		return s
	}
	unprotected := map[string]bool{}
	var monitor *Action
	for _, r := range risks {
		if levelOf(r.Level) == models.Low {
			continue
		}
		ps := journal.ProtectionStatus(protectingEntries(in.Journal, r.Disease), in.BlockID, "", in.Now, rainSince)
		if ps.Protected {
			if monitor == nil {
				monitor = &Action{Kind: "monitor", Disease: r.Disease, Title: i18n.M("advice.action.monitor.title"), Reason: ps.Message}
			}
			continue
		}
		unprotected[r.Disease] = true
	}
	hot := maxTemp(hours, in.Now, 72*time.Hour) > SulphurMaxTempC
	copperLeft := parcel.CopperRemainingKgHa(in.Copper, in.Now)
	// Both mildews at once: one pass with a copper + sulphur product.
	if unprotected[models.DiseaseDowny] && unprotected[models.DiseasePowdery] && !hot && copperLeft >= CopperReserveKgHa {
		return Action{Kind: "spray", Disease: models.DiseaseDowny, Product: ProductCopperSulphur, Title: i18n.M("advice.action.both.copper_sulphur.title"), Reason: i18n.M("copper.remaining", "remaining_kg", math.Round(copperLeft*10)/10)}
	}
	for _, r := range risks {
		if !unprotected[r.Disease] {
			continue
		}
		switch r.Disease {
		case models.DiseaseDowny:
			left := copperLeft
			if left < CopperReserveKgHa {
				return Action{Kind: "canopy", Disease: r.Disease, Product: ProductCOSOGA, Title: i18n.M("advice.action.downy.no_copper.title"), Reason: i18n.M("copper.limit_reached")}
			}
			return Action{Kind: "spray", Disease: r.Disease, Product: ProductCopper, Title: i18n.M("advice.action.downy.copper.title"), Reason: i18n.M("copper.remaining", "remaining_kg", math.Round(left*10)/10)}
		case models.DiseasePowdery:
			if hot {
				return Action{Kind: "spray", Disease: r.Disease, Product: ProductKHCO3, Title: i18n.M("advice.action.powdery.khco3.title"), Reason: i18n.M("advice.reason.too_hot_for_sulphur", "limit", SulphurMaxTempC)}
			}
			return Action{Kind: "spray", Disease: r.Disease, Product: ProductSulphur, Title: i18n.M("advice.action.powdery.sulphur.title"), Reason: i18n.M(r.Why[0].Key, paramsOf(r.Why[0])...)}
		case models.DiseaseGreyMould:
			return Action{Kind: "spray", Disease: r.Disease, Product: ProductBiological, Title: i18n.M("advice.action.grey.bio.title"), Reason: i18n.M("advice.reason.grey.canopy")}
		}
	}
	if monitor != nil {
		return *monitor
	}
	return Action{Kind: "none", Title: i18n.M("advice.action.none.title"), Reason: i18n.M("advice.action.none.low_risk")}
}

func paramsOf(m i18n.Message) []any {
	var kv []any
	for k, v := range m.Params {
		kv = append(kv, k, v)
	}
	return kv
}

// maxTemp returns the highest temperature from now-window/2 to now+window (measured or forecast).
func maxTemp(hours []models.Hour, now time.Time, window time.Duration) float64 {
	m := math.Inf(-1)
	for _, h := range hours {
		if h.TS.After(now.Add(-window/2)) && h.TS.Before(now.Add(window)) && h.TempC > m {
			m = h.TempC
		}
	}
	return m
}

// Covers reports whether a product protects against a disease. Codes are the
// app's (Products in models.dart): bakar, sumpor, bakar_sumpor; free-text names
// are matched by their active substance. A preparation from the user's library
// counts only against the diseases ticked for it, so foliar feeds and homemade
// extracts never hide a real risk.
func Covers(p journal.Product, disease string) bool {
	if p.Category != "" {
		for _, t := range p.Targets {
			if t == disease {
				return true
			}
		}
		return false
	}
	text := strings.ToLower(p.ActiveSub + " " + p.Name)
	has := func(words ...string) bool {
		for _, w := range words {
			if strings.Contains(text, w) {
				return true
			}
		}
		return false
	}
	switch disease {
	case models.DiseaseDowny:
		return has("bakar", "copper", "cu-", "bordo", "cos_oga", "cos-oga", "laminarin")
	case models.DiseasePowdery:
		return has("sumpor", "sulph", "sulf", "bikarbonat", "bicarbonat", "hydrogen", "laminarin", "cos_oga", "cos-oga", "ulje pomorandze", "orange")
	case models.DiseaseGreyMould:
		return has("bioloski_botritis", "bacillus", "aureobasidium", "pythium", "bikarbonat", "bicarbonat")
	}
	return false
}

// protectingEntries keeps the protection entries with a product that covers the disease.
func protectingEntries(entries []journal.Entry, disease string) []journal.Entry {
	var out []journal.Entry
	for _, e := range entries {
		if e.Kind != journal.Protection {
			continue
		}
		for _, p := range e.Products {
			if Covers(p, disease) {
				e.Target = ""
				out = append(out, e)
				break
			}
		}
	}
	return out
}
