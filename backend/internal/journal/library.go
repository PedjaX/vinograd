package journal

import (
	"errors"
	"strings"
)

// Category groups the preparations in the user's library. Everything a grower
// puts into the sprayer tank is logged in one protection entry (a "prskanje"),
// whatever its category: tank mixes of copper, algae and nettle are common.
type Category string

const (
	CatDisease   Category = "bolesti"   // zaštita od bolesti: bakar, sumpor, bikarbonat, biološki
	CatPest      Category = "stetocine" // zaštita od štetočina: Bacillus thuringiensis, ulja
	CatFoliar    Category = "prihrana"  // folijarna prihrana i biostimulatori: alge, aminokiseline
	CatHomemade  Category = "domaci"    // domaći biljni preparati: kopriva, rastavić (preslica)
	CatOtherPrep Category = "ostalo"    // okvašivači i sve ostalo
)

// AllCategories in the order the app shows them.
var AllCategories = []Category{CatDisease, CatPest, CatFoliar, CatHomemade, CatOtherPrep}

// Diseases a preparation may be counted as protection against (models.Disease* codes).
var AllTargets = []string{"downy_mildew", "powdery_mildew", "grey_mould"}

// LibraryProduct is one preparation in the user's library. The numbers are
// suggestions the entry form starts from; the grower checks them on the label.
type LibraryProduct struct {
	ID               int64    `json:"id"`
	Code             string   `json:"code,omitempty"` // advice product code (bakar, sumpor, …) for built-in entries
	Name             string   `json:"name"`
	Category         Category `json:"category"`
	Unit             string   `json:"unit"` // kg or L
	ActiveSubstance  string   `json:"active_substance"`
	CopperPct        float64  `json:"copper_pct"`        // metallic copper, % of the product
	NPct             float64  `json:"n_pct"`             // nitrogen, % of the product
	DoseHa           float64  `json:"dose_ha"`           // usual dose per hectare (kg or L), 0 = not given
	ConcentrationPct float64  `json:"concentration_pct"` // usual concentration in the tank, %, 0 = not given
	PHIDays          int      `json:"phi_days"`          // karenca
	Targets          []string `json:"targets"`           // diseases it counts as protection against
	Recipe           string   `json:"recipe"`            // how to make it (homemade) or any note
}

// Validate checks a library entry before it is saved and normalises it.
func (p *LibraryProduct) Validate() error {
	p.Name = strings.TrimSpace(p.Name)
	switch {
	case p.Name == "" || len(p.Name) > 80:
		return errors.New("product: name is required (at most 80 characters)")
	case !ValidCategory(p.Category):
		return errors.New("product: unknown category")
	case p.Unit != "kg" && p.Unit != "L":
		return errors.New("product: unit must be kg or L")
	case p.CopperPct < 0 || p.CopperPct > 100 || p.NPct < 0 || p.NPct > 100 || p.ConcentrationPct < 0 || p.ConcentrationPct > 100:
		return errors.New("product: percentages must be between 0 and 100")
	case p.DoseHa < 0 || p.DoseHa > 10000 || p.PHIDays < 0 || p.PHIDays > 365:
		return errors.New("product: invalid dose or pre-harvest interval")
	case len(p.Recipe) > 4000 || len(p.ActiveSubstance) > 200:
		return errors.New("product: text too long")
	}
	var ts []string
	for _, t := range p.Targets {
		if !ValidTarget(t) {
			return errors.New("product: unknown target disease")
		}
		ts = append(ts, t)
	}
	if ts == nil {
		ts = []string{}
	}
	p.Targets = ts
	return nil
}

// ValidCategory reports whether c is a known category.
func ValidCategory(c Category) bool {
	for _, x := range AllCategories {
		if x == c {
			return true
		}
	}
	return false
}

// ValidTarget reports whether t is a disease a product can protect against.
func ValidTarget(t string) bool {
	for _, x := range AllTargets {
		if x == t {
			return true
		}
	}
	return false
}

