// Package api is the HTTP API the app talks to, plus the web app's files.
//
//	GET    /api/weather        measured days, last 24 h, forecast, station health
//	GET    /api/today          risk assessment and what to do today (?lang=sr-Latn), backup problems
//	GET    /api/journal        work log, newest first
//	POST   /api/journal        add an entry
//	PUT    /api/journal/{id}   change an entry
//	DELETE /api/journal/{id}   remove an entry
//	GET    /api/report/organic printable yearly report for the organic control (?year=2026&lang=sr-Latn)
//	GET    /api/accuracy       symptoms seen against the risk computed before them
//	GET    /api/products       preparations library (filled with defaults the first time)
//	POST   /api/products       add a preparation (returns the library)
//	PUT    /api/products/{id}  change a preparation (returns the library)
//	DELETE /api/products/{id}  remove a preparation (returns the library)
//	GET    /api/parcel         vineyard summary: area, varieties, station, copper used this year
//	GET    /api/vineyard       all parcels with location, varieties and rows
//	PUT    /api/vineyard       rename the vineyard ({"name": ...})
//	POST   /api/parcels        add a parcel (returns the vineyard)
//	PUT    /api/parcels/{id}   change a parcel and its rows (returns the vineyard)
//	DELETE /api/parcels/{id}   remove a parcel (not the station's)
//	GET    /api/push/key       public key for subscribing to notifications
//	POST   /api/push           turn notifications on for a device
//	DELETE /api/push           turn them off ({"endpoint": ...})
//	POST   /api/push/test      send a trial notification to a device
package api

import (
	"context"
	"encoding/json"
	"errors"
	"log"
	"math"
	"net/http"
	"strconv"
	"strings"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/store"
)

// Store is the part of the database the API uses.
type Store interface {
	FirstStation(ctx context.Context) (string, error)
	EnsureParcel(ctx context.Context, stationID string) (store.Parcel, error)
	Vineyard(ctx context.Context, vineyardID int64) (store.Vineyard, error)
	RenameVineyard(ctx context.Context, vineyardID int64, name string) error
	SaveParcel(ctx context.Context, vineyardID int64, p store.ParcelDetail) (int64, error)
	DeleteParcel(ctx context.Context, vineyardID, id int64) error
	Journal(ctx context.Context, parcelID int64) ([]journal.Entry, error)
	AddJournal(ctx context.Context, parcelID int64, e journal.Entry) (string, error)
	UpdateJournal(ctx context.Context, parcelID int64, id string, e journal.Entry) error
	DeleteJournal(ctx context.Context, parcelID int64, id string) error
	Products(ctx context.Context, vineyardID int64) ([]journal.LibraryProduct, error)
	SaveProduct(ctx context.Context, vineyardID int64, p journal.LibraryProduct) (int64, error)
	DeleteProduct(ctx context.Context, vineyardID, id int64) error
	HourlySeries(ctx context.Context, station string, from, to time.Time) ([]models.Hour, error)
	LastMeasurement(ctx context.Context, stationID string) (time.Time, error)
	PushSubscriptions(ctx context.Context, vineyardID int64) ([]store.PushSubscription, error)
	SavePushSubscription(ctx context.Context, vineyardID int64, p store.PushSubscription) error
	DeletePushSubscription(ctx context.Context, endpoint string) error
	PushAlerts(ctx context.Context, vineyardID int64) (map[string]store.PushAlert, error)
	SavePushAlert(ctx context.Context, vineyardID int64, a store.PushAlert) error
	SaveRisks(ctx context.Context, risks map[store.RiskKey]models.DayRisk) error
	Risks(ctx context.Context, vineyardID int64, since time.Time) (map[store.RiskKey]models.DayRisk, error)
	SaveForecast(ctx context.Context, station string, r forecast.Run) error
	LastForecast(ctx context.Context, station string) (time.Time, error)
	Forecasts(ctx context.Context, station, source string, since time.Time) ([]forecast.Run, error)
}

// Forecaster returns the forecast for a position.
type Forecaster interface {
	Get(ctx context.Context, lat, lon float64, loc *time.Location) (forecast.Forecast, error)
}

// Elevator returns the terrain elevation of [lat, lon] points.
type Elevator interface {
	Lookup(ctx context.Context, pts [][2]float64) ([]float64, error)
}

// Server serves the API and the web app.
type Server struct {
	DB        Store
	Loc       *time.Location // vineyard time zone
	Station   string         // "" = first station in the database
	Forecast  Forecaster     // nil = no forecast
	Elevation Elevator       // nil = rows drawn on the map get no elevation
	Catalog   *i18n.Catalogs
	WebDir    string // built Flutter web app; "" = API only
	// BackupStatus is the state file of the backup service; "" = no backup check.
	BackupStatus string
	Push         Pusher // nil = no notifications
	Now          func() time.Time
	Log          *log.Logger

	fit fitCache
}

