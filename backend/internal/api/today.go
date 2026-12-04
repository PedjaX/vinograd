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

	// Backup is set when the nightly database backup has a problem.
	Backup *BackupJSON `json:"backup,omitempty"`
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
	out := s.buildToday(d, lang, s.forecast(r.Context(), d.parcel), holdingPlaces(v)...)
	out.Backup = s.backupProblem(lang)
	writeJSON(w, http.StatusOK, out)
}

// buildToday gives the advice for the whole holding, or for each place when
// places are given (the most urgent one fills the top-level fields).
func (s *Server) buildToday(d data, lang string, f forecast.Forecast, places ...place) TodayJSON {
	fc := f.Days
	var out TodayJSON
	if len(places) == 0 {
		out = s.assessToday(d, lang, d.journal)
	} else {
		best := -1
		all := make([]PlaceTodayJSON, 0, len(places))
		for _, p := range places {
			t := s.assessToday(d, lang, journalFor(d.journal, p.Place))
			all = append(all, PlaceTodayJSON{Vineyard: p.Vineyard, VineyardName: p.name, Variety: p.Variety, Phase: t.Phase,
				ActionTitle: t.ActionTitle, ActionReason: t.ActionReason, ActionKind: t.ActionKind, ActionProduct: t.ActionProduct,
				Risks: t.Risks, Why: t.Why, ProtectedUntil: t.ProtectedUntil})
			if best < 0 || urgency(t) > best {
				best = urgency(t)
				out = t
			}
		}
		out.Places = all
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

// assessToday runs the disease models with the journal of one place.
func (s *Server) assessToday(d data, lang string, entries []journal.Entry) TodayJSON {
	T := func(m i18n.Message) MessageJSON { return MessageJSON{Key: m.Key, Text: s.Catalog.T(lang, m)} }
	block := d.parcel.ID
	blockID := journalBlock(block)
	var measured []models.Hour
	for _, h := range d.hours {
		if h.Measured() {
			measured = append(measured, h)
		}
	}
	a := advice.Assess(advice.Input{Now: d.now, Loc: s.Loc, Hours: d.hours, Journal: entries, BlockID: blockID, Copper: copperApps(entries)})

	out := TodayJSON{Date: d.now, Phase: a.Phase, ActionTitle: T(a.Action.Title), ActionReason: T(a.Action.Reason),
		LeafWetHours: a.LeafWetHours24, Why: []MessageJSON{}, Risks: []RiskJSON{}}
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
