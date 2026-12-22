package api

import (
	"strings"
	"testing"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/store"
)

func organicVineyard() store.Vineyard {
	return store.Vineyard{ID: 1, Name: "Moj posed", Parcels: []store.ParcelDetail{
		{ID: 1, Name: "Gornji", RowSpacingM: 2.5, Varieties: []string{"Sremska zelenika", "Panonija"}, Main: true,
			Cadastral: []store.Cadastral{{Municipality: "Čortanovci", Number: "1234/5", AreaM2: 6000}},
			Rows:      []store.Row{{Variety: "Sremska zelenika", LengthM: 800}, {Variety: "Panonija", LengthM: 1200}}},
		{ID: 2, Name: "Donji", RowSpacingM: 2.5, Varieties: []string{"Panonija"}, Rows: []store.Row{{Variety: "Panonija", LengthM: 400}}},
	}}
}

func buildTest(es []journal.Entry, year int) organicReport {
	c := i18n.MustLoad()
	T := func(key string, kv ...any) string { return c.T("sr-Latn", i18n.M(key, kv...)) }
	return buildOrganic(organicVineyard(), es, year, time.Date(2026, 12, 22, 12, 0, 0, 0, loc), loc, "sr-Latn", T)
}

// Copper counts only where it was sprayed, in the chosen year and the 7-year window.
func TestOrganicCopperPerPlace(t *testing.T) {
	cu := func(date time.Time, amount, ha float64, places ...journal.Place) journal.Entry {
		return journal.Entry{Kind: journal.Protection, Start: date, AreaHa: ha, Places: places, Products: []journal.Product{
			{Name: "Bakar-hidroksid", ActiveSub: "bakar-hidroksid", Category: journal.CatDisease, Unit: "kg", Amount: amount, DoseHa: amount / ha,
				CopperShare: 0.5, PHIDays: 21, Targets: []string{"downy_mildew"}}}}
	}
	sz, pa, dp := journal.Place{Vineyard: 1, Variety: "Sremska zelenika"}, journal.Place{Vineyard: 1, Variety: "panonija"}, journal.Place{Vineyard: 2, Variety: "Panonija"}
	day := func(y, m, d int) time.Time { return time.Date(y, time.Month(m), d, 0, 0, 0, 0, loc) }
	es := []journal.Entry{
		cu(day(2026, 6, 8), 0.4, 0.2, sz),      // 1 kg Cu/ha, 0.2 kg
		cu(day(2026, 5, 20), 0.5, 0.5, sz, pa), // 0.5 kg Cu/ha, 0.25 kg
		cu(day(2026, 1, 1), 0.1, 0.1, dp),      // midnight in Belgrade is still 2025 in UTC
		cu(day(2020, 6, 1), 0.2, 0.2, sz),      // first year of the window
		cu(day(2019, 6, 1), 9, 0.2, sz),        // before the window
		cu(day(2027, 1, 1), 9, 0.2, sz),        // after the year
	}
	r := buildTest(es, 2026)
	if r.CopperKg != "0,5" {
		t.Errorf("copper kg = %s", r.CopperKg)
	}
	want := []organicCopper{
		{Place: "Gornji, Sremska zelenika", Area: "0,2", Year: "1,5", Window: "2"},
		{Place: "Gornji, Panonija", Area: "0,3", Year: "0,5", Window: "0,5"},
		{Place: "Donji, Panonija", Area: "0,1", Year: "0,5", Window: "0,5"},
	}
	if len(r.Copper) != len(want) {
		t.Fatalf("copper = %+v", r.Copper)
	}
	for i, w := range want {
		if r.Copper[i] != w {
			t.Errorf("copper %d = %+v, want %+v", i, r.Copper[i], w)
		}
	}
	if len(r.Sprays) != 3 || r.Sprays[0].Date != "1. 1. 2026." || r.Sprays[2].Date != "8. 6. 2026." {
		t.Fatalf("sprays must be the year's, oldest first: %+v", r.Sprays)
	}
	if got := r.Sprays[1].Places; len(got) != 1 || got[0] != "Gornji" {
		t.Errorf("a whole vineyard is named without varieties: %v", got)
	}
	if got := r.Sprays[2].Places[0]; got != "Gornji: Sremska zelenika" {
		t.Errorf("place = %q", got)
	}
	x := r.Sprays[2].Items[0]
	if x.Amount != "0,4 kg" || x.Dose != "2 kg" || x.Copper != "0,2" || x.CopperHa != "1" || x.PHI != "21" || x.Against != "Plamenjača" {
		t.Errorf("item = %+v", x)
	}
	if len(r.Years) != 4 || r.Years[0] != 2027 {
		t.Errorf("years = %v", r.Years)
	}
	if over := buildTest([]journal.Entry{cu(day(2026, 6, 8), 12, 0.2, sz)}, 2026); !over.Copper[0].Over || over.Copper[1].Over {
		t.Errorf("30 kg/ha must be over the limit: %+v", over.Copper)
	}
}

