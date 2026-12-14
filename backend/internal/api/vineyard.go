package api

import (
	"context"
	"encoding/json"
	"errors"
	"math"
	"net/http"
	"strconv"
	"strings"
	"time"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/parcel"
	"vinograd/backend/internal/store"
)

// Row orientations (direction of the row axis).
var orientations = map[string]bool{"": true, "ns": true, "nesw": true, "ew": true, "senw": true}

// ParcelJSON is the vineyard summary the app shows on most screens.
type ParcelJSON struct {
	Name            string   `json:"name"`              // vineyard name
	AreaHa          float64  `json:"area_ha"`           // planted: row length × distance between rows
	CadastralAreaHa float64  `json:"cadastral_area_ha"` // sum of cadastral parcels, 0 = not entered
	Vines           int      `json:"vines"`
	Rows            int      `json:"rows"`
	Parcels         int      `json:"parcels"`
	Varieties       []string `json:"varieties"`
	StationID       string   `json:"station_id"`
	LastDataMinutes int      `json:"last_data_minutes"`
	CopperUsedKgHa  float64  `json:"copper_used_kg_ha"` // this calendar year
	CopperLimitKgHa float64  `json:"copper_limit_kg_ha"`
	Copper7yKgHa    float64  `json:"copper_7y_kg_ha"` // used in the 7-year window
	Lat             *float64 `json:"lat"`             // station position (or the first cadastral parcel), for the map
	Lon             *float64 `json:"lon"`
}

// RowJSON is one row of vines. Either the length or the vine count is
// enough; the other follows from the planting's vine spacing.
type RowJSON struct {
	Variety     string            `json:"variety"`
	LengthM     float64           `json:"length_m"` // 0: vines × vine spacing
	Vines       *int              `json:"vines"`    // null: length / vine spacing
	Orientation string            `json:"orientation"`
	ElevStartM  *float64          `json:"elev_start_m"` // from the terrain model when the row has a line
	ElevEndM    *float64          `json:"elev_end_m"`
	Missing     int               `json:"missing"` // empty places (vines pulled out), the row keeps its length
	Line        [][2]store.LatLon `json:"line"`    // parts of the row on the map, null = not drawn
}

// CadastralJSON is one cadastral parcel.
type CadastralJSON struct {
	Municipality string   `json:"municipality"`
	Number       string   `json:"number"`
	AreaM2       float64  `json:"area_m2"`
	Lat          *float64 `json:"lat"`
	Lon          *float64 `json:"lon"`
}

// ParcelDetailJSON is one vineyard (planting) with its cadastral parcels and rows.
// The fields after Main are computed and ignored when saving.
type ParcelDetailJSON struct {
	ID              int64           `json:"id"`
	Name            string          `json:"name"`
	Cadastral       []CadastralJSON `json:"cadastral"`
	RowSpacingM     float64         `json:"row_spacing_m"`
	VineSpacingM    float64         `json:"vine_spacing_m"`
	Varieties       []string        `json:"varieties"`
	Rows            []RowJSON       `json:"rows"`
	Main            bool            `json:"main"`          // station's planting; holds the journal
	PlantedYear     *int            `json:"planted_year"`  // year of planting, null = not entered
	Boundary        []store.LatLon  `json:"boundary"`      // outline of the vines
	BoundaryMode    string          `json:"boundary_mode"` // walk, satellite, manual or ""
	RowBearingDeg   *float64        `json:"row_bearing_deg"`
	HeadlandStartM  float64         `json:"headland_start_m"`
	HeadlandEndM    float64         `json:"headland_end_m"`
	PassageAtM      *float64        `json:"passage_at_m"`
	PassageWidthM   *float64        `json:"passage_width_m"`
	AreaHa          float64         `json:"area_ha"`
	CadastralAreaHa float64         `json:"cadastral_area_ha"`
	WidthM          float64         `json:"width_m"` // rows × distance between rows
	AvgRowLengthM   float64         `json:"avg_row_length_m"`
	Vines           int             `json:"vines"`
}

