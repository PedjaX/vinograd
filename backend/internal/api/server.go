// Package api is the HTTP API the app talks to, plus the web app's files.
//
//	GET    /api/weather        measured days, last 24 h, forecast, station health
//	GET    /api/today          risk assessment and what to do today (?lang=sr-Latn)
//	GET    /api/journal        work log, newest first
//	POST   /api/journal        add an entry
//	DELETE /api/journal/{id}   remove an entry
//	GET    /api/parcel         parcel, varieties, copper used this year
//	PUT    /api/parcel         change name and dimensions
package api

import (
	"context"
	"encoding/json"
	"errors"
	"log"
	"math"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/parcel"
	"vinograd/backend/internal/store"
)

// Store is the part of the database the API uses.
type Store interface {
	FirstStation(ctx context.Context) (string, error)
	EnsureParcel(ctx context.Context, stationID string) (store.Parcel, error)
	UpdateParcel(ctx context.Context, p store.Parcel) error
	Journal(ctx context.Context, parcelID int64) ([]journal.Entry, error)
	AddJournal(ctx context.Context, parcelID int64, e journal.Entry) (string, error)
	DeleteJournal(ctx context.Context, parcelID int64, id string) error
	HourlySeries(ctx context.Context, station string, from, to time.Time) ([]models.Hour, error)
	LastMeasurement(ctx context.Context, stationID string) (time.Time, error)
}

// Forecaster returns the forecast for a position.
type Forecaster interface {
	Get(ctx context.Context, lat, lon float64, loc *time.Location) ([]forecast.Day, error)
}

// Server serves the API and the web app.
type Server struct {
	DB       Store
	Loc      *time.Location // vineyard time zone
	Station  string         // "" = first station in the database
	Forecast Forecaster     // nil = no forecast
	Catalog  *i18n.Catalogs
	WebDir   string // built Flutter web app; "" = API only
	Now      func() time.Time
	Log      *log.Logger
}

// Handler returns the HTTP handler.
func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/weather", s.weather)
	mux.HandleFunc("GET /api/today", s.today)
	mux.HandleFunc("GET /api/journal", s.listJournal)
	mux.HandleFunc("POST /api/journal", s.addJournal)
	mux.HandleFunc("DELETE /api/journal/{id}", s.deleteJournal)
	mux.HandleFunc("GET /api/parcel", s.getParcel)
	mux.HandleFunc("PUT /api/parcel", s.putParcel)
	mux.HandleFunc("/api/", func(w http.ResponseWriter, r *http.Request) { http.NotFound(w, r) })
	if s.WebDir != "" {
		mux.Handle("/", spa(s.WebDir))
	}
	return cors(mux)
}

// cors lets the app run from another origin during development (flutter run).
func cors(h http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasPrefix(r.URL.Path, "/api/") {
			w.Header().Set("Access-Control-Allow-Origin", "*")
			w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE")
			w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
			if r.Method == http.MethodOptions {
				w.WriteHeader(http.StatusNoContent)
				return
			}
		}
		h.ServeHTTP(w, r)
	})
}

// spa serves the web app and falls back to index.html for unknown paths.
func spa(dir string) http.Handler {
	files := http.FileServer(http.Dir(dir))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		p := filepath.Join(dir, filepath.Clean("/"+r.URL.Path))
		if st, err := os.Stat(p); err != nil || st.IsDir() {
			if r.URL.Path != "/" {
				r.URL.Path = "/"
			}
		}
		if r.URL.Path == "/" || strings.HasSuffix(r.URL.Path, ".html") {
			w.Header().Set("Cache-Control", "no-cache")
		}
		files.ServeHTTP(w, r)
	})
}

func (s *Server) now() time.Time {
	if s.Now != nil {
		return s.Now()
	}
	return time.Now()
}