// Entries from before the library, without places and area, cover the whole holding.
func TestOrganicOldEntries(t *testing.T) {
	d := time.Date(2026, 4, 2, 0, 0, 0, 0, loc)
	r := buildTest([]journal.Entry{
		{Kind: journal.Protection, Start: d, Products: []journal.Product{{Name: "bakar", DoseHa: 0.5, CopperShare: 1}}},
		{Kind: journal.Fertilizing, Start: d, Products: []journal.Product{{Name: "stajnjak", DoseHa: 20000, NShare: 0.005}}},
		{Kind: journal.Fertilizing, Start: d, Places: []journal.Place{{Vineyard: 2, Variety: "Panonija"}}, Products: []journal.Product{
			{Name: "Pepeo", Category: journal.CatFertilizer, Unit: "kg", Amount: 30, KShare: 0.06}}},
		{Kind: journal.Mowing, Start: d},
	}, 2026)
	if len(r.Sprays) != 1 || len(r.Ferts) != 2 {
		t.Fatalf("sprays %d, fertilizings %d", len(r.Sprays), len(r.Ferts))
	}
	s := r.Sprays[0]
	if s.Area != "0,6" || len(s.Places) != 2 || s.Items[0].Name != "Bakarni preparat" || s.Items[0].Amount != "0,3 kg" || r.CopperKg != "0,3" {
		t.Errorf("old spraying = %+v, copper %s", s, r.CopperKg)
	}
	if x := r.Ferts[0].Items[0]; x.Name != "Stajnjak" || x.Amount != "12000 kg" || x.N != "100" {
		t.Errorf("old fertilizing = %+v", x)
	}
	if x := r.Ferts[1].Items[0]; x.Dose != "300 kg" || x.K != "18" { // 30 kg on 0.1 ha
		t.Errorf("dose must follow from the planted area: %+v", x)
	}
}

func TestOrganicReportPage(t *testing.T) {
	s, fs := setup(t)
	fs.vineyard = organicVineyard()
	fs.entries = []journal.Entry{{Kind: journal.Protection, Start: time.Date(2026, 6, 8, 0, 0, 0, 0, loc), AreaHa: 0.5, Note: "<b>pege</b>",
		Products: []journal.Product{{Name: "Bakarni kreč", Category: journal.CatDisease, Unit: "kg", Amount: 1, DoseHa: 2}}}}
	h := s.Handler()
	rec := do(t, h, "GET", "/api/report/organic", "")
	body := rec.Body.String()
	if rec.Code != 200 || !strings.HasPrefix(rec.Header().Get("Content-Type"), "text/html") {
		t.Fatalf("%d %s", rec.Code, rec.Header())
	}
	for _, w := range []string{"Izveštaj za organsku kontrolu, 2026.", "Čortanovci 1234/5", "Bakarni kreč", "&lt;b&gt;pege",
		"Donji: nije upisan broj katastarske parcele", "udeo bakra je 0 %", "nije upisana aktivna materija", "U dnevniku nema đubrenja za 2026"} {
		if !strings.Contains(body, w) {
			t.Errorf("missing %q", w)
		}
	}
	if strings.Contains(body, "organic.") {
		t.Error("untranslated key in the page")
	}
	if b := do(t, h, "GET", "/api/report/organic?year=2025&lang=en", "").Body.String(); !strings.Contains(b, "No sprayings in the journal for 2025.") || strings.Contains(b, "organic.") {
		t.Error("english 2025 page is wrong")
	}
	for _, y := range []string{"abc", "1990", "2050"} {
		if rec := do(t, h, "GET", "/api/report/organic?year="+y, ""); rec.Code != 400 {
			t.Errorf("year %s: %d", y, rec.Code)
		}
	}
}
