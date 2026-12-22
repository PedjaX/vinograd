package store

import (
	"testing"
	"time"

	"vinograd/backend/internal/journal"
)

// Phenophases are marked per variety; a work can be changed; a deleted
// vineyard disappears from the places of the journal.
func TestJournalPlaces(t *testing.T) {
	s, ctx := freshStore(t)
	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil {
		t.Fatal(err)
	}
	v, _ := s.Vineyard(ctx, p.VineyardID)
	main := v.Parcels[0]
	main.Varieties = []string{"Sremska zelenika", "Panonija"}
	if _, err := s.SaveParcel(ctx, p.VineyardID, main); err != nil {
		t.Fatal(err)
	}
	donji, err := s.SaveParcel(ctx, p.VineyardID, ParcelDetail{Name: "Donji", RowSpacingM: 3, Varieties: []string{"Panonija"}})
	if err != nil {
		t.Fatal(err)
	}
	sz := journal.Place{Vineyard: p.ID, Variety: "Sremska zelenika"}
	pa := journal.Place{Vineyard: p.ID, Variety: "Panonija"}
	dp := journal.Place{Vineyard: donji, Variety: "Panonija"}
	day := func(d int) time.Time { return time.Date(2026, 5, d, 0, 0, 0, 0, time.UTC) }

	// Flowering: first on the whole holding (old style), then per variety.
	if _, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Observation, Start: day(20), Phenophase: "cvetanje"}); err != nil {
		t.Fatal(err)
	}
	if _, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Observation, Start: day(26), Phenophase: "cvetanje", Places: []journal.Place{sz}}); err != nil {
		t.Fatal(err)
	}
	if _, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Observation, Start: day(28), Phenophase: "cvetanje", Places: []journal.Place{pa, dp}}); err != nil {
		t.Fatal(err)
	}
	es, _ := s.Journal(ctx, p.ID)
	if len(es) != 2 || len(es[0].Places) != 2 || len(es[1].Places) != 1 || es[1].Places[0] != sz {
		t.Fatalf("phases = %+v", es)
	}
	// Panonija in Donji is marked again: only that place leaves the earlier mark.
	if _, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Observation, Start: day(30), Phenophase: "cvetanje", Places: []journal.Place{dp}}); err != nil {
		t.Fatal(err)
	}
	es, _ = s.Journal(ctx, p.ID)
	if len(es) != 3 || es[1].Places[0] != pa || len(es[1].Places) != 1 {
		t.Fatalf("after re-mark = %+v", es)
	}

	// A spraying in both vineyards, then changed to the first one only.
	id, err := s.AddJournal(ctx, p.ID, journal.Entry{Kind: journal.Protection, Start: day(10), AreaHa: 1.2,
		Products: []journal.Product{{Name: "Sumpor", DoseHa: 3, Unit: "kg"}}, Places: []journal.Place{sz, pa, dp}})
	if err != nil {
		t.Fatal(err)
	}
	if err := s.UpdateJournal(ctx, p.ID, id, journal.Entry{Kind: journal.Protection, Start: day(11), AreaHa: 0.8, Note: "ispravljeno",
		Products: []journal.Product{{Name: "Sumpor", DoseHa: 3, Unit: "kg"}}, Places: []journal.Place{sz, pa}}); err != nil {
		t.Fatal(err)
	}
	if err := s.UpdateJournal(ctx, p.ID, "999999", journal.Entry{Kind: journal.Pruning, Start: day(1)}); err != ErrNotFound {
		t.Fatalf("missing entry: %v", err)
	}
	es, _ = s.Journal(ctx, p.ID)
	var spray journal.Entry
	for _, e := range es {
		if e.ID == id {
			spray = e
		}
	}
	if spray.Note != "ispravljeno" || spray.AreaHa != 0.8 || len(spray.Places) != 2 || !spray.Start.Equal(day(11)) {
		t.Fatalf("updated = %+v", spray)
	}

	// Deleting Donji removes it from the places; the phase marked only there goes with it.
	if err := s.DeleteParcel(ctx, p.VineyardID, donji); err != nil {
		t.Fatal(err)
	}
	es, _ = s.Journal(ctx, p.ID)
	for _, e := range es {
		for _, pl := range e.Places {
			if pl.Vineyard == donji {
				t.Fatalf("deleted vineyard still in %+v", e)
			}
		}
	}
	if len(es) != 3 || es[0].Places[0] != pa {
		t.Fatalf("after delete = %+v", es)
	}
}

// Symptoms of an observation are kept, changed and read back.
func TestJournalSymptoms(t *testing.T) {
	s, ctx := freshStore(t)
	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil {
		t.Fatal(err)
	}
	e := journal.Entry{Kind: journal.Observation, Start: time.Date(2026, 6, 9, 0, 0, 0, 0, time.UTC),
		Symptoms: []journal.Symptom{{Disease: "downy_mildew", Amount: journal.AmountFew}, {Disease: "grey_mould", Amount: journal.AmountNone}}}
	id, err := s.AddJournal(ctx, p.ID, e)
	if err != nil {
		t.Fatal(err)
	}
	es, err := s.Journal(ctx, p.ID)
	if err != nil || len(es) != 1 || len(es[0].Symptoms) != 2 || es[0].Symptoms[0] != e.Symptoms[0] {
		t.Fatalf("saved = %+v, %v", es, err)
	}
	e.Symptoms = nil
	if err := s.UpdateJournal(ctx, p.ID, id, e); err != nil {
		t.Fatal(err)
	}
	if es, _ = s.Journal(ctx, p.ID); len(es[0].Symptoms) != 0 {
		t.Fatalf("changed = %+v", es)
	}
}