func (s *Server) logf(format string, v ...any) {
	if s.Log != nil {
		s.Log.Printf(format, v...)
	}
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

func (s *Server) fail(w http.ResponseWriter, err error) {
	s.logf("api: %v", err)
	writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
}

func badRequest(w http.ResponseWriter, err error) {
	writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
}

// errNoStation means the collector has not stored any station yet.
var errNoStation = errors.New("još nema podataka sa stanice; sačekajte da sakupljač preuzme prve podatke")

func (s *Server) parcel(ctx context.Context) (store.Parcel, error) {
	st := s.Station
	if st == "" {
		var err error
		if st, err = s.DB.FirstStation(ctx); err != nil {
			return store.Parcel{}, errNoStation
		}
	}
	return s.DB.EnsureParcel(ctx, st)
}

// context holds what most endpoints need.
type data struct {
	now     time.Time
	parcel  store.Parcel
	journal []journal.Entry
	hours   []models.Hour // from the season start to now
	last    time.Time
}

func (s *Server) load(ctx context.Context, from time.Time) (data, error) {
	d := data{now: s.now()}
	var err error
	if d.parcel, err = s.parcel(ctx); err != nil {
		return d, err
	}
	if d.journal, err = s.DB.Journal(ctx, d.parcel.ID); err != nil {
		return d, err
	}
	if from.IsZero() {
		from = SeasonStart(d.now, s.Loc)
	}
	if d.hours, err = s.DB.HourlySeries(ctx, d.parcel.StationID, from, d.now); err != nil {
		return d, err
	}
	d.last, _ = s.DB.LastMeasurement(ctx, d.parcel.StationID)
	return d, nil
}

func (s *Server) forecast(ctx context.Context, p store.Parcel) []forecast.Day {
	if s.Forecast == nil || p.Lat == nil || p.Lon == nil {
		return nil
	}
	fc, err := s.Forecast.Get(ctx, *p.Lat, *p.Lon, s.Loc)
	if err != nil {
		s.logf("forecast: %v", err)
		return nil
	}
	return fc
}

func (s *Server) weather(w http.ResponseWriter, r *http.Request) {
	d, err := s.load(r.Context(), time.Time{})
	if errors.Is(err, errNoStation) {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": err.Error()})
		return
	}
	if err != nil {
		s.fail(w, err)
		return
	}
	writeJSON(w, http.StatusOK, buildWeather(d.now, s.Loc, d.parcel.StationID, d.hours, d.last, d.parcel.Lat, s.forecast(r.Context(), d.parcel)))
}

// ---------------------------------------------------------------------------
// Journal

// EntryJSON is a journal entry as the app sees it (one product per entry).
type EntryJSON struct {
	ID       string   `json:"id,omitempty"`
	Kind     string   `json:"kind"`
	Date     string   `json:"date"` // YYYY-MM-DD or RFC 3339
	Product  string   `json:"product,omitempty"`
	DoseKgHa *float64 `json:"dose_kg_ha,omitempty"`
	NShare   *float64 `json:"n_share,omitempty"`
	Note     string   `json:"note,omitempty"`
	Phase    string   `json:"phase,omitempty"`
}

// The app's copper products are logged as kg of copper per hectare.
func copperShare(product string) float64 {
	if product == advice.ProductCopper || product == advice.ProductCopperSulphur {
		return 1
	}
	return 0
}

func (s *Server) toEntry(j EntryJSON) (journal.Entry, error) {
	t, err := time.ParseInLocation(time.DateOnly, j.Date, s.Loc)
	if err != nil {
		if t, err = time.Parse(time.RFC3339, j.Date); err != nil {
			return journal.Entry{}, errors.New("journal: date must be YYYY-MM-DD")
		}
	}
	e := journal.Entry{Kind: journal.Kind(j.Kind), Start: t, Note: j.Note, Phenophase: j.Phase}
	if j.Product != "" {
		p := journal.Product{Name: j.Product, CopperShare: copperShare(j.Product), Organic: true}
		if j.DoseKgHa != nil {
			p.DoseHa = *j.DoseKgHa
		}
		if j.NShare != nil {
			p.NShare = *j.NShare
		}
		e.Products = []journal.Product{p}
	}
	return e, nil
}

func (s *Server) fromEntry(e journal.Entry) EntryJSON {
	j := EntryJSON{ID: e.ID, Kind: string(e.Kind), Date: e.Start.In(s.Loc).Format(time.DateOnly), Note: e.Note, Phase: e.Phenophase}
	if len(e.Products) > 0 {
		p := e.Products[0]
		j.Product = p.Name
		if p.DoseHa != 0 {
			v := p.DoseHa
			j.DoseKgHa = &v
		}
		if p.NShare != 0 {
			v := p.NShare
			j.NShare = &v
		}
	}
	return j
}

func (s *Server) listJournal(w http.ResponseWriter, r *http.Request) {
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	es, err := s.DB.Journal(r.Context(), p.ID)
	if err != nil {
		s.fail(w, err)
		return
	}
	out := make([]EntryJSON, 0, len(es))
	for _, e := range es {
		out = append(out, s.fromEntry(e))
	}
	writeJSON(w, http.StatusOK, out)
}

func (s *Server) addJournal(w http.ResponseWriter, r *http.Request) {
	var j EntryJSON
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<16)).Decode(&j); err != nil {
		badRequest(w, err)
		return
	}
	e, err := s.toEntry(j)
	if err != nil {
		badRequest(w, err)
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	e.BlockID = store.ParcelBlockID(p.ID)
	if err := e.Validate(); err != nil {
		badRequest(w, err)
		return
	}
	id, err := s.DB.AddJournal(r.Context(), p.ID, e)
	if err != nil {
		s.fail(w, err)
		return
	}
	e.ID = id
	writeJSON(w, http.StatusCreated, s.fromEntry(e))
}

