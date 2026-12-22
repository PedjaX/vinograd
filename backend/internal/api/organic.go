package api

import (
	"bytes"
	_ "embed"
	"errors"
	"html/template"
	"math"
	"net/http"
	"sort"
	"strconv"
	"strings"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/parcel"
	"vinograd/backend/internal/store"
)

// The yearly report for the organic control body: a page the browser prints or
// saves as PDF. It lists what Regulation (EU) 2018/848, Annex II, Part I
// (1.9.3 and 1.10.2) asks a grower to record: dates, products, active
// substances, amounts, parcels and the disease or pest.

//go:embed organic.html
var organicHTML string

// Parsed once with stand-in functions; every request binds its own language.
var organicTmpl = template.Must(template.New("organic").Funcs(template.FuncMap{
	"t": func(string, ...any) string { return "" },
}).Parse(organicHTML))

type organicReport struct {
	Lang     string
	Year     int
	Years    []int
	Name     string
	Printed  string
	Missing  []string // what to fill in before printing; not printed
	Parcels  []organicParcel
	Sprays   []organicEntry
	Ferts    []organicEntry
	Copper   []organicCopper
	CopperKg string // metallic copper used in the year, all vineyards
	Since    string // date of the first journal entry
	FromYear int    // first year of the copper window
	Limit    string
	Window   int
}

type organicParcel struct {
	Name, Cadastral, Varieties, Area, CadastralArea, Vines, Planted string
}

type organicEntry struct {
	Date, Area, Water, Note string
	Places                  []string // one line per vineyard
	Items                   []organicItem
}

type organicItem struct {
	Name, Active, Amount, Dose, Against, PHI, Copper, CopperHa, N, P, K string
}

type organicCopper struct {
	Place, Area, Year, Window string
	Over                      bool
}

// organicNumber writes v with at most digits decimals, with a decimal comma in Serbian.
func organicNumber(lang string, v float64, digits int) string {
	s := strconv.FormatFloat(v, 'f', digits, 64)
	if strings.Contains(s, ".") {
		s = strings.TrimRight(strings.TrimRight(s, "0"), ".")
	}
	if s == "-0" {
		s = "0"
	}
	if lang != "en" {
		s = strings.Replace(s, ".", ",", 1)
	}
	return s
}

// varietyArea is the planted area of one variety in a vineyard, ha.
func varietyArea(p store.ParcelDetail, variety string) float64 {
	if variety == "" && len(placesOf(p)) == 1 && placesOf(p)[0].Variety == "" {
		return parcelArea(p) / 10000
	}
	var m float64
	for _, r := range p.Rows {
		if strings.EqualFold(strings.TrimSpace(r.Variety), strings.TrimSpace(variety)) {
			m += rowLength(r, p.VineSpacingM)
		}
	}
	return m * p.RowSpacingM / 10000
}

// placesOf lists the varieties of a vineyard; one without varieties is one place.
func placesOf(p store.ParcelDetail) []journal.Place {
	var out []journal.Place
	add := func(name string) {
		pl := journal.Place{Vineyard: p.ID, Variety: strings.TrimSpace(name)}
		if pl.Variety == "" {
			return
		}
		for _, x := range out {
			if journal.SamePlace(x, pl) {
				return
			}
		}
		out = append(out, pl)
	}
	for _, v := range p.Varieties {
		add(v)
	}
	for _, r := range p.Rows {
		add(r.Variety)
	}
	if out == nil {
		out = []journal.Place{{Vineyard: p.ID}}
	}
	return out
}

// looksLikeCopper: the name or the active substance says copper.
func looksLikeCopper(p journal.Product) bool {
	s := strings.ToLower(p.Name + " " + p.ActiveSub)
	for _, w := range []string{"bakar", "bakr", "bordov", "copper", "bordeaux", "cupr"} {
		if strings.Contains(s, w) {
			return true
		}
	}
	return false
}

