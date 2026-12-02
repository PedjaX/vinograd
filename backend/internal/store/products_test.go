package store

import (
	"context"
	"os"
	"testing"
	"time"

	"vinograd/backend/internal/journal"
)

func TestProductsAndSpraying(t *testing.T) {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	s, err := Open(ctx, url)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	if _, err := s.DB.Exec(ctx, `DROP SCHEMA public CASCADE; CREATE SCHEMA public`); err != nil {
		t.Fatal(err)
	}
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err := s.EnsureStation(ctx, "ST"); err != nil {
		t.Fatal(err)
	}
	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil {
		t.Fatal(err)
	}

	ps, err := s.Products(ctx, p.VineyardID)
	if err != nil || len(ps) != len(journal.DefaultLibrary) || ps[0].Category != journal.CatDisease || ps[len(ps)-1].Category != journal.CatHomemade {
		t.Fatalf("library = %d %v", len(ps), err)
	}
	// Deleting all built-ins must not bring them back.
	for _, x := range ps {
		if err := s.DeleteProduct(ctx, p.VineyardID, x.ID); err != nil {
			t.Fatal(err)
		}
	}
	id, err := s.SaveProduct(ctx, p.VineyardID, journal.LibraryProduct{Name: "Kopriva", Category: journal.CatHomemade, Unit: "L", NPct: 0.1, Recipe: "1 kg na 10 L"})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := s.SaveProduct(ctx, p.VineyardID, journal.LibraryProduct{ID: id, Name: "Kopriva 1:20", Category: journal.CatHomemade, Unit: "L", Targets: []string{"downy_mildew"}}); err != nil {
		t.Fatal(err)
	}
	ps, _ = s.Products(ctx, p.VineyardID)
	if len(ps) != 1 || ps[0].Name != "Kopriva 1:20" || len(ps[0].Targets) != 1 {
		t.Fatalf("after edit = %+v", ps)
	}
	if _, err := s.SaveProduct(ctx, p.VineyardID, journal.LibraryProduct{ID: id + 99, Name: "X", Category: journal.CatHomemade, Unit: "L"}); err != ErrNotFound {
		t.Fatalf("unknown id: %v", err)
	}

	e := journal.Entry{Kind: journal.Protection, Start: time.Date(2026, 6, 1, 8, 0, 0, 0, time.UTC), AreaHa: 0.5, WaterL: 200,
		Products: []journal.Product{{ProductID: id, Name: "Bakar", Category: journal.CatDisease, Unit: "kg", Amount: 0.75, DoseHa: 1.5, CopperShare: 0.5, Targets: []string{"downy_mildew"}}}}
	if _, err := s.AddJournal(ctx, p.ID, e); err != nil {
		t.Fatal(err)
	}
	es, _ := s.Journal(ctx, p.ID)
	if len(es) != 1 || es[0].WaterL != 200 || es[0].Products[0].Amount != 0.75 || es[0].Products[0].Category != journal.CatDisease || es[0].Products[0].Targets[0] != "downy_mildew" {
		t.Fatalf("journal = %+v", es)
	}
}