// Handler returns the HTTP handler.
func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/weather", s.weather)
	mux.HandleFunc("GET /api/today", s.today)
	mux.HandleFunc("GET /api/journal", s.listJournal)
	mux.HandleFunc("POST /api/journal", s.addJournal)
	mux.HandleFunc("PUT /api/journal/{id}", s.updateJournal)
	mux.HandleFunc("DELETE /api/journal/{id}", s.deleteJournal)
	mux.HandleFunc("GET /api/report/organic", s.organicReport)
	mux.HandleFunc("GET /api/accuracy", s.accuracy)
	mux.HandleFunc("GET /api/products", s.listProducts)
	mux.HandleFunc("POST /api/products", s.saveProduct)
	mux.HandleFunc("PUT /api/products/{id}", s.saveProduct)
	mux.HandleFunc("DELETE /api/products/{id}", s.deleteProduct)
	mux.HandleFunc("GET /api/parcel", s.getParcel)
	mux.HandleFunc("GET /api/vineyard", s.getVineyard)
	mux.HandleFunc("PUT /api/vineyard", s.putVineyard)
	mux.HandleFunc("POST /api/parcels", s.saveParcel)
	mux.HandleFunc("PUT /api/parcels/{id}", s.saveParcel)
	mux.HandleFunc("DELETE /api/parcels/{id}", s.deleteParcel)
	mux.HandleFunc("GET /api/push/key", s.pushKey)
	mux.HandleFunc("POST /api/push", s.savePush)
	mux.HandleFunc("DELETE /api/push", s.deletePush)
	mux.HandleFunc("POST /api/push/test", s.testPush)
	mux.HandleFunc("/api/", func(w http.ResponseWriter, r *http.Request) { http.NotFound(w, r) })
	if s.WebDir != "" {
		mux.Handle("/", spa(s.WebDir))
	}
	return cors(gzipAPI(mux))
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
	lat, _ := d.parcel.Position()
	fc, fit := s.forecast(r.Context(), d.parcel)
	out := buildWeather(d.now, s.Loc, d.parcel.StationID, d.hours, d.last, lat, fc.Days)
	out.ForecastFit = fitJSON(fit)
	writeJSON(w, http.StatusOK, out)
}

// ---------------------------------------------------------------------------
// Journal

// EntryJSON is a journal entry as the app sees it. A spraying (kind zastita)
// lists everything that went into the tank in Products; a fertilizing
// (đubrenje) lists its library fertilizers there too, with the total amount.
// Fertilizings logged before that use the single Product and DoseKgHa.
type EntryJSON struct {
	ID       string      `json:"id,omitempty"`
	Kind     string      `json:"kind"`
	Date     string      `json:"date"` // YYYY-MM-DD or RFC 3339
	Product  string      `json:"product,omitempty"`
	DoseKgHa *float64    `json:"dose_kg_ha,omitempty"`
	NShare   *float64    `json:"n_share,omitempty"`
	Note     string      `json:"note,omitempty"`
	Phase    string      `json:"phase,omitempty"`
	AreaHa   *float64    `json:"area_ha,omitempty"` // sprayed area
	WaterL   *float64    `json:"water_l,omitempty"` // water used in total, L
	Products []SprayJSON `json:"products,omitempty"`
	// Places: varieties in vineyards where the work was done; empty = whole holding.
	Places []journal.Place `json:"places"`
	// Symptoms: diseases looked for in an observation (none, few, many).
	Symptoms []journal.Symptom `json:"symptoms,omitempty"`
}

// SprayJSON is one preparation in a spraying. The app sends the amount put in
// the tank(s); the server computes dose per hectare, concentration and copper.
type SprayJSON struct {
	ProductID        int64   `json:"product_id,omitempty"` // library id, 0 = not from the library
	Code             string  `json:"code,omitempty"`       // old entries: bakar, sumpor, bakar_sumpor, drugo
	Name             string  `json:"name"`
	Category         string  `json:"category,omitempty"`
	Unit             string  `json:"unit"`   // kg or L
	Amount           float64 `json:"amount"` // total, in Unit
	DoseHa           float64 `json:"dose_ha"`
	ConcentrationPct float64 `json:"concentration_pct"`
	CopperPct        float64 `json:"copper_pct"`
	CopperKgHa       float64 `json:"copper_kg_ha"`
	NPct             float64 `json:"n_pct"`
	journal.Nutrients
	PHIDays         int      `json:"phi_days"`
	Targets         []string `json:"targets"`
	ActiveSubstance string   `json:"active_substance,omitempty"`
}

