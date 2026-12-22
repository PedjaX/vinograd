package api

import (
	"net/http"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/store"
)

// AccuracyJSON compares the symptoms seen in one season with the risk computed
// for the days before them.
type AccuracyJSON struct {
	Year     int                 `json:"year"` // 0: no symptoms logged yet
	Diseases []ScoreJSON         `json:"diseases"`
	Places   []PlaceAccuracyJSON `json:"places"`
}

// ScoreJSON sums up one disease. Hint is set for the whole holding only.
type ScoreJSON struct {
	Disease     string `json:"disease"`
	Hits        int    `json:"hits"`
	Missed      int    `json:"missed"`
	FalseAlarms int    `json:"false_alarms"`
	Hint        string `json:"hint,omitempty"` // few, ok, strict, loose
}

// PlaceAccuracyJSON is one variety in one vineyard, newest observation first.
type PlaceAccuracyJSON struct {
	Vineyard     int64       `json:"vineyard"`
	VineyardName string      `json:"vineyard_name"`
	Variety      string      `json:"variety"`
	Diseases     []ScoreJSON `json:"diseases"`
	Checks       []CheckJSON `json:"checks"`
}

// CheckJSON is one disease of one observation.
type CheckJSON struct {
	EntryID   string  `json:"entry_id"`
	Date      string  `json:"date"`
	Disease   string  `json:"disease"`
	Amount    string  `json:"amount"`  // none, few, many
	Verdict   string  `json:"verdict"` // advice.Verdict*
	Level     string  `json:"level"`   // highest risk before the observation
	RiskFrom  *string `json:"risk_from"`
	RiskTo    *string `json:"risk_to"`
	RecheckOn *string `json:"recheck_on"`
}

func (s *Server) accuracy(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()
	p, err := s.parcel(ctx)
	if err != nil {
		s.fail(w, err)
		return
	}
	es, err := s.DB.Journal(ctx, p.ID)
	if err != nil {
		s.fail(w, err)
		return
	}
	entries, first := lastSymptomSeason(es, s.Loc)
	if first.IsZero() {
		writeJSON(w, http.StatusOK, AccuracyJSON{Diseases: []ScoreJSON{}, Places: []PlaceAccuracyJSON{}})
		return
	}
	v, err := s.DB.Vineyard(ctx, p.VineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	hours, err := s.DB.HourlySeries(ctx, p.StationID, first.Add(-advice.AccuracyLookback), s.now())
	if err != nil {
		s.fail(w, err)
		return
	}
	in := advice.Input{Loc: s.Loc, Hours: hours, Journal: entries, BlockID: journalBlock(p.ID)}
	writeJSON(w, http.StatusOK, buildAccuracy(in, first.In(s.Loc).Year(), accuracyPlaces(v)))
}

// lastSymptomSeason drops the symptoms of all but the latest year that has any
// (in winter that is the season just finished) and returns the first
// observation of that year. The other entries stay: phases and sprayings.
func lastSymptomSeason(es []journal.Entry, loc *time.Location) ([]journal.Entry, time.Time) {
	year := 0
	for _, e := range es {
		if len(e.Symptoms) > 0 {
			year = max(year, e.Start.In(loc).Year())
		}
	}
	var first time.Time
	out := make([]journal.Entry, 0, len(es))
	for _, e := range es {
		if len(e.Symptoms) > 0 {
			if e.Start.In(loc).Year() != year {
				e.Symptoms = nil
			} else if first.IsZero() || e.Start.Before(first) {
				first = e.Start
			}
		}
		out = append(out, e)
	}
	return out, first
}

// accuracyPlaces lists the varieties of every vineyard; a vineyard without
// varieties counts as one place, as in the app.
func accuracyPlaces(v store.Vineyard) []place {
	var out []place
	for _, p := range v.Parcels {
		names := p.Varieties
		if len(names) == 0 {
			names = []string{""}
		}
		for _, n := range names {
			out = append(out, place{Place: journal.Place{Vineyard: p.ID, Variety: n}, name: p.Name})
		}
	}
	return out
}

func buildAccuracy(in advice.Input, year int, places []place) AccuracyJSON {
	out := AccuracyJSON{Year: year, Diseases: []ScoreJSON{}, Places: []PlaceAccuracyJSON{}}
	all := map[string]*advice.Score{}
	single := map[string]*advice.Score{} // each observation counted once
	counted := map[[3]string]bool{}
	for _, p := range places {
		at := in
		at.Journal = journalFor(in.Journal, p.Place)
		checks := advice.CompareSymptoms(at)
		if len(checks) == 0 {
			continue
		}
		pj := PlaceAccuracyJSON{Vineyard: p.Vineyard, VineyardName: p.name, Variety: p.Variety, Checks: []CheckJSON{}}
		here := map[string]*advice.Score{}
		for i := len(checks) - 1; i >= 0; i-- {
			c := checks[i]
			for _, m := range []map[string]*advice.Score{here, all, single} {
				if m[c.Disease] == nil {
					m[c.Disease] = &advice.Score{}
				}
			}
			here[c.Disease].Add(c.Verdict)
			all[c.Disease].Add(c.Verdict)
			if k := [3]string{c.EntryID, c.Disease, c.Verdict}; !counted[k] {
				counted[k] = true
				single[c.Disease].Add(c.Verdict)
			}
			pj.Checks = append(pj.Checks, CheckJSON{EntryID: c.EntryID, Date: c.Date.Format(time.DateOnly), Disease: c.Disease,
				Amount: string(c.Amount), Verdict: c.Verdict, Level: c.Level.String(),
				RiskFrom: dateOrNil(c.RiskFrom), RiskTo: dateOrNil(c.RiskTo), RecheckOn: dateOrNil(c.RecheckOn)})
		}
		pj.Diseases = scores(here, nil)
		out.Places = append(out.Places, pj)
	}
	out.Diseases = scores(all, single)
	return out
}

func scores(m, forHint map[string]*advice.Score) []ScoreJSON {
	out := []ScoreJSON{}
	for _, d := range journal.AllTargets {
		s := m[d]
		if s == nil {
			continue
		}
		j := ScoreJSON{Disease: d, Hits: s.Hits, Missed: s.Missed, FalseAlarms: s.FalseAlarms}
		if h := forHint[d]; h != nil {
			j.Hint = h.Hint()
		}
		out = append(out, j)
	}
	return out
}

func dateOrNil(t time.Time) *string {
	if t.IsZero() {
		return nil
	}
	s := t.Format(time.DateOnly)
	return &s
}
