package api

import (
	"math"
	"net/http"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/store"
)

// MessageJSON is a translatable text: the key (for the app) and the text in the asked language.
type MessageJSON struct {
	Key  string `json:"key"`
	Text string `json:"text"`
}

// RiskJSON is one disease on the Today screen.
type RiskJSON struct {
	Disease string        `json:"disease"`
	Level   string        `json:"level"` // low, medium, high
	Why     []MessageJSON `json:"why"`
}

// TodayJSON is the Today screen.
type TodayJSON struct {
	Date           time.Time     `json:"date"`
	Phase          string        `json:"phase"`
	TemperatureC   *float64      `json:"temperature_c"`
	Sky            string        `json:"sky"`   // weather now: clear, partly, cloudy, fog, rain, snow, storm; "" unknown
	Night          bool          `json:"night"` // the sun is down (moon instead of sun)
	ActionTitle    MessageJSON   `json:"action_title"`
	ActionReason   MessageJSON   `json:"action_reason"`
	Why            []MessageJSON `json:"why"`
	ActionKind     string        `json:"action_kind"`    // journal kind to open when the user acts
	ActionProduct  string        `json:"action_product"` // product code for the entry form, "" if none
	Risks          []RiskJSON    `json:"risks"`
	RainDate       *string       `json:"rain_date"` // next forecast day with rain (or last forecast day)
	RainMM         float64       `json:"rain_mm"`
	LeafWetHours   int           `json:"leaf_wet_hours"`
	ProtectedUntil *string       `json:"protected_until"` // null: not protected

	// Advice for each variety in each vineyard (its own phenophase and its own
	// protection from the journal). The fields above are the most urgent one.
	// Empty when the holding has no varieties entered.
	Places []PlaceTodayJSON `json:"places"`

	// Outlook is the risk expected from the weather forecast, apart from today's
	// risk above. Null when the forecast is not available.
	Outlook *OutlookJSON `json:"outlook"`

	// Window is the best time for the spraying in ActionTitle; WindowNote says why
	// there is none. Both are null when there is nothing to spray or no forecast.
	Window     *SprayWindowJSON `json:"window"`
	WindowNote *MessageJSON     `json:"window_note"`

	// Backup is set when the nightly database backup has a problem.
	Backup *BackupJSON `json:"backup,omitempty"`

	actionDisease string // the disease the action is against, for notifications
}

// PlaceTodayJSON is the advice for one variety in one vineyard.
type PlaceTodayJSON struct {
	Vineyard       int64         `json:"vineyard"`
	VineyardName   string        `json:"vineyard_name"`
	Variety        string        `json:"variety"`
	Phase          string        `json:"phase"`
	ActionTitle    MessageJSON   `json:"action_title"`
	ActionReason   MessageJSON   `json:"action_reason"`
	ActionKind     string        `json:"action_kind"`
	ActionProduct  string        `json:"action_product"`
	Risks          []RiskJSON    `json:"risks"`
	Why            []MessageJSON `json:"why"`
	ProtectedUntil *string       `json:"protected_until"`
	Outlook        *OutlookJSON  `json:"outlook"`

	actionDisease string
}

// OutlookJSON is the disease risk expected in the coming days (an estimate).
type OutlookJSON struct {
	Days    []OutlookDayJSON    `json:"days"`
	Warning *OutlookWarningJSON `json:"warning"` // null: nothing new to prepare for
	Note    *MessageJSON        `json:"note"`    // why there is nothing to forecast (out of season)
}

// OutlookDayJSON is one day with the expected level of each disease.
type OutlookDayJSON struct {
	Date  string     `json:"date"`
	Risks []RiskJSON `json:"risks"`
}

// OutlookWarningJSON is the most urgent expected infection and what prevents it.
type OutlookWarningJSON struct {
	Date         string        `json:"date"`   // the conditions are expected on this day
	ActBy        string        `json:"act_by"` // the last good day for the measure
	Disease      string        `json:"disease"`
	Level        string        `json:"level"`
	ActionKind   string        `json:"action_kind"` // spray, canopy, monitor
	ActionTitle  MessageJSON   `json:"action_title"`
	ActionReason MessageJSON   `json:"action_reason"`
	Why          []MessageJSON `json:"why"`

	// Window is the best time for the spraying; WindowNote says why there is none.
	// Both are null when there is nothing to spray or the forecast has no wind.
	Window     *SprayWindowJSON `json:"window"`
	WindowNote *MessageJSON     `json:"window_note"`
}