// The app's copper products are logged as kg of copper per hectare.
func copperShare(product string) float64 {
	if product == advice.ProductCopper || product == advice.ProductCopperSulphur {
		return 1
	}
	return 0
}

func r3(x float64) float64 { return math.Round(x*1000) / 1000 }

// sprayProducts turns the tank mix (or the fertilizers) into journal products:
// dose per hectare from the amount and the area, concentration from the water.
// A fertilizing on a vineyard with no known area keeps the amount only.
func sprayProducts(kind journal.Kind, ps []SprayJSON, areaHa, waterL float64) ([]journal.Product, error) {
	var out []journal.Product
	for _, x := range ps {
		cat := journal.Category(x.Category)
		if cat == "" {
			cat = journal.CatOtherPrep
		}
		name := strings.TrimSpace(x.Name)
		switch {
		case name == "" || len(name) > 80:
			return nil, errors.New("journal: every preparation needs a name")
		case !journal.ValidCategory(cat):
			return nil, errors.New("journal: unknown preparation category")
		case x.Unit != "kg" && x.Unit != "L":
			return nil, errors.New("journal: unit must be kg or L")
		case x.Amount < 0 || x.DoseHa < 0 || x.CopperPct < 0 || x.CopperPct > 100 || x.NPct < 0 || x.NPct > 100 || x.PHIDays < 0 || !x.Nutrients.Valid():
			return nil, errors.New("journal: invalid amount or share")
		}
		for _, t := range x.Targets {
			if !journal.ValidTarget(t) {
				return nil, errors.New("journal: unknown target disease")
			}
		}
		p := journal.Product{ProductID: x.ProductID, Name: name, ActiveSub: x.ActiveSubstance, Unit: x.Unit, Category: cat,
			CopperShare: x.CopperPct / 100, NShare: x.NPct / 100, Organic: true, PHIDays: x.PHIDays, Targets: x.Targets, Amount: x.Amount,
			PShare: x.PPct / 100, KShare: x.KPct / 100, CaShare: x.CaPct / 100, MgShare: x.MgPct / 100, SShare: x.SPct / 100, OMShare: x.OMPct / 100}
		switch {
		case x.Amount > 0 && areaHa > 0:
			p.DoseHa = x.Amount / areaHa
		case x.Amount > 0 && kind != journal.Protection:
		case x.Amount > 0:
			return nil, errors.New("journal: sprayed area is required to compute the dose")
		default: // only a dose per hectare was given
			p.DoseHa = x.DoseHa
			p.Amount = x.DoseHa * areaHa
		}
		if waterL > 0 {
			p.ConcentrationPct = p.Amount / waterL * 100
		}
		if p.Targets == nil {
			p.Targets = []string{}
		}
		out = append(out, p)
	}
	return out, nil
}