// VineyardJSON is the vineyard with all parcels.
type VineyardJSON struct {
	Name    string             `json:"name"`
	Parcels []ParcelDetailJSON `json:"parcels"`
}

// rowVines: vines entered for the row, otherwise length / vine spacing, less
// the empty places.
func rowVines(r store.Row, vineSpacingM float64) int {
	n := parcel.Planting{Rows: 1, RowLengthM: r.LengthM, VineSpacingM: vineSpacingM}.Vines()
	if r.Vines != nil {
		n = *r.Vines
	}
	return max(0, n-r.Missing)
}

// rowLength: length entered for the row, otherwise vines × vine spacing.
func rowLength(r store.Row, vineSpacingM float64) float64 {
	if r.LengthM > 0 || r.Vines == nil {
		return r.LengthM
	}
	return float64(*r.Vines) * vineSpacingM
}

func rowsLength(p store.ParcelDetail) float64 {
	var length float64
	for _, r := range p.Rows {
		length += rowLength(r, p.VineSpacingM)
	}
	return length
}

// parcelArea is the planted area in m²: total row length × distance between rows.
func parcelArea(p store.ParcelDetail) float64 { return rowsLength(p) * p.RowSpacingM }

func cadastralArea(p store.ParcelDetail) float64 {
	var a float64
	for _, c := range p.Cadastral {
		a += c.AreaM2
	}
	return a
}

func parcelVines(p store.ParcelDetail) int {
	n := 0
	for _, r := range p.Rows {
		n += rowVines(r, p.VineSpacingM)
	}
	return n
}

func toDetailJSON(p store.ParcelDetail) ParcelDetailJSON {
	out := ParcelDetailJSON{ID: p.ID, Name: p.Name, Cadastral: []CadastralJSON{}, RowSpacingM: p.RowSpacingM, VineSpacingM: p.VineSpacingM,
		Varieties: p.Varieties, Rows: []RowJSON{}, Main: p.Main, Boundary: p.Boundary, BoundaryMode: p.BoundaryMode,
		RowBearingDeg: p.RowBearingDeg, HeadlandStartM: p.HeadlandStartM, HeadlandEndM: p.HeadlandEndM,
		PassageAtM: p.PassageAtM, PassageWidthM: p.PassageWidthM, PlantedYear: p.PlantedYear, AreaHa: math.Round(parcelArea(p)) / 10000,
		CadastralAreaHa: math.Round(cadastralArea(p)) / 10000, WidthM: r2(float64(len(p.Rows)) * p.RowSpacingM), Vines: parcelVines(p)}
	if len(p.Rows) > 0 {
		out.AvgRowLengthM = r2(rowsLength(p) / float64(len(p.Rows)))
	}
	if out.Varieties == nil {
		out.Varieties = []string{}
	}
	for _, c := range p.Cadastral {
		out.Cadastral = append(out.Cadastral, CadastralJSON{Municipality: c.Municipality, Number: c.Number, AreaM2: c.AreaM2, Lat: c.Lat, Lon: c.Lon})
	}
	for _, r := range p.Rows {
		out.Rows = append(out.Rows, RowJSON{Variety: r.Variety, LengthM: r.LengthM, Vines: r.Vines, Orientation: r.Orientation,
			ElevStartM: r.ElevStartM, ElevEndM: r.ElevEndM, Missing: r.Missing, Line: r.Line})
	}
	return out
}

func toVineyardJSON(v store.Vineyard) VineyardJSON {
	out := VineyardJSON{Name: v.Name, Parcels: []ParcelDetailJSON{}}
	for _, p := range v.Parcels {
		out.Parcels = append(out.Parcels, toDetailJSON(p))
	}
	return out
}

// clean collapses spaces and trims.
func clean(s string) string { return strings.Join(strings.Fields(s), " ") }

