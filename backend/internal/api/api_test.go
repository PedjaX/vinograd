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
	hours   []models.Hour
	entries []journal.Entry
	parcel  store.Parcel
	nextID  int
}

func (f *fakeStore) FirstStation(context.Context) (string, error) { return "ST", nil }
func (f *fakeStore) EnsureParcel(context.Context, string) (store.Parcel, error) {
	return f.parcel, nil
}
func (f *fakeStore) UpdateParcel(_ context.Context, p store.Parcel) error { f.parcel = p; return nil }
func (f *fakeStore) Journal(context.Context, int64) ([]journal.Entry, error) {
	return f.entries, nil
}
func (f *fakeStore) AddJournal(_ context.Context, _ int64, e journal.Entry) (string, error) {
	f.nextID++
	e.ID = strconv.Itoa(f.nextID)
	f.entries = append(f.entries, e)
	return e.ID, nil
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

type fakeForecast []forecast.Day

func (f fakeForecast) Get(context.Context, float64, float64, *time.Location) ([]forecast.Day, error) {
	return f, nil
}

var loc, _ = time.LoadLocation("Europe/Belgrade")

// now: a June day; station data for the last 10 days with a 4-hour gap.
func setup(t *testing.T) (*Server, *fakeStore) {
	t.Helper()
	now := time.Date(2026, 6, 10, 12, 30, 0, 0, loc)
	lat, lon := 45.1, 19.8
	fs := &fakeStore{parcel: store.Parcel{ID: 1, Name: "Moj vinograd", StationID: "ST", Varieties: []string{"Panonija"}, Lat: &lat, Lon: &lon}}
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
	if rec := do(t, h, "PUT", "/api/parcel", `{"name":"Zapadna","rows":34,"row_length_m":100,"row_spacing_m":2.5}`); rec.Code != 200 || !strings.Contains(rec.Body.String(), "Zapadna") {
		t.Fatalf("put parcel: %d %s", rec.Code, rec.Body)
	}
	rec = do(t, h, "PUT", "/api/parcel", `{"name":" Zapadna ","rows":34,"row_length_m":100,"row_spacing_m":2.5,"vine_spacing_m":0.8,
		"varieties":["Sremska  zelenika","panonija","Panonija",""],"cadastral_municipality":"Irig","cadastral_number":"512/3","lat":45.1,"lon":19.86}`)
	p = ParcelJSON{}
	json.Unmarshal(rec.Body.Bytes(), &p)
	if rec.Code != 200 || p.AreaHa != 0.85 || p.Vines != 34*125 || p.Lat == nil || *p.Lat != 45.1 || p.CadastralNumber != "512/3" ||
		len(p.Varieties) != 2 || p.Varieties[0] != "Sremska zelenika" || p.Name != "Zapadna" {
		t.Fatalf("put parcel with location: %d %+v", rec.Code, p)
	}
	for _, bad := range []string{
		`{"name":"","rows":1}`,
		`{"name":"A","rows":-1}`,
		`{"name":"A","lat":45}`,
		`{"name":"A","lat":95,"lon":19}`,
		`{"name":"A","row_spacing_m":250}`,
	} {
		if rec := do(t, h, "PUT", "/api/parcel", bad); rec.Code != 400 {
			t.Errorf("PUT %s = %d, want 400", bad, rec.Code)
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
