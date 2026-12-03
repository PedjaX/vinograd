package store

import (
	"context"
	"os"
	"sync"
	"testing"
)

func freshStore(t *testing.T) (*Store, context.Context) {
	t.Helper()
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	s, err := Open(ctx, url)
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
	if err := s.EnsureStation(ctx, "ST"); err != nil {
		t.Fatal(err)
	}
	return s, ctx
}

// The app opens with several requests at once: they must share one vineyard.
func TestEnsureParcelConcurrent(t *testing.T) {
	s, ctx := freshStore(t)
	var wg sync.WaitGroup
	for range 8 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			if _, err := s.EnsureParcel(ctx, "ST"); err != nil {
				t.Error(err)
			}
		}()
	}
	wg.Wait()
	var vineyards, parcels int
	if err := s.DB.QueryRow(ctx, `SELECT (SELECT count(*) FROM vineyards), (SELECT count(*) FROM parcels)`).Scan(&vineyards, &parcels); err != nil {
		t.Fatal(err)
	}
	if vineyards != 1 || parcels != 1 {
		t.Fatalf("vineyards = %d, parcels = %d", vineyards, parcels)
	}
}

// Duplicate vineyards of one station (made before the lock) are merged into the
// one with the journal; empty default parcels go away.
func TestMergeDuplicateHoldings(t *testing.T) {
	s, ctx := freshStore(t)
	exec := func(sql string, args ...any) {
		t.Helper()
		if _, err := s.DB.Exec(ctx, sql, args...); err != nil {
			t.Fatal(err)
		}
	}
	exec(`INSERT INTO users (id, email) VALUES (1, 'u@x')`)
	exec(`INSERT INTO vineyards (id, user_id, name) VALUES (1, 1, 'Vinogradi'), (2, 1, 'Moj vinograd'), (3, 1, 'Moj vinograd'), (4, 1, 'Moj vinograd')`)
	exec(`INSERT INTO parcels (id, vineyard_id, name, station_id) VALUES
		(3, 3, 'Moj vinograd', 'ST'), (4, 4, 'Moj vinograd', 'ST'), (6, 1, 'Vinograd pored kuće', 'ST'), (7, 2, 'Vinograd pored kuće', 'ST')`)
	exec(`INSERT INTO vine_rows (parcel_id, position, length_m) VALUES (6, 1, 100), (7, 1, 100)`)
	exec(`INSERT INTO journal_entries (parcel_id, kind, start_at) VALUES (6, 'tillage', now()), (6, 'tillage', now())`)
	exec(`INSERT INTO products (vineyard_id, name, category) VALUES (1, 'Bakar', 'bolesti'), (2, 'Bakar', 'bolesti'), (2, 'Kopriva', 'domaci')`)
	exec(`DELETE FROM schema_migrations WHERE name LIKE '%0006_one_holding_per_station.sql'`)
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}

	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil || p.ID != 6 || p.VineyardID != 1 {
		t.Fatalf("station parcel = %+v, %v", p, err)
	}
	v, err := s.Vineyard(ctx, 1)
	if err != nil || len(v.Parcels) != 2 || !v.Parcels[0].Main || v.Parcels[1].ID != 7 || v.Parcels[1].Main {
		t.Fatalf("merged vineyard = %+v, %v", v, err)
	}
	var vineyards, products int
	if err := s.DB.QueryRow(ctx, `SELECT (SELECT count(*) FROM vineyards), (SELECT count(*) FROM products WHERE vineyard_id = 1)`).Scan(&vineyards, &products); err != nil {
		t.Fatal(err)
	}
	if vineyards != 1 || products != 2 {
		t.Fatalf("vineyards = %d, products = %d", vineyards, products)
	}
	// Now the station's vineyard can be deleted and the app stays in the same holding.
	if err := s.DeleteParcel(ctx, 1, 6); err != nil {
		t.Fatal(err)
	}
	if p, _ := s.EnsureParcel(ctx, "ST"); p.ID != 7 || p.VineyardID != 1 {
		t.Fatalf("after delete = %+v", p)
	}
	if es, _ := s.Journal(ctx, 7); len(es) != 2 {
		t.Fatalf("journal = %+v", es)
	}
}