func (s *Server) toEntry(j EntryJSON) (journal.Entry, error) {
	t, err := time.ParseInLocation(time.DateOnly, j.Date, s.Loc)
	if err != nil {
		if t, err = time.Parse(time.RFC3339, j.Date); err != nil {
			return journal.Entry{}, errors.New("journal: date must be YYYY-MM-DD")
		}
	}
	e := journal.Entry{Kind: journal.Kind(j.Kind), Start: t, Note: j.Note, Phenophase: j.Phase, Places: j.Places, Symptoms: j.Symptoms}
	if j.AreaHa != nil {
		e.AreaHa = *j.AreaHa
	}
	if j.WaterL != nil {
		e.WaterL = *j.WaterL
	}
	if len(j.Products) > 0 {
		if len(j.Products) > 20 {
			return e, errors.New("journal: at most 20 preparations per spraying")
		}
		e.Products, err = sprayProducts(e.Kind, j.Products, e.AreaHa, e.WaterL)
		return e, err
	}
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
	j := EntryJSON{ID: e.ID, Kind: string(e.Kind), Date: e.Start.In(s.Loc).Format(time.DateOnly), Note: e.Note, Phase: e.Phenophase, Places: e.Places, Symptoms: e.Symptoms}
	if j.Places == nil {
		j.Places = []journal.Place{}
	}
	if e.AreaHa > 0 {
		v := r3(e.AreaHa)
		j.AreaHa = &v
	}
	if e.WaterL > 0 {
		v := r3(e.WaterL)
		j.WaterL = &v
	}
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
	if e.Kind == journal.Protection || len(e.Products) > 0 && e.Products[0].Category != "" {
		for _, p := range e.Products {
			x := SprayJSON{ProductID: p.ProductID, Name: p.Name, Category: string(p.Category), Unit: p.Unit, Amount: r3(p.Amount),
				DoseHa: r3(p.DoseHa), ConcentrationPct: r3(p.ConcentrationPct), CopperPct: r3(p.CopperShare * 100),
				CopperKgHa: r3(p.DoseHa * p.CopperShare), NPct: r3(p.NShare * 100), PHIDays: p.PHIDays, Targets: p.Targets,
				ActiveSubstance: p.ActiveSub, Nutrients: journal.Nutrients{PPct: r3(p.PShare * 100), KPct: r3(p.KShare * 100),
					CaPct: r3(p.CaShare * 100), MgPct: r3(p.MgShare * 100), SPct: r3(p.SShare * 100), OMPct: r3(p.OMShare * 100)}}
			if p.Category == "" { // logged before the library: the name is the app's product code
				x.Code = p.Name
			}
			if x.Unit == "" {
				x.Unit = "kg"
			}
			if x.Targets == nil {
				x.Targets = []string{}
			}
			j.Products = append(j.Products, x)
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

// readEntry decodes and checks an entry sent by the app. The places must be
// varieties of vineyards of this holding.
func (s *Server) readEntry(w http.ResponseWriter, r *http.Request) (journal.Entry, store.Parcel, bool) {
	var j EntryJSON
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<16)).Decode(&j); err != nil {
		badRequest(w, err)
		return journal.Entry{}, store.Parcel{}, false
	}
	e, err := s.toEntry(j)
	if err != nil {
		badRequest(w, err)
		return e, store.Parcel{}, false
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return e, p, false
	}
	e.BlockID = store.ParcelBlockID(p.ID)
	if err := e.Validate(); err != nil {
		badRequest(w, err)
		return e, p, false
	}
	if len(e.Places) > 0 {
		v, err := s.DB.Vineyard(r.Context(), p.VineyardID)
		if err != nil {
			s.fail(w, err)
			return e, p, false
		}
		ours := map[int64]bool{}
		for _, x := range v.Parcels {
			ours[x.ID] = true
		}
		for i, pl := range e.Places {
			if !ours[pl.Vineyard] {
				badRequest(w, errors.New("journal: unknown vineyard in places"))
				return e, p, false
			}
			e.Places[i].Variety = strings.TrimSpace(pl.Variety)
		}
	}
	return e, p, true
}

func (s *Server) addJournal(w http.ResponseWriter, r *http.Request) {
	e, p, ok := s.readEntry(w, r)
	if !ok {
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

func (s *Server) updateJournal(w http.ResponseWriter, r *http.Request) {
	e, p, ok := s.readEntry(w, r)
	if !ok {
		return
	}
	id := r.PathValue("id")
	err := s.DB.UpdateJournal(r.Context(), p.ID, id, e)
	if errors.Is(err, store.ErrNotFound) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": err.Error()})
		return
	}
	if err != nil {
		s.fail(w, err)
		return
	}
	e.ID = id
	writeJSON(w, http.StatusOK, s.fromEntry(e))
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

// ---------------------------------------------------------------------------
// Preparations library

func (s *Server) writeProducts(w http.ResponseWriter, r *http.Request, vineyardID int64) {
	ps, err := s.DB.Products(r.Context(), vineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	writeJSON(w, http.StatusOK, ps)
}

func (s *Server) listProducts(w http.ResponseWriter, r *http.Request) {
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	s.writeProducts(w, r, p.VineyardID)
}

func (s *Server) saveProduct(w http.ResponseWriter, r *http.Request) {
	var lp journal.LibraryProduct
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<16)).Decode(&lp); err != nil {
		badRequest(w, err)
		return
	}
	lp.ID = 0
	if id := r.PathValue("id"); id != "" {
		n, err := strconv.ParseInt(id, 10, 64)
		if err != nil {
			badRequest(w, err)
			return
		}
		lp.ID = n
	}
	if err := lp.Validate(); err != nil {
		badRequest(w, err)
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	if _, err := s.DB.SaveProduct(r.Context(), p.VineyardID, lp); errors.Is(err, store.ErrNotFound) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": err.Error()})
		return
	} else if err != nil {
		s.fail(w, err)
		return
	}
	s.writeProducts(w, r, p.VineyardID)
}

func (s *Server) deleteProduct(w http.ResponseWriter, r *http.Request) {
	n, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil {
		badRequest(w, err)
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	if err := s.DB.DeleteProduct(r.Context(), p.VineyardID, n); errors.Is(err, store.ErrNotFound) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": err.Error()})
		return
	} else if err != nil {
		s.fail(w, err)
		return
	}
	s.writeProducts(w, r, p.VineyardID)
}
