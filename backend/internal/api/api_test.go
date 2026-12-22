package api

import (
	"context"
	"encoding/json"
	"math"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"testing"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/store"
)

type fakeStore struct {
	hours    []models.Hour
	entries  []journal.Entry
	parcel   store.Parcel
	vineyard store.Vineyard
	nextID   int
	risks    map[store.RiskKey]models.DayRisk
	products []journal.LibraryProduct
	subs     []store.PushSubscription
	sent     map[string]store.PushAlert
	runs     []forecast.Run
}

func (f *fakeStore) PushSubscriptions(context.Context, int64) ([]store.PushSubscription, error) {
	return append([]store.PushSubscription(nil), f.subs...), nil
}
func (f *fakeStore) SavePushSubscription(_ context.Context, _ int64, p store.PushSubscription) error {
	f.DeletePushSubscription(context.Background(), p.Endpoint)
	f.subs = append(f.subs, p)
	return nil
}
func (f *fakeStore) DeletePushSubscription(_ context.Context, endpoint string) error {
	for i, p := range f.subs {
		if p.Endpoint == endpoint {
			f.subs = append(f.subs[:i:i], f.subs[i+1:]...)
			return nil
		}
	}
	return nil
}
func (f *fakeStore) PushAlerts(context.Context, int64) (map[string]store.PushAlert, error) {
	out := map[string]store.PushAlert{}
	for k, v := range f.sent {
		out[k] = v
	}
	return out, nil
}
func (f *fakeStore) SavePushAlert(_ context.Context, _ int64, a store.PushAlert) error {
	if f.sent == nil {
		f.sent = map[string]store.PushAlert{}
	}
	f.sent[a.Key] = a
	return nil
}

func (f *fakeStore) SaveRisks(_ context.Context, r map[store.RiskKey]models.DayRisk) error {
	f.risks = r
	return nil
}
func (f *fakeStore) Risks(context.Context, int64, time.Time) (map[store.RiskKey]models.DayRisk, error) {
	return f.risks, nil
}

func (f *fakeStore) Products(context.Context, int64) ([]journal.LibraryProduct, error) {
	if f.products == nil {
		for i, p := range journal.DefaultLibrary {
			p.ID = int64(i + 1)
			f.products = append(f.products, p)
		}
	}
	return f.products, nil
}
func (f *fakeStore) SaveProduct(_ context.Context, _ int64, p journal.LibraryProduct) (int64, error) {
	if p.ID == 0 {
		p.ID = int64(1000 + len(f.products))
		f.products = append(f.products, p)
		return p.ID, nil
	}
	for i := range f.products {
		if f.products[i].ID == p.ID {
			f.products[i] = p
			return p.ID, nil
		}
	}
	return 0, store.ErrNotFound
}
func (f *fakeStore) DeleteProduct(_ context.Context, _, id int64) error {
	for i, p := range f.products {
		if p.ID == id {
			f.products = append(f.products[:i], f.products[i+1:]...)
			return nil
		}
	}
	return store.ErrNotFound
}

func (f *fakeStore) Vineyard(context.Context, int64) (store.Vineyard, error) { return f.vineyard, nil }
func (f *fakeStore) RenameVineyard(_ context.Context, _ int64, name string) error {
	f.vineyard.Name = name
	return nil
}
func (f *fakeStore) SaveParcel(_ context.Context, _ int64, p store.ParcelDetail) (int64, error) {
	if p.ID == 0 {
		f.nextID++
		p.ID = int64(100 + f.nextID)
		f.vineyard.Parcels = append(f.vineyard.Parcels, p)
		return p.ID, nil
	}
	for i := range f.vineyard.Parcels {
		if f.vineyard.Parcels[i].ID == p.ID {
			p.Main = f.vineyard.Parcels[i].Main
			f.vineyard.Parcels[i] = p
			return p.ID, nil
		}
	}
	return 0, store.ErrNotFound
}
func (f *fakeStore) DeleteParcel(_ context.Context, _, id int64) error {
	for i, p := range f.vineyard.Parcels {
		if p.ID == id {
			if p.Main {
				return store.ErrMainParcel
			}
			f.vineyard.Parcels = append(f.vineyard.Parcels[:i], f.vineyard.Parcels[i+1:]...)
			return nil
		}
	}
	return store.ErrNotFound
}