func (s *Server) deleteJournal(w http.ResponseWriter, r *http.Request) {
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	if err := s.DB.DeleteJournal(r.Context(), p.ID, r.PathValue("id")); err != nil {
		badRequest(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// ---------------------------------------------------------------------------
// Parcel

// ParcelJSON is the parcel screen.
type ParcelJSON struct {
	Name            string   `json:"name"`
	Rows            int      `json:"rows"`
	RowLengthM      float64  `json:"row_length_m"`
	RowSpacingM     float64  `json:"row_spacing_m"`
	Varieties       []string `json:"varieties"`
	StationID       string   `json:"station_id"`
	LastDataMinutes int      `json:"last_data_minutes"`
	CopperUsedKgHa  float64  `json:"copper_used_kg_ha"` // this calendar year
	CopperLimitKgHa float64  `json:"copper_limit_kg_ha"`
	Copper7yKgHa    float64  `json:"copper_7y_kg_ha"` // used in the 7-year window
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
	es, err := s.DB.Journal(ctx, p.ID)
	if err != nil {
		s.fail(w, err)
		return
	}
	now := s.now()
	out := ParcelJSON{Name: p.Name, Rows: p.Rows, RowLengthM: p.RowLengthM, RowSpacingM: p.RowSpacingM,
		Varieties: p.Varieties, StationID: p.StationID, LastDataMinutes: -1,
		CopperLimitKgHa: parcel.CopperLimitKgHa / parcel.CopperWindow}
	if last, err := s.DB.LastMeasurement(ctx, p.StationID); err == nil && !last.IsZero() {
		out.LastDataMinutes = int(now.Sub(last).Minutes())
	}
	apps := copperApps(es)
	for _, a := range apps {
		if a.Date.In(s.Loc).Year() == now.In(s.Loc).Year() {
			out.CopperUsedKgHa += a.CopperKgHa()
		}
	}
	out.CopperUsedKgHa = r2(out.CopperUsedKgHa)
	out.Copper7yKgHa = r2(parcel.CopperUsedKgHa(apps, now))
	if out.Varieties == nil {
		out.Varieties = []string{}
	}
	writeJSON(w, http.StatusOK, out)
}

func (s *Server) putParcel(w http.ResponseWriter, r *http.Request) {
	var in ParcelJSON
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<16)).Decode(&in); err != nil {
		badRequest(w, err)
		return
	}
	if strings.TrimSpace(in.Name) == "" || in.Rows < 0 || in.RowLengthM < 0 || in.RowSpacingM < 0 {
		badRequest(w, errors.New("parcel: name required, dimensions must not be negative"))
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	p.Name, p.Rows, p.RowLengthM, p.RowSpacingM = strings.TrimSpace(in.Name), in.Rows, in.RowLengthM, in.RowSpacingM
	if err := s.DB.UpdateParcel(r.Context(), p); err != nil {
		s.fail(w, err)
		return
	}
	s.getParcel(w, r)
}

// rainBetween sums measured rain between two times.
func rainBetween(hours []models.Hour) journal.RainFunc {
	return func(from, to time.Time) float64 {
		var sum float64
		for _, h := range hours {
			if !h.TS.Before(from.Truncate(time.Hour)) && h.TS.Before(to) && !math.IsNaN(h.RainMM) {
				sum += h.RainMM
			}
		}
		return sum
	}
}
