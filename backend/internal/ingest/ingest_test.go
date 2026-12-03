package ingest

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"testing"
	"time"

	"vinograd/backend/internal/archive"
	"vinograd/backend/internal/fieldclimate"
	"vinograd/backend/internal/store"
)

// fakeSource serves one reading per 15 minutes of a temperature sensor.
type fakeSource struct {
	station fieldclimate.Station
	calls   int
}

func series(from, to time.Time) []byte {
	var dates []string
	var vals []float64
	for t := from.Truncate(15 * time.Minute); t.Before(to); t = t.Add(15 * time.Minute) {
		if t.Before(from) {
			continue
		}
		dates = append(dates, t.UTC().Format("2006-01-02 15:04:05"))
		vals = append(vals, 10+float64(t.Hour()))
	}
	b, _ := json.Marshal(map[string]any{
		"dates": dates,
		"data":  []any{map[string]any{"name": "HC Air temperature", "code": 506, "ch": 1, "unit": "°C", "values": map[string]any{"avg": vals}}},
	})
	return b
}

func (f *fakeSource) UserStations(context.Context) ([]fieldclimate.Station, []byte, error) {
	b, _ := json.Marshal([]fieldclimate.Station{f.station})
	return []fieldclimate.Station{f.station}, b, nil
}

func (f *fakeSource) DataRange(_ context.Context, _ string, _ fieldclimate.Group, from, to time.Time) ([]byte, error) {
	f.calls++
	return series(from, to), nil
}

func (f *fakeSource) DataLast(_ context.Context, _ string, _ fieldclimate.Group, n int) ([]byte, error) {
	now := time.Date(2026, 5, 10, 12, 0, 0, 0, time.UTC)
	return series(now.Add(-time.Duration(n)*15*time.Minute), now), nil
}

func testDB(t *testing.T) *store.Store {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	s, err := store.Open(ctx, url)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(s.Close)
	if _, err := s.DB.Exec(ctx, `DROP SCHEMA public CASCADE; CREATE SCHEMA public`); err != nil {
		t.Fatal(err)
	}
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err := s.Migrate(ctx); err != nil { // second run must be a no-op
		t.Fatal(err)
	}
	return s
}

func TestBackfillPullReimport(t *testing.T) {
	ctx := context.Background()
	db := testDB(t)
	st := fieldclimate.Station{}
	st.Name.Original = "00208E6F"
	st.Name.Custom = "Vinograd"
	st.Position.Geo.Coordinates = []float64{19.95, 45.2}
	st.Dates.MinDate = "2026-05-01 00:00:00"

	now := time.Date(2026, 5, 10, 12, 0, 0, 0, time.UTC)
	src := &fakeSource{station: st}
	root := t.TempDir()
	in := &Ingester{Src: src, Archive: &archive.Store{Root: root}, DB: db, Now: func() time.Time { return now }, Window: 3 * 24 * time.Hour, MaxHistory: 60 * 24 * time.Hour}

	sts, err := in.SyncStations(ctx)
	if err != nil || len(sts) != 1 {
		t.Fatalf("sync: %v %v", sts, err)
	}
	n, err := in.Backfill(ctx, sts[0])
	if err != nil {
		t.Fatal(err)
	}
	want := int64(9*24*4 + 12*4) // 1 May 00:00 .. 10 May 12:00, every 15 min
	if n != want || src.calls != 4 {
		t.Fatalf("backfill inserted %d (want %d) in %d calls", n, want, src.calls)
	}
	// Rerun resumes from the last value: nothing new.
	if n, err := in.Backfill(ctx, sts[0]); err != nil || n != 0 {
		t.Fatalf("second backfill: %d, %v", n, err)
	}
	// Pull overlaps with stored data: duplicates are ignored.
	if err := in.Pull(ctx, sts); err != nil {
		t.Fatal(err)
	}
	if c, _ := db.CountMeasurements(ctx, "00208E6F"); c != want {
		t.Fatalf("count after pull = %d, want %d", c, want)
	}

	// Wipe measurements and rebuild them from the archive alone.
	if _, err := db.DB.Exec(ctx, `DELETE FROM measurements`); err != nil {
		t.Fatal(err)
	}
	re, err := in.Reimport(ctx, root)
	if err != nil {
		t.Fatal(err)
	}
	if re != want {
		t.Fatalf("reimport inserted %d, want %d", re, want)
	}
	var name string
	if err := db.DB.QueryRow(ctx, `SELECT name FROM stations WHERE id = $1`, "00208E6F").Scan(&name); err != nil || name != "Vinograd" {
		t.Fatalf("station name = %q, %v", name, err)
	}
	fmt.Fprintln(os.Stderr, "backfill+pull+reimport ok:", want, "values")
}

