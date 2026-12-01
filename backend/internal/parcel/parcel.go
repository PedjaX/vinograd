// Package parcel models a vineyard parcel split into variety blocks, computes
// their area and keeps the organic copper budget per block.
package parcel

import (
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
	"time"
)

// Point is a WGS84 coordinate in decimal degrees.
type Point struct {
	Lat, Lon float64
}

// ParseLatLon parses coordinates as copied from Google Maps, e.g. "45.25510, 19.84520".
func ParseLatLon(s string) (Point, error) {
	parts := strings.Split(s, ",")
	if len(parts) != 2 {
		return Point{}, fmt.Errorf("parcel: expected \"lat, lon\", got %q", s)
	}
	lat, err1 := strconv.ParseFloat(strings.TrimSpace(parts[0]), 64)
	lon, err2 := strconv.ParseFloat(strings.TrimSpace(parts[1]), 64)
	if err1 != nil || err2 != nil {
		return Point{}, fmt.Errorf("parcel: invalid coordinates %q", s)
	}
	if lat < -90 || lat > 90 || lon < -180 || lon > 180 {
		return Point{}, fmt.Errorf("parcel: coordinates out of range %q", s)
	}
	return Point{Lat: lat, Lon: lon}, nil
}

// Planting describes how a block is planted.
type Planting struct {
	Rows         int     // number of rows
	RowLengthM   float64 // length of one row in metres
	RowSpacingM  float64 // distance between rows in metres
	VineSpacingM float64 // distance between vines in a row in metres (optional, for vine count)
}

// AreaM2 is the planted area: rows × row length × row spacing.
func (p Planting) AreaM2() (float64, error) {
	if p.Rows <= 0 || p.RowLengthM <= 0 || p.RowSpacingM <= 0 {
		return 0, errors.New("parcel: rows, row length and row spacing must be positive")
	}
	return float64(p.Rows) * p.RowLengthM * p.RowSpacingM, nil
}

// Vines is the approximate number of vines (0 if vine spacing is unknown).
func (p Planting) Vines() int {
	if p.VineSpacingM <= 0 || p.Rows <= 0 {
		return 0
	}
	return p.Rows * int(math.Floor(p.RowLengthM/p.VineSpacingM+1e-9))
}

const earthRadiusM = 6371008.8

// PolygonAreaM2 returns the area of a closed polygon on the WGS84 sphere
// (adequate for parcels; error well under 0.5% at vineyard scale).
// The first point does not need to be repeated at the end.
func PolygonAreaM2(pts []Point) (float64, error) {
	if len(pts) < 3 {
		return 0, errors.New("parcel: a polygon needs at least 3 points")
	}
	rad := math.Pi / 180
	var sum float64
	for i := range pts {
		a, b := pts[i], pts[(i+1)%len(pts)]
		sum += (b.Lon - a.Lon) * rad * (2 + math.Sin(a.Lat*rad) + math.Sin(b.Lat*rad))
	}
	return math.Abs(sum) * earthRadiusM * earthRadiusM / 2, nil
}

// Variety is any grapevine cultivar; susceptibility is set by the user or agronomist (0 = unknown, 1 low … 3 high).
type Variety struct {
	Name          string
	DownyMildew   int
	PowderyMildew int
	GreyMould     int
}

// Block is one variety planted on part of a parcel.
type Block struct {
	Variety  Variety
	Planting Planting
}

// Parcel is a cadastral parcel or a user-drawn area.
type Parcel struct {
	Name                  string
	CadastralMunicipality string // katastarska opština, optional
	CadastralNumber       string // broj katastarske parcele, optional
	Boundary              []Point
	Blocks                []Block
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