// windowLayout is the format of the times in SprayWindowJSON.
const windowLayout = "2006-01-02T15:04"

// SprayWindowJSON is a time for spraying, in the vineyard's local time (no zone).
type SprayWindowJSON struct {
	From       string      `json:"from"` // 2026-06-12T06:00
	To         string      `json:"to"`
	Conditions MessageJSON `json:"conditions"`
}

// place is a variety in a vineyard of the holding.
type place struct {
	journal.Place
	name string
}

// holdingPlaces lists every variety of every vineyard (parcel) of the holding.
func holdingPlaces(v store.Vineyard) []place {
	var out []place
	for _, p := range v.Parcels {
		for _, name := range p.Varieties {
			out = append(out, place{Place: journal.Place{Vineyard: p.ID, Variety: name}, name: p.Name})
		}
	}
	return out
}

// journalFor keeps the entries that apply to a place: those naming it and
// those without places (whole holding).
func journalFor(es []journal.Entry, p journal.Place) []journal.Entry {
	var out []journal.Entry
	for _, e := range es {
		if len(e.Places) == 0 {
			out = append(out, e)
			continue
		}
		for _, q := range e.Places {
			if journal.SamePlace(p, q) {
				out = append(out, e)
				break
			}
		}
	}
	return out
}

var levelRank = map[string]int{"low": 0, "medium": 1, "high": 2}
var actionRank = map[string]int{string(journal.Protection): 3, string(journal.GreenPruning): 2}

// urgency orders advice: a spraying first, then canopy work, then the highest risk.
func urgency(t TodayJSON) int {
	top := 0
	for _, r := range t.Risks {
		if levelRank[r.Level] > top {
			top = levelRank[r.Level]
		}
	}
	return actionRank[t.ActionKind]*10 + top
}

// Advice codes the app's spraying form can start from: it picks the library
// preparation with that code (bakar_sumpor: both). Others open it with "drugo".
var appProducts = map[string]bool{advice.ProductCopper: true, advice.ProductSulphur: true, advice.ProductCopperSulphur: true,
	advice.ProductKHCO3: true, advice.ProductBiological: true, advice.ProductCOSOGA: true}