func (f *fakeStore) FirstStation(context.Context) (string, error) { return "ST", nil }
func (f *fakeStore) EnsureParcel(context.Context, string) (store.Parcel, error) {
	return f.parcel, nil
}
func (f *fakeStore) Journal(context.Context, int64) ([]journal.Entry, error) {
	return f.entries, nil
}
func (f *fakeStore) AddJournal(_ context.Context, _ int64, e journal.Entry) (string, error) {
	f.nextID++
	e.ID = strconv.Itoa(f.nextID)
	f.entries = append(f.entries, e)
	return e.ID, nil
}
func (f *fakeStore) UpdateJournal(_ context.Context, _ int64, id string, e journal.Entry) error {
	for i, x := range f.entries {
		if x.ID == id {
			e.ID = id
			f.entries[i] = e
			return nil
		}
	}
	return store.ErrNotFound
}
func (f *fakeStore) DeleteJournal(_ context.Context, _ int64, id string) error {
	for i, e := range f.entries {
		if e.ID == id {
			f.entries = append(f.entries[:i], f.entries[i+1:]...)
		}
	}
	return nil
}
func (f *fakeStore) HourlySeries(_ context.Context, _ string, from, to time.Time) ([]models.Hour, error) {
	var out []models.Hour
	for _, h := range f.hours {
		if !h.TS.Before(from) && h.TS.Before(to) {
			out = append(out, h)
		}
	}
	return out, nil
}
func (f *fakeStore) LastMeasurement(context.Context, string) (time.Time, error) {
	for i := len(f.hours) - 1; i >= 0; i-- {
		if f.hours[i].Measured() {
			return f.hours[i].TS, nil
		}
	}
	return time.Time{}, nil
}

func (f *fakeStore) SaveForecast(_ context.Context, _ string, r forecast.Run) error {
	f.runs = append(f.runs, r)
	return nil
}
func (f *fakeStore) LastForecast(context.Context, string) (time.Time, error) {
	if len(f.runs) == 0 {
		return time.Time{}, nil
	}
	return f.runs[len(f.runs)-1].IssuedAt, nil
}
func (f *fakeStore) Forecasts(_ context.Context, _, source string, since time.Time) ([]forecast.Run, error) {
	var out []forecast.Run
	for _, r := range f.runs {
		if r.Source == source && !r.IssuedAt.Before(since) {
			out = append(out, r)
		}
	}
	return out, nil
}

type fakeForecast []forecast.Day

func (f fakeForecast) Get(context.Context, float64, float64, *time.Location) (forecast.Forecast, error) {
	return forecast.Forecast{Days: f, Now: &forecast.Now{Sky: forecast.Cloudy}}, nil
}

var loc, _ = time.LoadLocation("Europe/Belgrade")

// now: a June day; station data for the last 10 days with a 4-hour gap.
func setup(t *testing.T) (*Server, *fakeStore) {
	t.Helper()
	now := time.Date(2026, 6, 10, 12, 30, 0, 0, loc)
	lat, lon := 45.1, 19.8
	fs := &fakeStore{parcel: store.Parcel{ID: 1, VineyardID: 1, Name: "Moj vinograd", StationID: "ST", Lat: &lat, Lon: &lon},
		vineyard: store.Vineyard{ID: 1, Name: "Moj vinograd", Parcels: []store.ParcelDetail{{ID: 1, Name: "Parcela 1", Main: true, Varieties: []string{"Panonija"}}}}}
	start := now.Add(-10 * 24 * time.Hour).Truncate(time.Hour)
	for h := start; h.Before(now); h = h.Add(time.Hour) {
		hr := models.NaNHour(h.UTC())
		if !(h.After(now.Add(-50*time.Hour)) && h.Before(now.Add(-46*time.Hour))) {
			hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin = 18+6*math.Sin(float64(h.Hour())/24*2*math.Pi), 70, 0, 0
			hr.WindMS, hr.SolarW, hr.BatteryV = 1.5, 300, 6400
		}
		fs.hours = append(fs.hours, hr)
	}
	fc := fakeForecast{
		{Date: time.Date(2026, 6, 10, 0, 0, 0, 0, loc), TMinC: 14, TMaxC: 27},
		{Date: time.Date(2026, 6, 11, 0, 0, 0, 0, loc), TMinC: 15, TMaxC: 24, RainMM: 8},
	}
	s := &Server{DB: fs, Loc: loc, Forecast: fc, Catalog: i18n.MustLoad(), Now: func() time.Time { return now }}
	return s, fs
}

