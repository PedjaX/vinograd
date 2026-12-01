package fieldclimate

import (
	"encoding/json"
	"fmt"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Reading is one value of one aggregate of one sensor channel at one time.
type Reading struct {
	// Derived is set for values FieldClimate calculates itself (e.g. "ET0")
	// that come without a sensor code and channel; Code and Ch are then 0.
	Derived bool
	Code    int
	Ch      int
	Name    string
	Unit    string
	Agg     string // avg, min, max, sum, last, time ...
	TS      time.Time
	Value   float64
}

// dataResponse is FieldClimate's default ("optimized") data format:
// one list of dates and, per sensor, value arrays aligned with it.
// Sensor entries are decoded loosely, field by field: real responses carry
// odd types (e.g. "unit": false), and one strange sensor must not stop the import.
type dataResponse struct {
	Dates []string          `json:"dates"`
	Data  []json.RawMessage `json:"data"`
}

type sensorEntry struct {
	Name   json.RawMessage            `json:"name"`
	Code   json.RawMessage            `json:"code"`
	Ch     json.RawMessage            `json:"ch"`
	Unit   json.RawMessage            `json:"unit"`
	Values map[string]json.RawMessage `json:"values"`
}

// isNull reports a JSON null (which json.Unmarshal silently accepts into any type).
func isNull(raw json.RawMessage) bool {
	t := strings.TrimSpace(string(raw))
	return t == "" || t == "null"
}

// looseString returns a JSON string's value, a number as text, and "" for anything else.
func looseString(raw json.RawMessage) string {
	var s string
	if json.Unmarshal(raw, &s) == nil {
		return s
	}
	var f float64
	if json.Unmarshal(raw, &f) == nil {
		return strconv.FormatFloat(f, 'f', -1, 64)
	}
	return ""
}

// looseInt reads a number or a numeric string; ok is false otherwise.
func looseInt(raw json.RawMessage) (int, bool) {
	if isNull(raw) {
		return 0, false
	}
	var f float64
	if json.Unmarshal(raw, &f) == nil {
		return int(f), true
	}
	var s string
	if json.Unmarshal(raw, &s) == nil {
		if n, err := strconv.Atoi(strings.TrimSpace(s)); err == nil {
			return n, true
		}
	}
	return 0, false
}

// looseValues reads a value array; null, booleans and non-numeric strings become nil.
func looseValues(raw json.RawMessage) ([]*float64, bool) {
	var items []json.RawMessage
	if json.Unmarshal(raw, &items) != nil {
		return nil, false
	}
	out := make([]*float64, len(items))
	for i, it := range items {
		if isNull(it) {
			continue
		}
		var f float64
		if json.Unmarshal(it, &f) == nil {
			out[i] = &f
			continue
		}
		var s string
		if json.Unmarshal(it, &s) == nil {
			if v, err := strconv.ParseFloat(strings.TrimSpace(s), 64); err == nil {
				out[i] = &v
			}
		}
	}
	return out, true
}

// dateLayouts are tried in order. FieldClimate returns "2006-01-02 15:04:05".
// TODO: confirm on real station data whether these times are UTC or station
// local time; until then they are read as UTC (see ParseData's loc argument).
var dateLayouts = []string{"2006-01-02 15:04:05", time.RFC3339, "2006-01-02T15:04:05"}

func parseDate(s string, loc *time.Location) (time.Time, error) {
	for _, l := range dateLayouts {
		if t, err := time.ParseInLocation(l, strings.TrimSpace(s), loc); err == nil {
			return t, nil
		}
	}
	return time.Time{}, fmt.Errorf("fieldclimate: unknown date format %q", s)
}

// ParseData turns a /data response into readings. Missing or non-numeric
// values are skipped, and so are sensor entries that cannot be read at all;
// their number is returned in skipped. loc is the time zone of the dates in the
// response (nil = UTC).
func ParseData(raw []byte, loc *time.Location) ([]Reading, error) {
	rs, _, err := ParseDataReport(raw, loc)
	return rs, err
}

// Skipped describes a sensor entry that could not be read.
type Skipped struct {
	Name, Code, Ch string
	Reason         string
}

func describe(raw json.RawMessage, reason string) Skipped {
	var e sensorEntry
	_ = json.Unmarshal(raw, &e)
	return Skipped{Name: looseString(e.Name), Code: strings.TrimSpace(string(e.Code)), Ch: strings.TrimSpace(string(e.Ch)), Reason: reason}
}

// ParseDataReport is ParseData that also reports which sensor entries were skipped.
func ParseDataReport(raw []byte, loc *time.Location) (out []Reading, skipped []Skipped, err error) {
	if loc == nil {
		loc = time.UTC
	}
	var r dataResponse
	if err := json.Unmarshal(raw, &r); err != nil {
		return nil, nil, fmt.Errorf("fieldclimate: decode data: %w", err)
	}
	dates := make([]time.Time, len(r.Dates))
	for i, d := range r.Dates {
		t, err := parseDate(d, loc)
		if err != nil {
			return nil, nil, err
		}
		dates[i] = t
	}
	for _, rawEntry := range r.Data {
		var e sensorEntry
		if json.Unmarshal(rawEntry, &e) != nil {
			skipped = append(skipped, describe(rawEntry, "not an object"))
			continue
		}
		code, ok1 := looseInt(e.Code)
		ch, ok2 := looseInt(e.Ch)
		name, unit := looseString(e.Name), looseString(e.Unit)
		derived := false
		if !ok1 || !ok2 {
			if strings.TrimSpace(name) == "" {
				skipped = append(skipped, describe(rawEntry, "no name and no numeric code/ch"))
				continue
			}
			derived, code, ch = true, 0, 0
		}
		if len(e.Values) == 0 {
			skipped = append(skipped, describe(rawEntry, "no values"))
			continue
		}
		aggs := make([]string, 0, len(e.Values))
		for a := range e.Values {
			aggs = append(aggs, a)
		}
		sort.Strings(aggs)
		for _, a := range aggs {
			vals, ok := looseValues(e.Values[a])
			if !ok || len(vals) > len(dates) {
				// Not a value series aligned with the dates: ignore this aggregate.
				continue
			}
			for i, v := range vals {
				if v == nil {
					continue
				}
				out = append(out, Reading{Derived: derived, Code: code, Ch: ch, Name: name, Unit: unit, Agg: a, TS: dates[i], Value: *v})
			}
		}
	}
	return out, skipped, nil
}