var boundaryModes = map[string]bool{"": true, "walk": true, "satellite": true, "manual": true}

func validLatLon(p store.LatLon) bool {
	return p[0] >= -90 && p[0] <= 90 && p[1] >= -180 && p[1] <= 180
}

// fromDetailJSON validates and tidies a parcel sent by the app.
func fromDetailJSON(in ParcelDetailJSON) (store.ParcelDetail, error) {
	p := store.ParcelDetail{Name: clean(in.Name), RowSpacingM: in.RowSpacingM, VineSpacingM: in.VineSpacingM,
		Boundary: in.Boundary, BoundaryMode: in.BoundaryMode, RowBearingDeg: in.RowBearingDeg,
		HeadlandStartM: in.HeadlandStartM, HeadlandEndM: in.HeadlandEndM, PassageAtM: in.PassageAtM, PassageWidthM: in.PassageWidthM,
		PlantedYear: in.PlantedYear}
	for _, b := range in.Boundary {
		if !validLatLon(b) {
			return p, errors.New("parcel: boundary point out of range")
		}
	}
	switch {
	case len(in.Boundary) > 500 || (len(in.Boundary) > 0 && len(in.Boundary) < 3):
		return p, errors.New("parcel: the boundary needs 3 to 500 points")
	case !boundaryModes[in.BoundaryMode]:
		return p, errors.New("parcel: unknown boundary mode")
	case in.RowBearingDeg != nil && (*in.RowBearingDeg < -360 || *in.RowBearingDeg > 360):
		return p, errors.New("parcel: row direction out of range")
	case in.HeadlandStartM < 0 || in.HeadlandStartM > 100 || in.HeadlandEndM < 0 || in.HeadlandEndM > 100:
		return p, errors.New("parcel: headland must be between 0 and 100 m")
	case (in.PassageAtM == nil) != (in.PassageWidthM == nil):
		return p, errors.New("parcel: the passage needs its position and width")
	case in.PassageAtM != nil && (*in.PassageAtM < 0 || *in.PassageAtM > 5000 || *in.PassageWidthM <= 0 || *in.PassageWidthM > 50):
		return p, errors.New("parcel: passage out of range")
	}
	switch {
	case p.Name == "" || len(p.Name) > 100:
		return p, errors.New("parcel: name required (up to 100 characters)")
	case in.PlantedYear != nil && (*in.PlantedYear < 1900 || *in.PlantedYear > time.Now().Year()+1):
		return p, errors.New("parcel: planting year out of range")
	case in.RowSpacingM < 0 || in.RowSpacingM > 20 || in.VineSpacingM < 0 || in.VineSpacingM > 20:
		return p, errors.New("parcel: spacing must be between 0 and 20 m")
	case len(in.Cadastral) > 100:
		return p, errors.New("parcel: too many cadastral parcels")
	case len(in.Rows) > 2000:
		return p, errors.New("parcel: too many rows")
	case len(in.Varieties) > 30:
		return p, errors.New("parcel: too many varieties")
	}
	for i, c := range in.Cadastral {
		cp := store.Cadastral{Municipality: clean(c.Municipality), Number: clean(c.Number), AreaM2: c.AreaM2, Lat: c.Lat, Lon: c.Lon}
		n := "parcel: cadastral parcel " + strconv.Itoa(i+1) + ": "
		switch {
		case len(cp.Municipality) > 100 || len(cp.Number) > 50:
			return p, errors.New(n + "municipality or number too long")
		case c.AreaM2 < 0 || c.AreaM2 > 1e8:
			return p, errors.New(n + "area out of range")
		case (c.Lat == nil) != (c.Lon == nil):
			return p, errors.New(n + "both latitude and longitude are needed")
		case c.Lat != nil && (*c.Lat < -90 || *c.Lat > 90 || *c.Lon < -180 || *c.Lon > 180):
			return p, errors.New(n + "coordinates out of range")
		}
		p.Cadastral = append(p.Cadastral, cp)
	}
	for _, v := range in.Varieties {
		if v = clean(v); v != "" {
			if len(v) > 60 {
				return p, errors.New("parcel: variety name too long")
			}
			p.Varieties = append(p.Varieties, v)
		}
	}
	for i, r := range in.Rows {
		row := store.Row{Variety: clean(r.Variety), LengthM: r.LengthM, Vines: r.Vines, Orientation: r.Orientation,
			ElevStartM: r.ElevStartM, ElevEndM: r.ElevEndM, Missing: r.Missing, Line: r.Line}
		for _, seg := range r.Line {
			if !validLatLon(seg[0]) || !validLatLon(seg[1]) {
				return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": line out of range")
			}
		}
		switch {
		case len(r.Line) > 20:
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": too many parts")
		case r.Missing < 0 || r.Missing > 10000:
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": empty places must be between 0 and 10000")
		case r.LengthM < 0 || r.LengthM > 5000:
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": length must be between 0 and 5000 m")
		case r.LengthM == 0 && (r.Vines == nil || *r.Vines == 0 || in.VineSpacingM == 0):
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": enter the length, or the vines and the vine spacing")
		case r.Vines != nil && (*r.Vines < 0 || *r.Vines > 10000):
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": vines must be between 0 and 10000")
		case !orientations[r.Orientation]:
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": unknown orientation")
		case len(row.Variety) > 60:
			return p, errors.New("parcel: variety name too long")
		case r.ElevStartM != nil && (*r.ElevStartM < -500 || *r.ElevStartM > 9000),
			r.ElevEndM != nil && (*r.ElevEndM < -500 || *r.ElevEndM > 9000):
			return p, errors.New("parcel: row " + strconv.Itoa(i+1) + ": elevation out of range")
		}
		p.Rows = append(p.Rows, row)
	}
	return p, nil
}