func do(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func TestWeather(t *testing.T) {
	s, _ := setup(t)
	rec := do(t, s.Handler(), "GET", "/api/weather", "")
	if rec.Code != 200 {
		t.Fatalf("status %d: %s", rec.Code, rec.Body)
	}
	var w WeatherJSON
	if err := json.Unmarshal(rec.Body.Bytes(), &w); err != nil {
		t.Fatal(err)
	}
	if w.SeasonStart != "2026-04-01" || len(w.Days) != 11 || len(w.Hours) != 24 || len(w.Forecast) != 2 {
		t.Fatalf("season %s days %d hours %d forecast %d", w.SeasonStart, len(w.Days), len(w.Hours), len(w.Forecast))
	}
	d := w.Days[5]
	if d.TMax <= d.TMin || d.SunHours == nil || *d.SunHours != 24 || d.ET0MM == nil || *d.ET0MM <= 0 {
		t.Fatalf("day = %+v", d)
	}
	st := w.Station
	if st.BatteryV == nil || *st.BatteryV != 6.4 || st.Gaps30d != 1 || st.LongestGapHours != 4 || st.LastDataMinutes != 30 {
		t.Fatalf("station = %+v", st)
	}
}

func TestTodayAndJournal(t *testing.T) {
	s, _ := setup(t)
	h := s.Handler()

	rec := do(t, h, "POST", "/api/journal", `{"kind":"zastita","date":"2026-06-05","product":"bakar","dose_kg_ha":0.5}`)
	if rec.Code != 201 {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	if rec := do(t, h, "POST", "/api/journal", `{"kind":"zastita","date":"2026-06-05"}`); rec.Code != 400 {
		t.Fatalf("protection without product must be refused, got %d", rec.Code)
	}
	do(t, h, "POST", "/api/journal", `{"kind":"zapazanje","date":"2026-06-01","phase":"cvetanje"}`)

	rec = do(t, h, "GET", "/api/today?lang=sr-Latn", "")
	if rec.Code != 200 {
		t.Fatalf("today: %d %s", rec.Code, rec.Body)
	}
	var td TodayJSON
	json.Unmarshal(rec.Body.Bytes(), &td)
	if td.Phase != "cvetanje" || len(td.Risks) != 3 || td.ProtectedUntil == nil || *td.ProtectedUntil != "2026-06-15" {
		t.Fatalf("today = %+v", td)
	}
	if td.RainDate == nil || *td.RainDate != "2026-06-11" || td.RainMM != 8 || td.TemperatureC == nil {
		t.Fatalf("rain/temperature = %+v", td)
	}
	if td.Sky != "cloudy" || td.Night {
		t.Fatalf("sky = %q night %v, want cloudy by day", td.Sky, td.Night)
	}
	if td.ActionTitle.Text == "" || td.ActionTitle.Text == td.ActionTitle.Key || len(td.Why) == 0 {
		t.Fatalf("untranslated action: %+v", td)
	}

	rec = do(t, h, "GET", "/api/journal", "")
	var es []EntryJSON
	json.Unmarshal(rec.Body.Bytes(), &es)
	if len(es) != 2 || es[0].Product != "bakar" || *es[0].DoseKgHa != 0.5 || es[1].Phase != "cvetanje" {
		t.Fatalf("journal = %+v", es)
	}

	rec = do(t, h, "GET", "/api/parcel", "")
	var p ParcelJSON
	json.Unmarshal(rec.Body.Bytes(), &p)
	if p.CopperUsedKgHa != 0.5 || p.CopperLimitKgHa != 4 || p.LastDataMinutes != 30 {
		t.Fatalf("parcel = %+v", p)
	}

	if rec := do(t, h, "DELETE", "/api/journal/"+es[0].ID, ""); rec.Code != 204 {
		t.Fatalf("delete: %d", rec.Code)
	}
}

// A tank mix: copper hydroxide (50 % Cu), sulphur and algae in 200 L of water on 0.5 ha.
func TestSprayingTankMix(t *testing.T) {
	s, fs := setup(t)
	h := s.Handler()
	body := `{"kind":"zastita","date":"2026-06-08","area_ha":0.5,"water_l":200,"products":[
		{"product_id":1,"name":"Bakar-hidroksid","category":"bolesti","unit":"kg","amount":0.75,"copper_pct":50,"targets":["downy_mildew"]},
		{"product_id":4,"name":"Sumpor","category":"bolesti","unit":"kg","amount":1,"targets":["powdery_mildew"]},
		{"name":"Alge","category":"prihrana","unit":"L","amount":1,"n_pct":1}]}`
	rec := do(t, h, "POST", "/api/journal", body)
	if rec.Code != 201 {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	var e EntryJSON
	json.Unmarshal(rec.Body.Bytes(), &e)
	if len(e.Products) != 3 || *e.WaterL != 200 || *e.AreaHa != 0.5 {
		t.Fatalf("entry = %+v", e)
	}
	cu, su, al := e.Products[0], e.Products[1], e.Products[2]
	if cu.DoseHa != 1.5 || cu.CopperKgHa != 0.75 || cu.ConcentrationPct != 0.375 {
		t.Fatalf("copper = %+v", cu)
	}
	if su.DoseHa != 2 || su.ConcentrationPct != 0.5 || su.CopperKgHa != 0 {
		t.Fatalf("sulphur = %+v (1 kg in 200 L must be 0.5 %%)", su)
	}
	if al.Unit != "L" || al.DoseHa != 2 || len(al.Targets) != 0 {
		t.Fatalf("algae = %+v", al)
	}
	if got := journal.YearTotals(fs.entries, fs.entries[0].BlockID, 2026); math.Abs(got.CopperKgHa-0.75) > 1e-9 || math.Abs(got.NitrogenKgHa-0.02) > 1e-9 {
		t.Fatalf("totals = %+v", got)
	}

	rec = do(t, h, "GET", "/api/parcel", "")
	var p ParcelJSON
	json.Unmarshal(rec.Body.Bytes(), &p)
	if p.CopperUsedKgHa != 0.75 {
		t.Fatalf("copper used = %v", p.CopperUsedKgHa)
	}

	// Only algae: not protection against any disease.
	rec = do(t, h, "GET", "/api/today?lang=sr-Latn", "")
	var td TodayJSON
	json.Unmarshal(rec.Body.Bytes(), &td)
	if td.ProtectedUntil == nil {
		t.Fatalf("copper + sulphur should protect: %+v", td)
	}

	for _, bad := range []string{
		`{"kind":"zastita","date":"2026-06-08","water_l":200,"products":[{"name":"Sumpor","unit":"kg","amount":1}]}`,
		`{"kind":"zastita","date":"2026-06-08","area_ha":1,"products":[{"name":"","unit":"kg","amount":1}]}`,
		`{"kind":"zastita","date":"2026-06-08","area_ha":1,"products":[{"name":"X","unit":"t","amount":1}]}`,
		`{"kind":"zastita","date":"2026-06-08","area_ha":1,"products":[{"name":"X","unit":"kg","amount":1,"targets":["rak"]}]}`,
	} {
		if rec := do(t, h, "POST", "/api/journal", bad); rec.Code != 400 {
			t.Fatalf("%s: want 400, got %d", bad, rec.Code)
		}
	}
}

func TestFertilizingWithLibrary(t *testing.T) {
	s, fs := setup(t)
	h := s.Handler()
	// 500 kg of compost on a 0.25 ha vineyard: 2 t/ha.
	body := `{"kind":"djubrenje","date":"2026-03-10","area_ha":0.25,"products":[
		{"product_id":7,"name":"Kompostirani stajnjak","category":"djubrivo","unit":"kg","amount":500,
		 "n_pct":0.7,"p_pct":0.4,"k_pct":0.9,"ca_pct":1,"mg_pct":0.2,"s_pct":0.1,"om_pct":25}],
		"places":[{"vineyard":1,"variety":"Panonija"}]}`
	rec := do(t, h, "POST", "/api/journal", body)
	if rec.Code != 201 {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	var e EntryJSON
	json.Unmarshal(rec.Body.Bytes(), &e)
	if len(e.Products) != 1 {
		t.Fatalf("entry = %+v", e)
	}
	f := e.Products[0]
	if f.Amount != 500 || f.DoseHa != 2000 || f.Category != "djubrivo" || f.PPct != 0.4 || f.KPct != 0.9 || f.OMPct != 25 || f.Code != "" {
		t.Fatalf("fertilizer = %+v", f)
	}
	got := journal.YearTotals(fs.entries, fs.entries[0].BlockID, 2026)
	if math.Abs(got.NitrogenKgHa-14) > 1e-9 || math.Abs(got.P2O5KgHa-8) > 1e-9 || math.Abs(got.K2OKgHa-18) > 1e-9 {
		t.Fatalf("totals = %+v", got)
	}

	// No known area: the amount is kept, the dose stays empty.
	rec = do(t, h, "POST", "/api/journal", `{"kind":"djubrenje","date":"2026-03-11","products":[
		{"name":"Pepeo","category":"djubrivo","unit":"kg","amount":30,"k_pct":6}]}`)
	if rec.Code != 201 {
		t.Fatalf("no area: %d %s", rec.Code, rec.Body)
	}
	e = EntryJSON{}
	json.Unmarshal(rec.Body.Bytes(), &e)
	if e.Products[0].Amount != 30 || e.Products[0].DoseHa != 0 {
		t.Fatalf("no area = %+v", e.Products[0])
	}

	// Old fertilizings keep the single product code.
	rec = do(t, h, "POST", "/api/journal", `{"kind":"djubrenje","date":"2026-03-12","product":"stajnjak","dose_kg_ha":20000,"n_share":0.005}`)
	e = EntryJSON{}
	json.Unmarshal(rec.Body.Bytes(), &e)
	if rec.Code != 201 || e.Product != "stajnjak" || len(e.Products) != 0 {
		t.Fatalf("old style: %d %+v", rec.Code, e)
	}

	if rec := do(t, h, "POST", "/api/journal", `{"kind":"djubrenje","date":"2026-03-10","area_ha":1,"products":[
		{"name":"X","category":"djubrivo","unit":"kg","amount":1,"k_pct":120}]}`); rec.Code != 400 {
		t.Fatalf("K2O over 100 %%: want 400, got %d", rec.Code)
	}
}

func TestProducts(t *testing.T) {
	s, _ := setup(t)
	h := s.Handler()
	rec := do(t, h, "GET", "/api/products", "")
	var ps []journal.LibraryProduct
	json.Unmarshal(rec.Body.Bytes(), &ps)
	if rec.Code != 200 || len(ps) != len(journal.DefaultLibrary) {
		t.Fatalf("products: %d %d", rec.Code, len(ps))
	}
	rec = do(t, h, "POST", "/api/products", `{"name":"Čaj od kamilice","category":"domaci","unit":"L","recipe":"100 g na 10 L"}`)
	json.Unmarshal(rec.Body.Bytes(), &ps)
	if rec.Code != 200 || ps[len(ps)-1].Name != "Čaj od kamilice" || ps[len(ps)-1].Targets == nil {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	id := strconv.FormatInt(ps[len(ps)-1].ID, 10)
	if rec := do(t, h, "PUT", "/api/products/"+id, `{"name":"Kamilica","category":"domaci","unit":"L","targets":["grey_mould"]}`); rec.Code != 200 {
		t.Fatalf("put: %d %s", rec.Code, rec.Body)
	}
	if rec := do(t, h, "POST", "/api/products", `{"name":"X","category":"pesticid","unit":"kg"}`); rec.Code != 400 {
		t.Fatalf("bad category: %d", rec.Code)
	}
	if rec := do(t, h, "DELETE", "/api/products/"+id, ""); rec.Code != 200 {
		t.Fatalf("delete: %d", rec.Code)
	}
	if rec := do(t, h, "DELETE", "/api/products/"+id, ""); rec.Code != 404 {
		t.Fatalf("delete twice: %d", rec.Code)
	}
}

func TestVineyard(t *testing.T) {
	s, _ := setup(t)
	h := s.Handler()
	// 30 rows given by vines (80 × 1.25 m = 100 m) and 4 rows by length; spacing 2.5 m.
	rows := []string{}
	for i := 0; i < 30; i++ {
		rows = append(rows, `{"variety":"Panonija","vines":80,"orientation":"ns","elev_start_m":120,"elev_end_m":131}`)
	}
	for i := 0; i < 4; i++ {
		rows = append(rows, `{"variety":"Sremska  zelenika","length_m":100,"orientation":"ns"}`)
	}
	body := `{"name":" Gornji ","row_spacing_m":2.5,"vine_spacing_m":1.25,"varieties":["Panonija"],
		"cadastral":[{"municipality":"Irig","number":"512/3","area_m2":6000,"lat":45.1,"lon":19.86},{"municipality":"Irig","number":"513","area_m2":3200}],
		"rows":[` + strings.Join(rows, ",") + `]}`
	rec := do(t, h, "PUT", "/api/parcels/1", body)
	var v VineyardJSON
	json.Unmarshal(rec.Body.Bytes(), &v)
	if rec.Code != 200 || len(v.Parcels) != 1 {
		t.Fatalf("put: %d %s", rec.Code, rec.Body)
	}
	p := v.Parcels[0]
	if p.Name != "Gornji" || p.AreaHa != 0.85 || p.CadastralAreaHa != 0.92 || p.WidthM != 85 || p.AvgRowLengthM != 100 ||
		p.Vines != 34*80 || p.Rows[30].Variety != "Sremska zelenika" || len(p.Cadastral) != 2 || !p.Main {
		t.Fatalf("parcel = %+v", p)
	}

	rec = do(t, h, "POST", "/api/parcels", `{"name":"Donji","row_spacing_m":3,"rows":[{"length_m":50},{"length_m":70}]}`)
	json.Unmarshal(rec.Body.Bytes(), &v)
	if rec.Code != 200 || len(v.Parcels) != 2 || v.Parcels[1].AreaHa != 0.036 {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	var sum ParcelJSON
	json.Unmarshal(do(t, h, "GET", "/api/parcel", "").Body.Bytes(), &sum)
	if sum.AreaHa != 0.886 || sum.CadastralAreaHa != 0.92 || sum.Rows != 36 || sum.Parcels != 2 {
		t.Fatalf("summary = %+v", sum)
	}
	if rec := do(t, h, "DELETE", "/api/parcels/1", ""); rec.Code != 409 {
		t.Fatalf("deleting the station's vineyard: %d", rec.Code)
	}
	if rec := do(t, h, "DELETE", "/api/parcels/"+strconv.FormatInt(v.Parcels[1].ID, 10), ""); rec.Code != 200 {
		t.Fatalf("delete: %d", rec.Code)
	}
	if rec := do(t, h, "PUT", "/api/vineyard", `{"name":"Posed"}`); rec.Code != 200 || !strings.Contains(rec.Body.String(), `"Posed"`) {
		t.Fatalf("rename: %d %s", rec.Code, rec.Body)
	}
	for _, bad := range []string{
		`{"name":""}`,
		`{"name":"A","row_spacing_m":250}`,
		`{"name":"A","rows":[{"vines":10}]}`, // vines without vine spacing
		`{"name":"A","rows":[{"length_m":10,"orientation":"up"}]}`,
		`{"name":"A","cadastral":[{"lat":45}]}`,
		`{"name":"A","cadastral":[{"lat":95,"lon":19}]}`,
	} {
		if rec := do(t, h, "POST", "/api/parcels", bad); rec.Code != 400 {
			t.Errorf("POST %s = %d, want 400", bad, rec.Code)
		}
	}
}

type fakeElevation struct{ calls int }

func (f *fakeElevation) Lookup(_ context.Context, pts [][2]float64) ([]float64, error) {
	f.calls++
	out := make([]float64, len(pts))
	for i, p := range pts {
		out[i] = 100 + (p[0]-45)*10000 // 1 m per 0.0001° of latitude
	}
	return out, nil
}

func TestVineyardShape(t *testing.T) {
	s, _ := setup(t)
	el := &fakeElevation{}
	s.Elevation = el
	h := s.Handler()
	body := `{"name":"Obilazak","row_spacing_m":2.8,"vine_spacing_m":1,"boundary_mode":"walk","row_bearing_deg":3.2,
		"boundary":[[45.1,19.9],[45.1008,19.9],[45.1008,19.901],[45.1,19.901]],
		"passage_at_m":40,"passage_width_m":4,
		"rows":[
		  {"length_m":80,"missing":2,"line":[[[45.1,19.9],[45.10036,19.9]],[[45.1004,19.9],[45.1008,19.9]]]},
		  {"length_m":80,"elev_start_m":150,"elev_end_m":151,"line":[[[45.1,19.90004],[45.1008,19.90004]]]},
		  {"length_m":50}]}`
	rec := do(t, h, "POST", "/api/parcels", body)
	var v VineyardJSON
	json.Unmarshal(rec.Body.Bytes(), &v)
	if rec.Code != 200 || len(v.Parcels) != 2 {
		t.Fatalf("post: %d %s", rec.Code, rec.Body)
	}
	p := v.Parcels[1]
	r := p.Rows
	if p.Vines != 78+80+50 || r[0].Missing != 2 || len(r[0].Line) != 2 || p.BoundaryMode != "walk" || len(p.Boundary) != 4 ||
		*p.PassageWidthM != 4 || *p.RowBearingDeg != 3.2 {
		t.Fatalf("parcel = %+v", p)
	}
	// Elevation from the terrain model for drawn rows; entered values and rows without a line stay as they are.
	if el.calls != 1 || r[0].ElevStartM == nil || *r[0].ElevStartM != 1100 || *r[0].ElevEndM != 1108 ||
		*r[1].ElevStartM != 150 || r[2].ElevStartM != nil {
		t.Fatalf("elevations: calls %d, rows %+v", el.calls, r)
	}
	for _, bad := range []string{
		`{"name":"A","boundary":[[45,19],[45.1,19]]}`,
		`{"name":"A","boundary":[[45,19],[45.1,19],[95,19]]}`,
		`{"name":"A","boundary_mode":"fly"}`,
		`{"name":"A","passage_at_m":10}`,
		`{"name":"A","headland_start_m":-1}`,
		`{"name":"A","rows":[{"length_m":10,"missing":-1}]}`,
		`{"name":"A","rows":[{"length_m":10,"line":[[[45,19],[45,200]]]}]}`,
	} {
		if rec := do(t, h, "POST", "/api/parcels", bad); rec.Code != 400 {
			t.Errorf("POST %s = %d, want 400", bad, rec.Code)
		}
	}
}

func TestWebApp(t *testing.T) {
	dir := t.TempDir()
	os.WriteFile(filepath.Join(dir, "index.html"), []byte("<html>app</html>"), 0o644)
	os.WriteFile(filepath.Join(dir, "main.dart.js"), []byte("js"), 0o644)
	s, _ := setup(t)
	s.WebDir = dir
	h := s.Handler()
	if rec := do(t, h, "GET", "/main.dart.js", ""); rec.Body.String() != "js" {
		t.Fatalf("static file: %q", rec.Body)
	}
	if rec := do(t, h, "GET", "/vreme", ""); !strings.Contains(rec.Body.String(), "app") {
		t.Fatalf("unknown path must serve the app: %q", rec.Body)
	}
	if rec := do(t, h, "GET", "/api/nema", ""); rec.Code != 404 {
		t.Fatalf("unknown API path: %d", rec.Code)
	}
}

func TestHargreaves(t *testing.T) {
	// Mid-July in Srem: a hot day gives roughly 5–7 mm.
	et := Hargreaves(18, 32, 25, 45.1, 196)
	if et < 5 || et > 7.5 || math.IsNaN(et) {
		t.Fatalf("ET0 = %.2f", et)
	}
}

// Work and phases per variety: two varieties, the spraying and the phase only on one.
func TestPlacesPerVariety(t *testing.T) {
	s, fs := setup(t)
	fs.vineyard.Parcels[0].Varieties = []string{"Sremska zelenika", "Panonija"}
	fs.vineyard.Parcels = append(fs.vineyard.Parcels, store.ParcelDetail{ID: 2, Name: "Donji", Varieties: []string{"Panonija"}})
	h := s.Handler()

	rec := do(t, h, "POST", "/api/journal", `{"kind":"zastita","date":"2026-06-05","product":"bakar","dose_kg_ha":0.5,"places":[{"vineyard":1,"variety":" Sremska zelenika "}]}`)
	if rec.Code != 201 {
		t.Fatalf("add: %d %s", rec.Code, rec.Body)
	}
	var e EntryJSON
	json.Unmarshal(rec.Body.Bytes(), &e)
	if len(e.Places) != 1 || e.Places[0].Variety != "Sremska zelenika" {
		t.Fatalf("places = %+v", e.Places)
	}
	if rec := do(t, h, "POST", "/api/journal", `{"kind":"rezidba","date":"2026-06-05","places":[{"vineyard":9,"variety":"Panonija"}]}`); rec.Code != 400 {
		t.Fatalf("unknown vineyard must be refused, got %d", rec.Code)
	}
	do(t, h, "POST", "/api/journal", `{"kind":"zapazanje","date":"2026-06-01","phase":"cvetanje","places":[{"vineyard":1,"variety":"Sremska zelenika"}]}`)

	rec = do(t, h, "GET", "/api/today?lang=sr-Latn", "")
	var td TodayJSON
	json.Unmarshal(rec.Body.Bytes(), &td)
	if len(td.Places) != 3 {
		t.Fatalf("places = %+v", td.Places)
	}
	sz, pa := td.Places[0], td.Places[1]
	if sz.Variety != "Sremska zelenika" || sz.Phase != "cvetanje" || sz.ProtectedUntil == nil {
		t.Fatalf("zelenika = %+v", sz)
	}
	if pa.Variety != "Panonija" || pa.Phase == "cvetanje" || pa.ProtectedUntil != nil || td.Places[2].VineyardName != "Donji" {
		t.Fatalf("panonija = %+v", pa)
	}

	// Change: the spraying was on both varieties of the first vineyard.
	body := `{"kind":"zastita","date":"2026-06-06","product":"bakar","dose_kg_ha":0.5,"places":[{"vineyard":1,"variety":"Sremska zelenika"},{"vineyard":1,"variety":"Panonija"}]}`
	if rec := do(t, h, "PUT", "/api/journal/"+e.ID, body); rec.Code != 200 {
		t.Fatalf("update: %d %s", rec.Code, rec.Body)
	}
	if rec := do(t, h, "PUT", "/api/journal/999", body); rec.Code != 404 {
		t.Fatalf("update missing: %d", rec.Code)
	}
	rec = do(t, h, "GET", "/api/today?lang=sr-Latn", "")
	json.Unmarshal(rec.Body.Bytes(), &td)
	if td.Places[1].ProtectedUntil == nil || *td.Places[1].ProtectedUntil != "2026-06-16" || td.Places[2].ProtectedUntil != nil {
		t.Fatalf("after update = %+v", td.Places)
	}
}

func TestSkyNow(t *testing.T) {
	at := time.Date(2026, 6, 10, 22, 30, 0, 0, time.UTC)
	h := models.NaNHour(at.Add(-time.Hour).Truncate(time.Hour))
	h.TempC, h.RainMM, h.SolarW = 15, 0, 0
	// Open-Meteo says clear at night; the station does not contradict it.
	if sky, night := skyNow(&forecast.Now{Sky: forecast.Clear, Night: true}, []models.Hour{h}, at); sky != "clear" || !night {
		t.Fatalf("clear night: %q %v", sky, night)
	}
	// It rains at the vineyard: the station wins over a cloudy forecast.
	wet := h
	wet.RainMM = 1.2
	if sky, _ := skyNow(&forecast.Now{Sky: forecast.Cloudy}, []models.Hour{wet}, at); sky != "rain" {
		t.Fatalf("station rain: %q", sky)
	}
	// Without Open-Meteo: unknown sky (no made-up sun), night from radiation.
	if sky, night := skyNow(nil, []models.Hour{h}, at); sky != "" || !night {
		t.Fatalf("no forecast: %q %v", sky, night)
	}
	// Old station data is ignored.
	if sky, _ := skyNow(&forecast.Now{Sky: forecast.Partly}, []models.Hour{wet}, at.Add(6*time.Hour)); sky != "partly" {
		t.Fatalf("old rain: %q", sky)
	}
}

type hourlyForecast struct{ forecast.Forecast }

func (f hourlyForecast) Get(context.Context, float64, float64, *time.Location) (forecast.Forecast, error) {
	return f.Forecast, nil
}

// The outlook is per variety and never changes today's risk.
func TestTodayOutlook(t *testing.T) {
	s, fs := setup(t)
	fs.vineyard.Parcels[0].Varieties = []string{"Panonija", "Sremska zelenika"}
	h := s.Handler()
	do(t, h, "POST", "/api/journal", `{"kind":"zapazanje","date":"2026-06-01","phase":"lastari"}`)
	if rec := do(t, h, "POST", "/api/journal", `{"kind":"zastita","area_ha":1,"date":"2026-06-10","products":[{"name":"Bakar","category":"bolesti","targets":["downy_mildew"],"unit":"kg","amount":1,"dose_ha":1,"copper_pct":50},{"name":"Sumpor","category":"bolesti","targets":["powdery_mildew"],"unit":"kg","amount":1,"dose_ha":3}],"places":[{"vineyard":1,"variety":"Panonija"}]}`); rec.Code != 201 {
		t.Fatalf("spraying: %d %s", rec.Code, rec.Body)
	}
	get := func() (td TodayJSON) {
		t.Helper()
		rec := do(t, h, "GET", "/api/today", "")
		if err := json.Unmarshal(rec.Body.Bytes(), &td); err != nil || rec.Code != 200 {
			t.Fatalf("%d %v %s", rec.Code, err, rec.Body)
		}
		return td
	}
	calm := get()
	if calm.Outlook != nil {
		t.Fatalf("no hourly forecast: outlook must be null, got %+v", calm.Outlook)
	}
	var f forecast.Forecast
	for ts := time.Date(2026, 6, 10, 0, 0, 0, 0, loc); ts.Before(time.Date(2026, 6, 15, 0, 0, 0, 0, loc)); ts = ts.Add(time.Hour) {
		hr := models.NaNHour(ts.UTC())
		hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin, hr.Forecast = 17, 60, 0, 0, true
		hr.WindMS, hr.WindMaxMS, hr.SolarW = 5, 7, 0
		if ts.Hour() >= 6 && ts.Hour() < 20 {
			hr.SolarW = 200
		}
		if ts.Hour() < 9 {
			hr.WindMS = 1.5
		}
		if ts.Day() == 13 {
			hr.RH, hr.RainMM, hr.LeafWetMin = 97, 0.7, 60
		}
		f.Hours = append(f.Hours, hr)
	}
	s.Forecast = hourlyForecast{f}
	td := get()
	a, _ := json.Marshal([]any{calm.Risks, calm.ActionTitle, calm.Why, calm.ProtectedUntil})
	b, _ := json.Marshal([]any{td.Risks, td.ActionTitle, td.Why, td.ProtectedUntil})
	if string(a) != string(b) {
		t.Fatalf("the forecast changed today's risk:\n%s\n%s", a, b)
	}
	o := td.Outlook
	if o == nil || len(o.Days) != 5 || o.Days[3].Date != "2026-06-13" || o.Days[3].Risks[0].Level != "medium" {
		t.Fatalf("outlook = %+v", o)
	}
	if o.Warning == nil || o.Warning.ActionKind != "spray" || o.Warning.Date != "2026-06-13" || o.Warning.ActBy != "2026-06-12" {
		t.Fatalf("warning = %+v", o.Warning)
	}
	// Local time of the vineyard, not UTC.
	if sw := o.Warning.Window; sw == nil || sw.From != "2026-06-11T06:00" || sw.To != "2026-06-11T09:00" || sw.Conditions.Text == "" || o.Warning.WindowNote != nil {
		t.Fatalf("window = %+v", o.Warning.Window)
	}
	kinds := map[string]string{}
	for _, p := range td.Places {
		kinds[p.Variety] = p.Outlook.Warning.ActionKind
	}
	if kinds["Panonija"] != "monitor" || kinds["Sremska zelenika"] != "spray" {
		t.Fatalf("sprayed variety only watches: %v", kinds)
	}
}
