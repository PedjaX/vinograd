package api

import (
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
	writeJSON(w, http.StatusOK, s.buildToday(d, lang, s.forecast(r.Context(), d.parcel)))
}

func (s *Server) buildToday(d data, lang string, fc []forecast.Day) TodayJSON {
	T := func(m i18n.Message) MessageJSON { return MessageJSON{Key: m.Key, Text: s.Catalog.T(lang, m)} }
	block := d.parcel.ID
	blockID := journalBlock(block)
	var measured []models.Hour
	for _, h := range d.hours {
		if h.Measured() {
			measured = append(measured, h)
		}
	}
	a := advice.Assess(advice.Input{Now: d.now, Loc: s.Loc, Hours: d.hours, Journal: d.journal, BlockID: blockID, Copper: copperApps(d.journal)})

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
	ps := journal.ProtectionStatus(d.journal, blockID, "", d.now, rainBetween(d.hours))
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
	return out
}

func journalBlock(parcelID int64) string { return store.ParcelBlockID(parcelID) }
