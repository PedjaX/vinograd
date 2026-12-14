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
	if err != nil || p2.ID != p.ID {
		t.Fatalf("second EnsureParcel = %+v, %v", p2, err)
	}
	v, err := s.Vineyard(ctx, p.VineyardID)
	if err != nil || len(v.Parcels) != 1 || len(v.Parcels[0].Varieties) != 2 || !v.Parcels[0].Main {
		t.Fatalf("vineyard = %+v, %v", v, err)
	}
	lat, lon := 45.1, 19.9
	eighty := 80
	main := v.Parcels[0]
	main.RowSpacingM, main.VineSpacingM = 2.5, 1.25
	main.Varieties = []string{"Panonija"} // Sremska zelenika removed, Tamjanika comes from a row
	main.Cadastral = []Cadastral{{Municipality: "Irig", Number: "512/3", AreaM2: 6000, Lat: &lat, Lon: &lon}, {Number: "513"}}
	main.Rows = []Row{{Variety: "Panonija", Vines: &eighty, Orientation: "ns", Missing: 3,
		Line: [][2]LatLon{{{45.1, 19.9}, {45.1009, 19.9}}}}, {Variety: "Tamjanika", LengthM: 98.5}}
	bearing, at, width := 2.5, 40.0, 4.0
	main.Boundary = []LatLon{{45.1, 19.9}, {45.101, 19.9}, {45.101, 19.901}}
	main.BoundaryMode, main.RowBearingDeg, main.HeadlandStartM, main.HeadlandEndM = "walk", &bearing, 5, 6
	main.PassageAtM, main.PassageWidthM = &at, &width
	year := 2015
	main.PlantedYear = &year
	if _, err := s.SaveParcel(ctx, p.VineyardID, main); err != nil {
		t.Fatal(err)
	}
	second, err := s.SaveParcel(ctx, p.VineyardID, ParcelDetail{Name: "Donji", RowSpacingM: 3, Rows: []Row{{LengthM: 50}}})
	if err != nil {
		t.Fatal(err)
	}
	v, _ = s.Vineyard(ctx, p.VineyardID)
	got := v.Parcels[0]
	if len(v.Parcels) != 2 || len(got.Rows) != 2 || got.Rows[0].Vines == nil || *got.Rows[0].Vines != 80 || got.Rows[0].LengthM != 0 ||
		got.Rows[1].Variety != "Tamjanika" || len(got.Varieties) != 2 || got.Varieties[1] != "Tamjanika" ||
		len(got.Cadastral) != 2 || got.Cadastral[0].AreaM2 != 6000 || got.Cadastral[1].Lat != nil || v.Parcels[1].Main ||
		got.Rows[0].Missing != 3 || len(got.Rows[0].Line) != 1 || got.Rows[0].Line[0][1][0] != 45.1009 || got.Rows[1].Line != nil ||
		len(got.Boundary) != 3 || got.BoundaryMode != "walk" || *got.RowBearingDeg != 2.5 || got.HeadlandEndM != 6 ||
		*got.PassageWidthM != 4 || v.Parcels[1].Boundary != nil || v.Parcels[1].PassageAtM != nil ||
		got.PlantedYear == nil || *got.PlantedYear != 2015 || v.Parcels[1].PlantedYear != nil {
		t.Fatalf("saved vineyard = %+v", v)
	}
	if p3, _ := s.EnsureParcel(ctx, "ST"); p3.ParcelLat == nil || *p3.ParcelLat != 45.1 {
		t.Fatalf("position from cadastral parcel: %+v", p3)
	}
	if err := s.DeleteParcel(ctx, p.VineyardID, second); err != nil {
		t.Fatal(err)
	}
	if err := s.DeleteParcel(ctx, p.VineyardID+1, p.ID); err != ErrNotFound {
		t.Fatalf("other vineyard = %v", err)
	}
	if err := s.DeleteParcel(ctx, p.VineyardID, p.ID); err != ErrMainParcel {
		t.Fatalf("delete the only vineyard = %v", err)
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

	// Deleting the station's vineyard moves the station and the journal to the next one.
	third, err := s.SaveParcel(ctx, p.VineyardID, ParcelDetail{Name: "Pored kuće", RowSpacingM: 2.5, Rows: []Row{{LengthM: 60}}})
	if err != nil {
		t.Fatal(err)
	}
	if err := s.DeleteParcel(ctx, p.VineyardID, p.ID); err != nil {
		t.Fatalf("delete main = %v", err)
	}
	moved, err := s.EnsureParcel(ctx, "ST")
	if err != nil || moved.ID != third || moved.VineyardID != p.VineyardID {
		t.Fatalf("station parcel after delete = %+v, %v", moved, err)
	}
	if es, _ := s.Journal(ctx, third); len(es) != 1 {
		t.Fatalf("journal after moving = %+v", es)
	}
	if v, _ := s.Vineyard(ctx, p.VineyardID); len(v.Parcels) != 1 || !v.Parcels[0].Main || v.Parcels[0].Name != "Pored kuće" {
		t.Fatalf("vineyard after moving = %+v", v)
	}
	if err := s.DeleteParcel(ctx, p.VineyardID, third); err != ErrMainParcel {
		t.Fatalf("delete last = %v", err)
	}
}
