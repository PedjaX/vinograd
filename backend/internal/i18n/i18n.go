// Package i18n translates every text the server sends: labels, warnings,
// advice and recommendations. Domain code never returns finished sentences;
// it returns a Message (a key plus parameters) and the API layer renders it
// in the viewer's language.
//
// Catalogs are JSON files in locales/, one per language tag, embedded in the
// binary. The default language is Serbian in Latin script ("sr-Latn"). A key
// missing in a catalog falls back to the default catalog, then to the key itself.
//
// Placeholders use {name}: "Pala je {rain_mm} mm kiše".
package i18n

import (
	"embed"
	"encoding/json"
	"fmt"
	"path"
	"sort"
	"strconv"
	"strings"
)

// Default is the language used when nothing else matches.
const Default = "sr-Latn"

//go:embed locales/*.json
var files embed.FS

// Message is a translatable text: a stable key and named parameters.
type Message struct {
	Key    string         `json:"key"`
	Params map[string]any `json:"params,omitempty"`
}

// M builds a Message from a key and alternating name/value pairs.
func M(key string, kv ...any) Message {
	m := Message{Key: key}
	if len(kv) > 0 {
		m.Params = make(map[string]any, len(kv)/2)
		for i := 0; i+1 < len(kv); i += 2 {
			m.Params[fmt.Sprint(kv[i])] = kv[i+1]
		}
	}
	return m
}

// Catalogs holds all loaded languages.
type Catalogs struct {
	byLang map[string]map[string]string
}

// Load reads the embedded catalogs.
func Load() (*Catalogs, error) {
	entries, err := files.ReadDir("locales")
	if err != nil {
		return nil, err
	}
	c := &Catalogs{byLang: map[string]map[string]string{}}
	for _, e := range entries {
		b, err := files.ReadFile(path.Join("locales", e.Name()))
		if err != nil {
			return nil, err
		}
		m := map[string]string{}
		if err := json.Unmarshal(b, &m); err != nil {
			return nil, fmt.Errorf("i18n: %s: %w", e.Name(), err)
		}
		c.byLang[strings.TrimSuffix(e.Name(), ".json")] = m
	}
	if _, ok := c.byLang[Default]; !ok {
		return nil, fmt.Errorf("i18n: default catalog %s.json is missing", Default)
	}
	return c, nil
}

// MustLoad is Load for program start-up.
func MustLoad() *Catalogs {
	c, err := Load()
	if err != nil {
		panic(err)
	}
	return c
}

// Languages lists available language tags, default first.
func (c *Catalogs) Languages() []string {
	out := []string{Default}
	var rest []string
	for l := range c.byLang {
		if l != Default {
			rest = append(rest, l)
		}
	}
	sort.Strings(rest)
	return append(out, rest...)
}

// Match picks the best available language for an Accept-Language header or a
// user preference such as "en-GB,en;q=0.8,sr;q=0.5". Plain "sr" and "sr-RS"
// map to the Latin catalog; "sr-Cyrl" only matches if a Cyrillic catalog exists.
func (c *Catalogs) Match(pref string) string {
	type cand struct {
		tag string
		q   float64
	}
	var cands []cand
	for _, part := range strings.Split(pref, ",") {
		fields := strings.Split(strings.TrimSpace(part), ";")
		tag := strings.TrimSpace(fields[0])
		if tag == "" || tag == "*" {
			continue
		}
		q := 1.0
		for _, f := range fields[1:] {
			if v, ok := strings.CutPrefix(strings.TrimSpace(f), "q="); ok {
				if p, err := strconv.ParseFloat(v, 64); err == nil {
					q = p
				}
			}
		}
		cands = append(cands, cand{tag, q})
	}
	sort.SliceStable(cands, func(i, j int) bool { return cands[i].q > cands[j].q })
	for _, cd := range cands {
		if cd.q <= 0 {
			continue
		}
		if l := c.lookupTag(cd.tag); l != "" {
			return l
		}
	}
	return Default
}

func (c *Catalogs) lookupTag(tag string) string {
	lower := strings.ToLower(tag)
	for l := range c.byLang {
		if strings.ToLower(l) == lower {
			return l
		}
	}
	base, _, _ := strings.Cut(lower, "-")
	if base == "sr" && !strings.Contains(lower, "cyrl") {
		return Default
	}
	for l := range c.byLang {
		if b, _, _ := strings.Cut(strings.ToLower(l), "-"); b == base {
			return l
		}
	}
	return ""
}

// T renders a message in a language.
func (c *Catalogs) T(lang string, m Message) string {
	tmpl, ok := c.byLang[lang][m.Key]
	if !ok {
		tmpl, ok = c.byLang[Default][m.Key]
	}
	if !ok {
		tmpl = m.Key
	}
	return interpolate(tmpl, m.Params)
}

func interpolate(tmpl string, params map[string]any) string {
	if len(params) == 0 || !strings.Contains(tmpl, "{") {
		return tmpl
	}
	var b strings.Builder
	for {
		i := strings.IndexByte(tmpl, '{')
		if i < 0 {
			b.WriteString(tmpl)
			return b.String()
		}
		j := strings.IndexByte(tmpl[i:], '}')
		if j < 0 {
			b.WriteString(tmpl)
			return b.String()
		}
		name := tmpl[i+1 : i+j]
		b.WriteString(tmpl[:i])
		if v, ok := params[name]; ok {
			b.WriteString(format(v))
		} else {
			b.WriteString(tmpl[i : i+j+1])
		}
		tmpl = tmpl[i+j+1:]
	}
}

func format(v any) string {
	switch x := v.(type) {
	case float64:
		return strconv.FormatFloat(x, 'f', -1, 64)
	case float32:
		return strconv.FormatFloat(float64(x), 'f', -1, 32)
	default:
		return fmt.Sprint(v)
	}
}

// MissingKeys reports, per language, the keys present in the default catalog
// but not translated. Used by tests and by translators.
func (c *Catalogs) MissingKeys() map[string][]string {
	out := map[string][]string{}
	for l, m := range c.byLang {
		if l == Default {
			continue
		}
		for k := range c.byLang[Default] {
			if _, ok := m[k]; !ok {
				out[l] = append(out[l], k)
			}
		}
		sort.Strings(out[l])
	}
	return out
}

// Keys returns all keys of the default catalog.
func (c *Catalogs) Keys() []string {
	var ks []string
	for k := range c.byLang[Default] {
		ks = append(ks, k)
	}
	sort.Strings(ks)
	return ks
}