// buildOrganic puts the report together from the vineyards and the whole journal.
func buildOrganic(v store.Vineyard, es []journal.Entry, year int, now time.Time, loc *time.Location, lang string, T func(string, ...any) string) organicReport {
	num := func(x float64, digits int) string { return organicNumber(lang, x, digits) }
	date := func(t time.Time) string {
		if t = t.In(loc); lang == "en" {
			return t.Format("2 Jan 2006")
		}
		return t.Format("2. 1. 2006.")
	}
	yearOf := func(e journal.Entry) int { return e.Start.In(loc).Year() }

	r := organicReport{Lang: lang, Year: year, Name: v.Name, Printed: date(now), FromYear: year - parcel.CopperWindow + 1,
		Limit: num(parcel.CopperLimitKgHa, 0), Window: parcel.CopperWindow}

	es = append([]journal.Entry(nil), es...)
	sort.SliceStable(es, func(i, j int) bool { return es[i].Start.Before(es[j].Start) })
	if len(es) > 0 {
		r.Since = date(es[0].Start)
	}
	years := map[int]bool{now.In(loc).Year(): true, year: true}
	for _, e := range es {
		years[yearOf(e)] = true
	}
	for y := range years {
		r.Years = append(r.Years, y)
	}
	sort.Sort(sort.Reverse(sort.IntSlice(r.Years)))

	// Vineyards and their places.
	names := map[int64]string{}
	area := map[int64]map[string]float64{}
	var all []journal.Place
	for _, p := range v.Parcels {
		names[p.ID] = p.Name
		area[p.ID] = map[string]float64{}
		var vs, cs []string
		for _, pl := range placesOf(p) {
			all = append(all, pl)
			area[p.ID][strings.ToLower(pl.Variety)] = varietyArea(p, pl.Variety)
			if pl.Variety != "" {
				vs = append(vs, pl.Variety)
			}
		}
		for _, c := range p.Cadastral {
			if c.Number != "" {
				cs = append(cs, strings.TrimSpace(c.Municipality+" "+c.Number))
			}
		}
		if len(cs) == 0 {
			r.Missing = append(r.Missing, T("organic.missing.cadastral", "name", p.Name))
		}
		if parcelArea(p) == 0 {
			r.Missing = append(r.Missing, T("organic.missing.vineyard_area", "name", p.Name))
		}
		x := organicParcel{Name: p.Name, Cadastral: strings.Join(cs, ", "), Varieties: strings.Join(vs, ", ")}
		if a := parcelArea(p); a > 0 {
			x.Area = num(a/10000, 4)
		}
		if a := cadastralArea(p); a > 0 {
			x.CadastralArea = num(a/10000, 4)
		}
		if n := parcelVines(p); n > 0 {
			x.Vines = strconv.Itoa(n)
		}
		if p.PlantedYear != nil {
			x.Planted = strconv.Itoa(*p.PlantedYear)
		}
		r.Parcels = append(r.Parcels, x)
	}
	placeArea := func(pl journal.Place) float64 {
		return area[pl.Vineyard][strings.ToLower(strings.TrimSpace(pl.Variety))]
	}

	// Copper per place. A variety no longer in the vineyard keeps its row.
	copperPlaces := append([]journal.Place(nil), all...)
	inYear := make([]float64, len(all))
	inWindow := make([]float64, len(all))
	var copperKg float64

	for _, e := range es {
		y := yearOf(e)
		if y > year || y < r.FromYear || e.Kind != journal.Protection && e.Kind != journal.Fertilizing {
			continue
		}
		places := e.Places
		if len(places) == 0 {
			places = all
		}
		ha := e.AreaHa
		if ha <= 0 {
			ha = 0
			for _, pl := range places {
				ha += placeArea(pl)
			}
		}
		out := organicEntry{Date: date(e.Start), Note: e.Note, Places: placeLines(places, all, v, T)}
		if ha > 0 {
			out.Area = num(ha, 4)
		}
		if e.WaterL > 0 {
			out.Water = num(e.WaterL, 1)
		}
		for _, p := range e.Products {
			amount, dose := p.Amount, p.DoseHa
			if dose == 0 && ha > 0 {
				dose = amount / ha
			}
			if amount == 0 {
				amount = dose * ha
			}
			cu := dose * p.CopperShare
			if cu > 0 {
				for _, pl := range places {
					i := indexPlace(copperPlaces, pl)
					if i < 0 {
						i = len(copperPlaces)
						copperPlaces, inYear, inWindow = append(copperPlaces, pl), append(inYear, 0), append(inWindow, 0)
					}
					inWindow[i] += cu
					if y == year {
						inYear[i] += cu
					}
				}
			}
			if y != year {
				continue
			}
			unit := p.Unit
			if unit == "" {
				unit = "kg"
			}
			it := organicItem{Name: p.Name, Active: p.ActiveSub}
			if p.Category == "" { // logged before the library: the name is a code
				it.Name, it.Active = oldProduct(p.Name, T)
			}
			if amount > 0 {
				it.Amount = num(amount, 3) + " " + unit
			}
			if dose > 0 {
				digits := 2
				if dose >= 1000 {
					digits = 0
				}
				it.Dose = num(dose, digits) + " " + unit
			}
			if p.PHIDays > 0 {
				it.PHI = strconv.Itoa(p.PHIDays)
			}
			if p.CopperShare > 0 {
				copperKg += amount * p.CopperShare
				it.CopperHa = num(cu, 3)
				if amount > 0 {
					it.Copper = num(amount*p.CopperShare, 3)
				}
			}
			var against []string
			for _, t := range p.Targets {
				against = append(against, T("disease."+t))
			}
			if len(against) == 0 && e.Target != "" {
				if against = []string{e.Target}; journal.ValidTarget(e.Target) {
					against[0] = T("disease." + e.Target)
				}
			}
			it.Against = strings.Join(against, ", ")
			nutrient := func(share float64) string {
				if share <= 0 || dose <= 0 {
					return ""
				}
				return num(dose*share, 1)
			}
			it.N, it.P, it.K = nutrient(p.NShare), nutrient(p.PShare), nutrient(p.KShare)
			out.Items = append(out.Items, it)

			miss := func(key string) {
				r.Missing = append(r.Missing, T(key, "date", out.Date, "name", it.Name))
			}
			protects := p.Category == journal.CatDisease || p.Category == journal.CatPest
			if e.Kind == journal.Protection && protects && it.Active == "" {
				miss("organic.missing.active")
			}
			if e.Kind == journal.Protection && protects && it.Against == "" {
				miss("organic.missing.target")
			}
			if p.CopperShare == 0 && looksLikeCopper(p) {
				miss("organic.missing.copper")
			}
			if amount == 0 {
				miss("organic.missing.amount")
			}
		}
		if y != year {
			continue
		}
		if len(out.Items) == 0 { // a fertilizing with only a note
			out.Items = []organicItem{{}}
			r.Missing = append(r.Missing, T("organic.missing.product", "date", out.Date))
		}
		if e.Kind == journal.Protection {
			r.Sprays = append(r.Sprays, out)
		} else {
			r.Ferts = append(r.Ferts, out)
		}
	}
	r.CopperKg = num(copperKg, 3)
	for i, pl := range copperPlaces {
		c := organicCopper{Place: placeName(pl, names, T), Year: num(inYear[i], 2), Window: num(inWindow[i], 2),
			Over: math.Round(inWindow[i]*100)/100 > parcel.CopperLimitKgHa}
		if a := placeArea(pl); a > 0 {
			c.Area = num(a, 4)
		}
		r.Copper = append(r.Copper, c)
	}
	return r
}

