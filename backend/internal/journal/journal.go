// Package journal is the vineyard work log: every agrotechnical operation and
// every protection treatment, per variety block. From it the app derives the
// current state of the vineyard (is protection still on, how much copper and
// nitrogen went on, when was the last pruning, …).
package journal

import (
	"errors"
	"math"
	"strings"
	"time"

	"vinograd/backend/internal/i18n"
)

// Kind is the type of work done.
type Kind string

const (
	Pruning        Kind = "rezidba"          // zimska rezidba
	GreenPruning   Kind = "zelena_rezidba"   // zalamanje, plevljenje zaperaka, defolijacija
	Tying          Kind = "vezivanje"        // vezivanje i podizanje žica
	Fertilizing    Kind = "djubrenje"        // đubrenje
	Protection     Kind = "zastita"          // tretman sredstvom za zaštitu bilja
	SoilWork       Kind = "obrada_zemljista" // obrada, malčiranje
	Mowing         Kind = "kosenje"          // košenje međuredova
	Irrigation     Kind = "navodnjavanje"
	Harvest        Kind = "berba"
	Observation    Kind = "zapazanje" // fenofaza, simptomi bolesti, štetočine
	OtherOperation Kind = "ostalo"
)

// Product is a fertilizer or plant protection product used in an entry.
type Product struct {
	Name        string
	ActiveSub   string  // aktivna materija, e.g. "bakar-hidroksid", "sumpor"
	DoseHa      float64 // kg or L per hectare
	Unit        string  // "kg" or "L"
	CopperShare float64 // share of metallic copper, 0..1 (0 if none)
	NShare      float64 // share of nitrogen, 0..1 (0 if none)
	// Fertilizers: the rest of the composition, shares 0..1 (P and K as P2O5 and K2O).
	PShare  float64 `json:",omitempty"`
	KShare  float64 `json:",omitempty"`
	CaShare float64 `json:",omitempty"`
	MgShare float64 `json:",omitempty"`
	SShare  float64 `json:",omitempty"`
	OMShare float64 `json:",omitempty"`
	Organic bool    // allowed in organic production (from the curated product list)
	PHIDays int     // karenca in days

	// From the preparations library (empty for entries made before the library):
	// what went into the sprayer tank.
	ProductID        int64    `json:",omitempty"`
	Category         Category `json:",omitempty"`
	Amount           float64  `json:",omitempty"` // total put in the tank(s), kg or L
	ConcentrationPct float64  `json:",omitempty"` // amount / water × 100
	Targets          []string `json:",omitempty"` // diseases it protects against (only for library products)
}

// Entry is one logged piece of work on a block.
type Entry struct {
	ID         string
	BlockID    string
	Kind       Kind
	Start      time.Time
	End        time.Time // zero = same as Start
	AreaHa     float64   // treated area
	WaterL     float64   // water used for spraying, litres (0 = not entered)
	Products   []Product
	Target     string // target disease or pest, for protection
	Phenophase string
	Note       string

	// Places: the varieties in the vineyards where the work was done.
	// Empty means the whole holding (entries made before places existed).
	Places []Place

	// Symptoms: what an observation found, per disease. A disease that is not
	// listed was not looked for; "none" means it was and there was nothing.
	Symptoms []Symptom
}

// Amount is how much of a disease was seen.
type Amount string

const (
	AmountNone Amount = "none"
	AmountFew  Amount = "few"
	AmountMany Amount = "many"
)

// Symptom is one disease looked for on a walk through the vineyard.
type Symptom struct {
	Disease string `json:"disease"`
	Amount  Amount `json:"amount"`
}

// Seen reports whether the disease was found.
func (s Symptom) Seen() bool { return s.Amount != AmountNone }

// Place is one variety in one vineyard (parcel).
type Place struct {
	Vineyard int64  `json:"vineyard"`
	Variety  string `json:"variety"`
}

// SamePlace compares places, ignoring the case of the variety name.
func SamePlace(a, b Place) bool {
	return a.Vineyard == b.Vineyard && strings.EqualFold(strings.TrimSpace(a.Variety), strings.TrimSpace(b.Variety))
}

// WithoutPlaces returns ps minus every place in drop.
func WithoutPlaces(ps, drop []Place) []Place {
	out := []Place{}
	for _, p := range ps {
		gone := false
		for _, d := range drop {
			if SamePlace(p, d) {
				gone = true
				break
			}
		}
		if !gone {
			out = append(out, p)
		}
	}
	return out
}

