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
	in := &Ingester{Src: src, Archive: &archive.Store{Root: root}, DB: db, Now: func() time.Time { return now }, Window: 3 * 24 * time.Hour}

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