// DefaultLibrary is what a new user starts with: generic preparations allowed
// in organic production (EU 2021/1165, Annex I, and basic substances). Copper
// content and doses are typical values; the user corrects them from the label
// of the product they actually buy.
var DefaultLibrary = []LibraryProduct{
	{Code: "bakar", Name: "Bakar-hidroksid", Category: CatDisease, Unit: "kg", ActiveSubstance: "bakar-hidroksid", CopperPct: 50, DoseHa: 1.5, PHIDays: 21,
		Targets: []string{"downy_mildew"}, Recipe: "Proverite udeo bakra (Cu) na etiketi: od njega se računa bakar po hektaru."},
	{Name: "Bakar-oksihlorid", Category: CatDisease, Unit: "kg", ActiveSubstance: "bakar-oksihlorid", CopperPct: 50, DoseHa: 1.5, PHIDays: 21,
		Targets: []string{"downy_mildew"}, Recipe: "Proverite udeo bakra (Cu) na etiketi."},
	{Name: "Bordovska čorba", Category: CatDisease, Unit: "kg", ActiveSubstance: "bakar-sulfat i kreč", CopperPct: 20, DoseHa: 4, PHIDays: 21,
		Targets: []string{"downy_mildew"}, Recipe: "Gotova bordovska čorba ima oko 20 % bakra; proverite etiketu."},
	{Code: "sumpor", Name: "Sumpor (kvašljivi)", Category: CatDisease, Unit: "kg", ActiveSubstance: "sumpor", ConcentrationPct: 0.4, PHIDays: 5,
		Targets: []string{"powdery_mildew"}, Recipe: "Ne prskati iznad 30 °C (ožegotine na lišću). Primer: 1 kg na 250 L vode."},
	{Code: "kalijum_bikarbonat", Name: "Kalijum-bikarbonat", Category: CatDisease, Unit: "kg", ActiveSubstance: "kalijum-hidrogenkarbonat", DoseHa: 3, PHIDays: 1,
		Targets: []string{"powdery_mildew", "grey_mould"}, Recipe: "Zamena za sumpor po vrućini."},
	{Code: "bioloski_botritis", Name: "Biološki preparat protiv sive truleži", Category: CatDisease, Unit: "kg", ActiveSubstance: "Bacillus / Aureobasidium pullulans",
		Targets: []string{"grey_mould"}, Recipe: "Dozu upišite sa etikete preparata koji koristite."},
	{Code: "cos_oga", Name: "COS-OGA", Category: CatDisease, Unit: "L", ActiveSubstance: "COS-OGA", DoseHa: 2, PHIDays: 0,
		Targets: []string{"downy_mildew", "powdery_mildew"}, Recipe: "Podstiče odbranu biljke; deluje preventivno."},
	{Name: "Bacillus thuringiensis", Category: CatPest, Unit: "kg", ActiveSubstance: "Bacillus thuringiensis", DoseHa: 1,
		Targets: []string{}, Recipe: "Protiv grožđanih moljaca, kada se pojave gusenice (pratite feromonske klopke)."},
	{Name: "Ekstrakt morskih algi", Category: CatFoliar, Unit: "L", ActiveSubstance: "alge (Ascophyllum nodosum)", DoseHa: 2,
		Targets: []string{}, Recipe: "Folijarna prihrana i biostimulator; može u isti rezervoar sa bakrom i sumporom."},
	{Name: "Aminokiseline (biljnog porekla)", Category: CatFoliar, Unit: "L", ActiveSubstance: "aminokiseline", DoseHa: 2,
		Targets: []string{}, Recipe: "Upišite udeo azota (N) sa etikete, da se računa u prihranu."},
	{Name: "Rastavić (preslica), čaj", Category: CatHomemade, Unit: "L", ActiveSubstance: "Equisetum arvense", ConcentrationPct: 20,
		Targets: []string{}, Recipe: "Primer: 150 g suve (ili 1 kg sveže) preslice potopiti u 10 L vode 24 sata, kuvati 30 minuta, ohladiti i procediti. Prskati razblaženo 1 : 5. Jača otpornost lista; ne zamenjuje bakar i sumpor kod velikog rizika."},
	{Name: "Kopriva, macerat", Category: CatHomemade, Unit: "L", ActiveSubstance: "Urtica dioica", NPct: 0.1, ConcentrationPct: 5,
		Targets: []string{}, Recipe: "Primer: 1 kg sveže koprive (bez semena) na 10 L kišnice, 1 do 2 nedelje uz svakodnevno mešanje, dok ne prestane da peni. Procediti; na list prskati razblaženo 1 : 20."},
}