// Validate checks the entry before it is saved.
func (e Entry) Validate() error {
	if e.BlockID == "" || e.Kind == "" || e.Start.IsZero() {
		return errors.New("journal: block, kind and start are required")
	}
	if !e.End.IsZero() && e.End.Before(e.Start) {
		return errors.New("journal: end is before start")
	}
	if e.WaterL < 0 || e.AreaHa < 0 {
		return errors.New("journal: invalid water or area")
	}
	if len(e.Places) > 200 {
		return errors.New("journal: too many places")
	}
	for i, p := range e.Places {
		if p.Vineyard <= 0 || len(p.Variety) > 80 {
			return errors.New("journal: invalid place")
		}
		for _, q := range e.Places[:i] {
			if SamePlace(p, q) {
				return errors.New("journal: duplicate place")
			}
		}
	}
	if len(e.Symptoms) > 0 && e.Kind != Observation {
		return errors.New("journal: symptoms belong to an observation")
	}
	for i, x := range e.Symptoms {
		if !ValidTarget(x.Disease) || x.Amount != AmountNone && x.Amount != AmountFew && x.Amount != AmountMany {
			return errors.New("journal: invalid symptom")
		}
		for _, y := range e.Symptoms[:i] {
			if x.Disease == y.Disease {
				return errors.New("journal: duplicate symptom")
			}
		}
	}
	if e.Kind == Protection && len(e.Products) == 0 {
		return errors.New("journal: a protection entry needs at least one product")
	}
	for _, p := range e.Products {
		if p.DoseHa < 0 || p.Amount < 0 || p.ConcentrationPct < 0 {
			return errors.New("journal: invalid product dose or share")
		}
		for _, x := range []float64{p.CopperShare, p.NShare, p.PShare, p.KShare, p.CaShare, p.MgShare, p.SShare, p.OMShare} {
			if x < 0 || x > 1 {
				return errors.New("journal: invalid product dose or share")
			}
		}
	}
	return nil
}

// When protection is considered washed off or outgrown. Tunable by the agronomist.
const (
	WashOffRainMM     = 25.0 // cumulative rain since the treatment
	MaxProtectionDays = 10   // contact products, regardless of rain (new growth is unprotected)
)

// RainFunc returns the rain in mm between two times (from station data or forecast).
type RainFunc func(from, to time.Time) float64

// ProtectionState describes whether a block is still protected against a target.
type ProtectionState struct {
	Protected   bool
	LastEntry   *Entry
	RainSinceMM float64
	DaysSince   int
	Message     i18n.Message // translatable explanation for the user
}

// ProtectionStatus returns the protection state of a block for one target disease at time now.
// target "" matches any protection entry.
func ProtectionStatus(entries []Entry, blockID, target string, now time.Time, rain RainFunc) ProtectionState {
	var last *Entry
	for i := range entries {
		e := &entries[i]
		if e.BlockID != blockID || e.Kind != Protection || e.Start.After(now) {
			continue
		}
		if target != "" && e.Target != "" && e.Target != target {
			continue
		}
		if last == nil || e.Start.After(last.Start) {
			last = e
		}
	}
	if last == nil {
		return ProtectionState{Message: i18n.M("protection.none")}
	}
	st := ProtectionState{LastEntry: last, RainSinceMM: rain(last.Start, now), DaysSince: int(now.Sub(last.Start).Hours() / 24)}
	switch {
	case st.RainSinceMM >= WashOffRainMM:
		st.Message = i18n.M("protection.washed_off", "rain_mm", round1(st.RainSinceMM))
	case st.DaysSince >= MaxProtectionDays:
		st.Message = i18n.M("protection.expired", "days", st.DaysSince)
	default:
		st.Protected = true
		st.Message = i18n.M("protection.active", "days", st.DaysSince, "rain_mm", round1(st.RainSinceMM))
	}
	return st
}

func round1(x float64) float64 { return math.Round(x*10) / 10 }

// Totals per hectare for one block and calendar year.
type Totals struct {
	CopperKgHa   float64
	NitrogenKgHa float64
	P2O5KgHa     float64
	K2OKgHa      float64
}

// YearTotals sums metallic copper, nitrogen, P2O5 and K2O applied per hectare in a year.
func YearTotals(entries []Entry, blockID string, year int) Totals {
	var t Totals
	for _, e := range entries {
		if e.BlockID != blockID || e.Start.Year() != year {
			continue
		}
		for _, p := range e.Products {
			t.CopperKgHa += p.DoseHa * p.CopperShare
			t.NitrogenKgHa += p.DoseHa * p.NShare
			t.P2O5KgHa += p.DoseHa * p.PShare
			t.K2OKgHa += p.DoseHa * p.KShare
		}
	}
	return t
}

// AllKinds lists every kind of work, in the order the app offers them.
var AllKinds = []Kind{Pruning, GreenPruning, Tying, Fertilizing, Protection, SoilWork, Mowing, Irrigation, Harvest, Observation, OtherOperation}

// Label is the translatable name of a kind of work.
func (k Kind) Label() i18n.Message { return i18n.M("journal.kind." + string(k)) }
