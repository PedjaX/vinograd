package store

import (
	"context"
	"os"
	"testing"
	"time"

	"vinograd/backend/internal/journal"
)

func TestParcelAndJournal(t *testing.T) {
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
	p2, err := s.EnsureParcel(ctx, "ST")
	if err != nil || p2.ID != p.ID || len(p2.Varieties) != 2 {
		t.Fatalf("second EnsureParcel = %+v, %v", p2, err)
	}
	p.Rows, p.RowLengthM, p.RowSpacingM = 34, 100, 2.5
	if err := s.UpdateParcel(ctx, p); err != nil {
		t.Fatal(err)
	}
	if p3, _ := s.EnsureParcel(ctx, "ST"); p3.Rows != 34 || p3.RowSpacingM != 2.5 || p3.VineSpacingM != 0 || p3.ParcelLat != nil {
		t.Fatalf("dimensions not saved: %+v", p3)
	}
	lat, lon := 45.1, 19.9
	p.VineSpacingM, p.CadastralMunicipality, p.CadastralNumber, p.ParcelLat, p.ParcelLon = 0.9, "Sremski Karlovci", "1234/2", &lat, &lon
	p.Varieties = []string{"Panonija", "Tamjanika"} // Sremska zelenika removed, Tamjanika added
	if err := s.UpdateParcel(ctx, p); err != nil {
		t.Fatal(err)
	}
	p4, _ := s.EnsureParcel(ctx, "ST")
	if p4.VineSpacingM != 0.9 || p4.CadastralNumber != "1234/2" || p4.ParcelLat == nil || *p4.ParcelLon != 19.9 ||
		len(p4.Varieties) != 2 || p4.Varieties[0] != "Panonija" || p4.Varieties[1] != "Tamjanika" {
		t.Fatalf("location or varieties not saved: %+v", p4)
	}
	p4.Varieties = nil // nil keeps the list
	if err := s.UpdateParcel(ctx, p4); err != nil {
		t.Fatal(err)
	}
	if p5, _ := s.EnsureParcel(ctx, "ST"); len(p5.Varieties) != 2 {
		t.Fatalf("nil varieties must keep the list: %+v", p5)
	}

	d := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	spray := journal.Entry{Kind: journal.Protection, Start: d, Products: []journal.Product{{Name: "bakar", DoseHa: 1.5, CopperShare: 1}}}
	if _, err := s.AddJournal(ctx, p.ID, spray); err != nil {
		t.Fatal(err)
	}
	if _, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Protection, Start: d}); err == nil {
		t.Fatal("protection without products must be refused")
	}
	mark := journal.Entry{Kind: journal.Observation, Start: d.AddDate(0, 0, 1), Phenophase: "cvetanje"}
	if _, err := s.AddJournal(ctx, p.ID, mark); err != nil {
		t.Fatal(err)
	}
	mark.Start = d.AddDate(0, 0, 5) // corrected date replaces the first mark
	id, err := s.AddJournal(ctx, p.ID, mark)
	if err != nil {
		t.Fatal(err)
	}
	es, err := s.Journal(ctx, p.ID)
	if err != nil {
		t.Fatal(err)
	}
	if len(es) != 2 || es[0].ID != id || es[1].Products[0].DoseHa != 1.5 || es[0].BlockID != ParcelBlockID(p.ID) {
		t.Fatalf("journal = %+v", es)
	}
	if err := s.DeleteJournal(ctx, p.ID, id); err != nil {
		t.Fatal(err)
	}
	if es, _ := s.Journal(ctx, p.ID); len(es) != 1 {
		t.Fatalf("after delete = %+v", es)
	}
}