func copperApps(es []journal.Entry) []parcel.CopperApplication {
	var out []parcel.CopperApplication
	for _, e := range es {
		for _, p := range e.Products {
			if p.CopperShare > 0 {
				out = append(out, parcel.CopperApplication{Date: e.Start, ProductKgHa: p.DoseHa, CopperShare: p.CopperShare})
			}
		}
	}
	return out
}

func (s *Server) getParcel(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()
	p, err := s.parcel(ctx)
	if err != nil {
		s.fail(w, err)
		return
	}
	v, err := s.DB.Vineyard(ctx, p.VineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	es, err := s.DB.Journal(ctx, p.ID)
	if err != nil {
		s.fail(w, err)
		return
	}
	now := s.now()
	out := ParcelJSON{Name: v.Name, Parcels: len(v.Parcels), Varieties: []string{}, StationID: p.StationID, LastDataMinutes: -1,
		CopperLimitKgHa: parcel.CopperLimitKgHa / parcel.CopperWindow}
	seen := map[string]bool{}
	var area, cadastral float64
	for _, pd := range v.Parcels {
		area += parcelArea(pd)
		cadastral += cadastralArea(pd)
		out.Vines += parcelVines(pd)
		out.Rows += len(pd.Rows)
		for _, name := range pd.Varieties {
			if k := strings.ToLower(name); !seen[k] {
				seen[k] = true
				out.Varieties = append(out.Varieties, name)
			}
		}
	}
	out.Lat, out.Lon = p.Position()
	out.AreaHa = math.Round(area) / 10000
	out.CadastralAreaHa = math.Round(cadastral) / 10000
	if last, err := s.DB.LastMeasurement(ctx, p.StationID); err == nil && !last.IsZero() {
		out.LastDataMinutes = max(0, int(now.Sub(last).Minutes())) // never negative
	}
	apps := copperApps(es)
	for _, a := range apps {
		if a.Date.In(s.Loc).Year() == now.In(s.Loc).Year() {
			out.CopperUsedKgHa += a.CopperKgHa()
		}
	}
	out.CopperUsedKgHa = r2(out.CopperUsedKgHa)
	out.Copper7yKgHa = r2(parcel.CopperUsedKgHa(apps, now))
	writeJSON(w, http.StatusOK, out)
}

func (s *Server) writeVineyard(w http.ResponseWriter, r *http.Request, vineyardID int64) {
	v, err := s.DB.Vineyard(r.Context(), vineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	writeJSON(w, http.StatusOK, toVineyardJSON(v))
}

func (s *Server) getVineyard(w http.ResponseWriter, r *http.Request) {
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	s.writeVineyard(w, r, p.VineyardID)
}

func (s *Server) putVineyard(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Name string `json:"name"`
	}
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<16)).Decode(&in); err != nil {
		badRequest(w, err)
		return
	}
	if in.Name = clean(in.Name); in.Name == "" || len(in.Name) > 100 {
		badRequest(w, errors.New("vineyard: name required (up to 100 characters)"))
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	if err := s.DB.RenameVineyard(r.Context(), p.VineyardID, in.Name); err != nil {
		s.fail(w, err)
		return
	}
	s.writeVineyard(w, r, p.VineyardID)
}

