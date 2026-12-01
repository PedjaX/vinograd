package i18n

import "testing"

func TestRenderAndFallback(t *testing.T) {
	c := MustLoad()
	m := M("protection.washed_off", "rain_mm", 31.5)
	if got := c.T("sr-Latn", m); got != "Zaštitu je sprala kiša: od tretmana je palo 31.5 mm." {
		t.Fatalf("sr: %q", got)
	}
	if got := c.T("en", m); got != "Protection washed off by rain: 31.5 mm since treatment." {
		t.Fatalf("en: %q", got)
	}
	if got := c.T("de", m); got != c.T(Default, m) {
		t.Fatalf("unknown language must fall back to default, got %q", got)
	}
	if got := c.T("en", M("no.such.key")); got != "no.such.key" {
		t.Fatalf("missing key: %q", got)
	}
	if got := c.T("en", M("risk.powdery_mildew.index")); got != "Powdery mildew risk index is {index}." {
		t.Fatalf("missing param must stay visible: %q", got)
	}
}

func TestMatch(t *testing.T) {
	c := MustLoad()
	cases := map[string]string{
		"":                      Default,
		"sr":                    Default,
		"sr-RS":                 Default,
		"en-GB,en;q=0.8":        "en",
		"de-DE,en;q=0.5":        "en",
		"fr, de":                Default,
		"en;q=0, sr-Latn;q=0.5": Default,
	}
	for in, want := range cases {
		if got := c.Match(in); got != want {
			t.Errorf("Match(%q) = %q, want %q", in, got, want)
		}
	}
	if l := c.Languages(); l[0] != Default {
		t.Fatalf("default must be first: %v", l)
	}
}

func TestAllCatalogsComplete(t *testing.T) {
	c := MustLoad()
	for lang, keys := range c.MissingKeys() {
		if len(keys) > 0 {
			t.Errorf("%s is missing %d keys: %v", lang, len(keys), keys)
		}
	}
}