// After the collector was down for longer than the last records cover, Pull
// fetches the whole gap, not only the last 12 records.
func TestPullFillsGap(t *testing.T) {
	ctx := context.Background()
	db := testDB(t)
	st := fieldclimate.Station{}
	st.Name.Original = "050171DA"
	stopped := time.Date(2026, 5, 10, 7, 0, 0, 0, time.UTC)
	now := time.Date(2026, 5, 10, 12, 0, 0, 0, time.UTC) // 5 hours later
	src := &fakeSource{station: st}
	in := &Ingester{Src: src, Archive: &archive.Store{Root: t.TempDir()}, DB: db, Now: func() time.Time { return stopped }}
	if _, err := in.SyncStations(ctx); err != nil {
		t.Fatal(err)
	}
	if _, err := in.Backfill(ctx, st); err != nil {
		t.Fatal(err)
	}
	in.Now = func() time.Time { return now }
	src.calls = 0
	if err := in.Pull(ctx, []fieldclimate.Station{st}); err != nil {
		t.Fatal(err)
	}
	if src.calls != 1 {
		t.Fatalf("pull made %d requests, want 1 (daily quota)", src.calls)
	}
	last, err := db.LastMeasurement(ctx, "050171DA")
	if err != nil || !last.Equal(now.Add(-15*time.Minute)) {
		t.Fatalf("last value %v, %v", last, err)
	}
	var n int64
	if err := db.DB.QueryRow(ctx, `SELECT count(*) FROM measurements WHERE station_id = $1 AND ts >= $2`, "050171DA", stopped).Scan(&n); err != nil || n != 5*4 {
		t.Fatalf("values in the 5-hour gap: %d (want 20), %v", n, err)
	}
}

// limitedSource refuses windows older than 30 days, like FieldClimate.
type limitedSource struct {
	fakeSource
	now time.Time
}

func (l *limitedSource) DataRange(ctx context.Context, st string, g fieldclimate.Group, from, to time.Time) ([]byte, error) {
	if from.Before(l.now.Add(-30 * 24 * time.Hour)) {
		return nil, &fieldclimate.APIError{Status: 403, Body: `{"message":"Search history access is limited to 30 days from today"}`}
	}
	return l.fakeSource.DataRange(ctx, st, g, from, to)
}

func TestBackfillRespectsHistoryLimit(t *testing.T) {
	ctx := context.Background()
	db := testDB(t)
	st := fieldclimate.Station{}
	st.Name.Original = "050171DA"
	st.Dates.MinDate = "2026-01-01 00:00:00" // much older than 30 days
	now := time.Date(2026, 12, 1, 18, 0, 0, 0, time.UTC)

	// Default MaxHistory: starts inside the limit, no refusals.
	src := &limitedSource{fakeSource: fakeSource{station: st}, now: now}
	in := &Ingester{Src: src, Archive: &archive.Store{Root: t.TempDir()}, DB: db, Now: func() time.Time { return now }}
	if _, err := in.SyncStations(ctx); err != nil {
		t.Fatal(err)
	}
	n, err := in.Backfill(ctx, st)
	if err != nil {
		t.Fatalf("backfill must not fail on the 30-day limit: %v", err)
	}
	if want := int64(29 * 24 * 4); n != want {
		t.Fatalf("imported %d values, want %d (29 days)", n, want)
	}

	// A longer MaxHistory hits the refusal and skips those windows instead of stopping.
	if _, err := db.DB.Exec(ctx, `DELETE FROM measurements`); err != nil {
		t.Fatal(err)
	}
	in.MaxHistory = 45 * 24 * time.Hour
	n, err = in.Backfill(ctx, st)
	if err != nil || n == 0 {
		t.Fatalf("backfill with refused windows: %d, %v", n, err)
	}
}

// quotaSource refuses like FieldClimate when the daily quota is used up.
type quotaSource struct {
	fakeSource
	refuse bool
}

func (q *quotaSource) DataRange(ctx context.Context, st string, g fieldclimate.Group, from, to time.Time) ([]byte, error) {
	q.calls++
	if q.refuse {
		return nil, &fieldclimate.APIError{Status: 403, Body: `{"message":"Request quota was reached: 48\/48"}`}
	}
	return series(from, to), nil
}

// After "Request quota was reached" the collector stops asking for an hour
// instead of spending more requests, then continues where it stopped.
func TestPullWaitsAfterQuota(t *testing.T) {
	ctx := context.Background()
	db := testDB(t)
	st := fieldclimate.Station{}
	st.Name.Original = "050171DA"
	now := time.Date(2026, 12, 3, 12, 0, 0, 0, time.UTC)
	src := &quotaSource{fakeSource: fakeSource{station: st}}
	in := &Ingester{Src: src, Archive: &archive.Store{Root: t.TempDir()}, DB: db, Now: func() time.Time { return now }}
	if _, err := in.SyncStations(ctx); err != nil {
		t.Fatal(err)
	}
	if _, err := in.Backfill(ctx, st); err != nil {
		t.Fatal(err)
	}
	src.refuse, src.calls = true, 0
	sts := []fieldclimate.Station{st}
	for i := 0; i < 3; i++ { // 15, 30, 45 minutes later
		now = now.Add(15 * time.Minute)
		in.Pull(ctx, sts)
	}
	if src.calls != 1 {
		t.Fatalf("%d requests while the quota is used up, want 1", src.calls)
	}
	src.refuse = false
	now = now.Add(time.Hour)
	in.Pull(ctx, sts)
	if last, _ := db.LastMeasurement(ctx, "050171DA"); !last.Equal(now.Truncate(15 * time.Minute).Add(-15 * time.Minute)) {
		t.Fatalf("after the pause the gap must be filled, last value %v", last)
	}
}