func (s *Server) saveParcel(w http.ResponseWriter, r *http.Request) {
	var in ParcelDetailJSON
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<20)).Decode(&in); err != nil {
		badRequest(w, err)
		return
	}
	pd, err := fromDetailJSON(in)
	if err != nil {
		badRequest(w, err)
		return
	}
	s.fillElevations(r.Context(), &pd)
	if id := r.PathValue("id"); id != "" {
		if pd.ID, err = strconv.ParseInt(id, 10, 64); err != nil {
			badRequest(w, err)
			return
		}
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	if _, err := s.DB.SaveParcel(r.Context(), p.VineyardID, pd); errors.Is(err, store.ErrNotFound) {
		http.NotFound(w, r)
		return
	} else if err != nil {
		s.fail(w, err)
		return
	}
	s.writeVineyard(w, r, p.VineyardID)
}

func (s *Server) deleteParcel(w http.ResponseWriter, r *http.Request) {
	id, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil {
		badRequest(w, err)
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	switch err := s.DB.DeleteParcel(r.Context(), p.VineyardID, id); {
	case errors.Is(err, store.ErrNotFound):
		http.NotFound(w, r)
		return
	case errors.Is(err, store.ErrMainParcel):
		writeJSON(w, http.StatusConflict, map[string]string{"error": "poslednji vinograd ne može da se obriše"})
		return
	case err != nil:
		s.fail(w, err)
		return
	}
	s.writeVineyard(w, r, p.VineyardID)
}

// fillElevations sets the start and end elevation of rows drawn on the map
// that have none yet, from the terrain model. Without the service the rows
// are saved without elevation.
func (s *Server) fillElevations(ctx context.Context, p *store.ParcelDetail) {
	if s.Elevation == nil {
		return
	}
	var pts [][2]float64
	var idx []int
	for i, r := range p.Rows {
		if len(r.Line) == 0 || (r.ElevStartM != nil && r.ElevEndM != nil) {
			continue
		}
		first, last := r.Line[0][0], r.Line[len(r.Line)-1][1]
		pts = append(pts, [2]float64(first), [2]float64(last))
		idx = append(idx, i)
	}
	if len(pts) == 0 {
		return
	}
	ctx, cancel := context.WithTimeout(ctx, 20*time.Second)
	defer cancel()
	el, err := s.Elevation.Lookup(ctx, pts)
	if err != nil {
		if s.Log != nil {
			s.Log.Printf("elevation: %v", err)
		}
		return
	}
	for k, i := range idx {
		a, b := math.Round(el[2*k]*10)/10, math.Round(el[2*k+1]*10)/10
		p.Rows[i].ElevStartM, p.Rows[i].ElevEndM = &a, &b
	}
}