func indexPlace(ps []journal.Place, p journal.Place) int {
	for i, x := range ps {
		if journal.SamePlace(x, p) {
			return i
		}
	}
	return -1
}

func placeName(p journal.Place, names map[int64]string, T func(string, ...any) string) string {
	n := names[p.Vineyard]
	if n == "" {
		n = T("organic.vineyard_gone")
	}
	if p.Variety != "" {
		n += ", " + p.Variety
	}
	return n
}

// placeLines names the places of an entry, one line per vineyard. A vineyard
// done whole is named without its varieties.
func placeLines(places, all []journal.Place, v store.Vineyard, T func(string, ...any) string) []string {
	var out []string
	known := map[int64]bool{}
	for _, p := range v.Parcels {
		known[p.ID] = true
		var here []string
		n, total := 0, 0
		for _, pl := range places {
			if pl.Vineyard == p.ID {
				n++
				if pl.Variety != "" {
					here = append(here, pl.Variety)
				}
			}
		}
		for _, pl := range all {
			if pl.Vineyard == p.ID {
				total++
			}
		}
		switch {
		case n == 0:
		case n >= total && total > 1 || len(here) == 0:
			out = append(out, p.Name)
		default:
			out = append(out, p.Name+": "+strings.Join(here, ", "))
		}
	}
	for _, pl := range places {
		if !known[pl.Vineyard] {
			out = append(out, placeName(pl, nil, T))
		}
	}
	return out
}

// oldProduct names a product logged by its code, before the library existed.
func oldProduct(code string, T func(string, ...any) string) (name, active string) {
	switch code {
	case "bakar":
		return T("organic.old.bakar"), T("organic.old.cu")
	case "sumpor":
		return T("organic.old.sumpor"), T("organic.old.s")
	case "bakar_sumpor":
		return T("organic.old.bakar_sumpor"), T("organic.old.cu_s")
	case "stajnjak", "kompost", "kokosije_pelet", "glistenjak", "drugo", "drugo_djubrivo":
		return T("organic.old." + code), ""
	}
	return code, ""
}

// organicReport serves GET /api/report/organic?year=2026&lang=sr-Latn.
func (s *Server) organicReport(w http.ResponseWriter, r *http.Request) {
	now := s.now()
	year := now.In(s.Loc).Year()
	if q := r.URL.Query().Get("year"); q != "" {
		y, err := strconv.Atoi(q)
		if err != nil || y < 2000 || y > year+1 {
			badRequest(w, errors.New("report: year out of range"))
			return
		}
		year = y
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	v, err := s.DB.Vineyard(r.Context(), p.VineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	es, err := s.DB.Journal(r.Context(), p.ID)
	if err != nil {
		s.fail(w, err)
		return
	}
	lang := s.Catalog.Match(r.URL.Query().Get("lang"))
	T := func(key string, kv ...any) string { return s.Catalog.T(lang, i18n.M(key, kv...)) }
	tmpl, err := organicTmpl.Clone()
	if err != nil {
		s.fail(w, err)
		return
	}
	var b bytes.Buffer
	if err := tmpl.Funcs(template.FuncMap{"t": T}).Execute(&b, buildOrganic(v, es, year, now, s.Loc, lang, T)); err != nil {
		s.fail(w, err)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.Write(b.Bytes())
}
