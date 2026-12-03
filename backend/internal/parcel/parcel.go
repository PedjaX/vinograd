// Package parcel holds the planting arithmetic (vines per row) and the organic
// copper budget per hectare.
package parcel

import (
	"math"
	"time"
)

// Planting describes how a block is planted.
type Planting struct {
	Rows         int     // number of rows
	RowLengthM   float64 // length of one row in metres
	RowSpacingM  float64 // distance between rows in metres
	VineSpacingM float64 // distance between vines in a row in metres (optional, for vine count)
}

// Vines is the approximate number of vines (0 if vine spacing is unknown).
func (p Planting) Vines() int {
	if p.VineSpacingM <= 0 || p.Rows <= 0 {
		return 0
	}
	return p.Rows * int(math.Floor(p.RowLengthM/p.VineSpacingM+1e-9))
}

// CopperApplication is one treatment that contained copper.
type CopperApplication struct {
	Date          time.Time
	ProductKgHa   float64 // product dose in kg (or L) per hectare
	CopperShare   float64 // metallic copper share in the product, 0..1 (e.g. 0.50 for 50% Cu)
	TreatedAreaHa float64
}

// CopperKgHa returns metallic copper applied per hectare.
func (a CopperApplication) CopperKgHa() float64 { return a.ProductKgHa * a.CopperShare }

// EU limit from Regulation (EU) 2018/1981: 28 kg Cu/ha over 7 years.
const (
	CopperLimitKgHa = 28.0
	CopperWindow    = 7 // years
)

// CopperUsedKgHa sums copper per hectare in the 7-year window ending at asOf
// (the current calendar year and the six before it).
func CopperUsedKgHa(apps []CopperApplication, asOf time.Time) float64 {
	first := asOf.Year() - CopperWindow + 1
	var sum float64
	for _, a := range apps {
		if y := a.Date.Year(); y >= first && y <= asOf.Year() && !a.Date.After(asOf) {
			sum += a.CopperKgHa()
		}
	}
	return sum
}

// CopperRemainingKgHa is what is still allowed in the current 7-year window.
func CopperRemainingKgHa(apps []CopperApplication, asOf time.Time) float64 {
	return math.Max(0, CopperLimitKgHa-CopperUsedKgHa(apps, asOf))
}