func (s *Server) today(w http.ResponseWriter, r *http.Request) {
	pref := r.URL.Query().Get("lang")
	if pref == "" {
		pref = r.Header.Get("Accept-Language")
	}
	lang := s.Catalog.Match(pref)
	d, err := s.load(r.Context(), s.now().Add(-advice.Lookback))
	if err != nil {
		if err == errNoStation {
			writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": err.Error()})
			return
		}
		s.fail(w, err)
		return
	}
	v, err := s.DB.Vineyard(r.Context(), d.parcel.VineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	fc, _ := s.forecast(r.Context(), d.parcel)
	out := s.buildToday(d, lang, fc, holdingPlaces(v)...)
	out.Backup = s.backupProblem(lang)
	writeJSON(w, http.StatusOK, out)
}

// buildToday gives the advice for the whole holding, or for each place when
// places are given (the most urgent one fills the top-level fields).
func (s *Server) buildToday(d data, lang string, f forecast.Forecast, places ...place) TodayJSON {
	fc := f.Days
	var out TodayJSON
	if len(places) == 0 {
		out = s.assessToday(d, lang, d.journal, f.Hours)
	} else {
		best := -1
		all := make([]PlaceTodayJSON, 0, len(places))
		for _, p := range places {
			t := s.assessToday(d, lang, journalFor(d.journal, p.Place), f.Hours)
			all = append(all, PlaceTodayJSON{Vineyard: p.Vineyard, VineyardName: p.name, Variety: p.Variety, Phase: t.Phase,
				ActionTitle: t.ActionTitle, ActionReason: t.ActionReason, ActionKind: t.ActionKind, ActionProduct: t.ActionProduct,
				Risks: t.Risks, Why: t.Why, ProtectedUntil: t.ProtectedUntil, Outlook: t.Outlook, actionDisease: t.actionDisease})
			if best < 0 || urgency(t) > best {
				best = urgency(t)
				out = t
			}
		}
		out.Places = all
		out.Outlook = mergeOutlooks(all)
	}
	if out.Places == nil {
		out.Places = []PlaceTodayJSON{}
	}
	if len(fc) > 0 {
		rain := fc[len(fc)-1]
		for _, f := range fc {
			if f.RainMM >= 1 {
				rain = f
				break
			}
		}
		ds := rain.Date.Format(time.DateOnly)
		out.RainDate, out.RainMM = &ds, r2(rain.RainMM)
	}
	out.Sky, out.Night = skyNow(f.Now, d.hours, d.now)
	return out
}

// skyNow is the weather icon next to the current temperature: Open-Meteo's
// weather now, corrected by the station (it rains at the vineyard now). Without
// Open-Meteo the station still tells rain, and night by the sun's radiation.
func skyNow(now *forecast.Now, hours []models.Hour, at time.Time) (string, bool) {
	sky, night, known := forecast.Unknown, false, false
	if now != nil {
		sky, night, known = now.Sky, now.Night, true
	}
	// The last measured hour, if it is recent.
	for i := len(hours) - 1; i >= 0; i-- {
		h := hours[i]
		if !h.Measured() {
			continue
		}
		if at.Sub(h.TS) > 3*time.Hour {
			break
		}
		if !math.IsNaN(h.RainMM) && h.RainMM >= 0.2 && sky != forecast.Storm && sky != forecast.Snow {
			sky = forecast.Rain
		}
		if !known && !math.IsNaN(h.SolarW) {
			night = h.SolarW < 5
		}
		break
	}
	return string(sky), night
}

// mergeOutlooks gives the holding's outlook: the highest level of any place for
// each day, and the most urgent warning.
func mergeOutlooks(places []PlaceTodayJSON) *OutlookJSON {
	var out *OutlookJSON
	for _, p := range places {
		o := p.Outlook
		if o == nil {
			continue
		}
		if out == nil {
			out = &OutlookJSON{Days: []OutlookDayJSON{}, Note: o.Note}
		}
		if o.Note == nil { // at least one place is in season
			out.Note = nil
		}
		if len(out.Days) == 0 {
			for _, d := range o.Days {
				out.Days = append(out.Days, OutlookDayJSON{Date: d.Date, Risks: append([]RiskJSON(nil), d.Risks...)})
			}
		} else {
			for i := range o.Days { // same forecast, same days and diseases
				for j, r := range o.Days[i].Risks {
					if levelRank[r.Level] > levelRank[out.Days[i].Risks[j].Level] {
						out.Days[i].Risks[j] = r
					}
				}
			}
		}
		if moreUrgent(o.Warning, out.Warning) {
			out.Warning = o.Warning
		}
	}
	return out
}

// moreUrgent: something to do beats watching, then the higher level, then the earlier day.
func moreUrgent(a, b *OutlookWarningJSON) bool {
	if a == nil || b == nil {
		return a != nil
	}
	if am, bm := a.ActionKind == "monitor", b.ActionKind == "monitor"; am != bm {
		return bm
	}
	if a.Level != b.Level {
		return levelRank[a.Level] > levelRank[b.Level]
	}
	return a.Date < b.Date
}

func windowJSON(w *advice.SprayWindow, none *i18n.Message, loc *time.Location, T func(i18n.Message) MessageJSON) (*SprayWindowJSON, *MessageJSON) {
	if w != nil {
		return &SprayWindowJSON{From: w.From.In(loc).Format(windowLayout), To: w.To.In(loc).Format(windowLayout), Conditions: T(w.Conditions)}, nil
	}
	if none != nil {
		n := T(*none)
		return nil, &n
	}
	return nil, nil
}

func outlookJSON(o *advice.Outlook, loc *time.Location, T func(i18n.Message) MessageJSON) *OutlookJSON {
	if o == nil {
		return nil
	}
	all := func(ms []i18n.Message) []MessageJSON {
		out := []MessageJSON{}
		for _, m := range ms {
			out = append(out, T(m))
		}
		return out
	}
	out := &OutlookJSON{Days: []OutlookDayJSON{}}
	if o.Note != nil {
		n := T(*o.Note)
		out.Note = &n
	}
	for _, d := range o.Days {
		dj := OutlookDayJSON{Date: d.Date.Format(time.DateOnly), Risks: []RiskJSON{}}
		for _, r := range d.Risks {
			dj.Risks = append(dj.Risks, RiskJSON{Disease: r.Disease, Level: r.Level, Why: all(r.Why)})
		}
		out.Days = append(out.Days, dj)
	}
	if w := o.Warning; w != nil {
		out.Warning = &OutlookWarningJSON{Date: w.Date.Format(time.DateOnly), ActBy: w.ActBy.Format(time.DateOnly), Disease: w.Disease, Level: w.Level,
			ActionKind: w.Action.Kind, ActionTitle: T(w.Action.Title), ActionReason: T(w.Action.Reason), Why: all(w.Why)}
		out.Warning.Window, out.Warning.WindowNote = windowJSON(w.Window, w.NoWindow, loc, T)
	}
	return out
}

// todayInput is what today's risk is computed from, for the journal of one place.
func (s *Server) todayInput(d data, entries []journal.Entry) advice.Input {
	return advice.Input{Now: d.now, Loc: s.Loc, Hours: d.hours, Journal: entries, BlockID: journalBlock(d.parcel.ID), Copper: copperApps(entries)}
}

// assessToday runs the disease models with the journal of one place. Today's
// risk uses the station's measurements only; the forecast goes to the outlook.
func (s *Server) assessToday(d data, lang string, entries []journal.Entry, fc []models.Hour) TodayJSON {
	T := func(m i18n.Message) MessageJSON { return MessageJSON{Key: m.Key, Text: s.Catalog.T(lang, m)} }
	block := d.parcel.ID
	blockID := journalBlock(block)
	var measured []models.Hour
	for _, h := range d.hours {
		if h.Measured() {
			measured = append(measured, h)
		}
	}
	in := s.todayInput(d, entries)
	a := advice.Assess(in)

	ahead := advice.Forecast(in, a, fc)
	out := TodayJSON{Date: d.now, Phase: a.Phase, ActionTitle: T(a.Action.Title), ActionReason: T(a.Action.Reason),
		LeafWetHours: a.LeafWetHours24, Outlook: outlookJSON(ahead, s.Loc, T), Why: []MessageJSON{}, Risks: []RiskJSON{},
		actionDisease: a.Action.Disease}
	if ahead != nil {
		out.Window, out.WindowNote = windowJSON(ahead.Today, ahead.TodayNone, s.Loc, T)
	}
	if n := len(measured); n > 0 {
		out.TemperatureC = ptr(measured[n-1].TempC)
	}

	// Reasons: the elevated risks first; if all are low, what the models said anyway.
	seen := map[string]bool{}
	add := func(m i18n.Message) {
		j := T(m)
		if !seen[j.Text] {
			seen[j.Text] = true
			out.Why = append(out.Why, j)
		}
	}
	elevated := false
	for _, r := range a.Risks {
		rj := RiskJSON{Disease: r.Disease, Level: r.Level, Why: []MessageJSON{}}
		for _, m := range r.Why {
			rj.Why = append(rj.Why, T(m))
		}
		out.Risks = append(out.Risks, rj)
		if r.Level != models.Low.String() {
			elevated = true
			for _, m := range r.Why {
				add(m)
			}
		}
	}
	if !elevated {
		for _, r := range a.Risks {
			for _, m := range r.Why {
				add(m)
			}
		}
	}
	ps := journal.ProtectionStatus(entries, blockID, "", d.now, rainBetween(d.hours))
	if ps.LastEntry != nil {
		add(ps.Message)
		if ps.Protected {
			u := ps.LastEntry.Start.AddDate(0, 0, journal.MaxProtectionDays).In(s.Loc).Format(time.DateOnly)
			out.ProtectedUntil = &u
		}
	}
	for _, n := range a.Notes {
		add(n)
	}
	add(i18n.M("advice.disclaimer"))

	switch a.Action.Kind {
	case "spray":
		out.ActionKind = string(journal.Protection)
		out.ActionProduct = "drugo"
		if appProducts[a.Action.Product] {
			out.ActionProduct = a.Action.Product
		}
	case "canopy":
		out.ActionKind = string(journal.GreenPruning)
	default:
		if a.Phase == advice.PhaseDormant {
			out.ActionKind = string(journal.Pruning)
		} else {
			out.ActionKind = string(journal.Observation)
		}
	}

	return out
}

func journalBlock(parcelID int64) string { return store.ParcelBlockID(parcelID) }
