package fieldclimate

import (
	"encoding/json"
	"fmt"
	"sort"
	"strings"
	"time"
)

// Reading is one value of one aggregate of one sensor channel at one time.
type Reading struct {
	Code  int
	Ch    int
	Name  string
	Unit  string
	Agg   string // avg, min, max, sum, last, time ...
	TS    time.Time
	Value float64
}

// dataResponse is FieldClimate's default ("optimized") data format:
// one list of dates and, per sensor, value arrays aligned with it.
type dataResponse struct {
	Dates []string `json:"dates"`
	Data  []struct {
		Name   string                `json:"name"`
		Code   int                   `json:"code"`
		Ch     int                   `json:"ch"`
		Unit   string                `json:"unit"`
		Values map[string][]*float64 `json:"values"`
	} `json:"data"`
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

// ParseData turns a /data response into readings. Missing values (null) are
// skipped. loc is the time zone of the dates in the response (nil = UTC).
func ParseData(raw []byte, loc *time.Location) ([]Reading, error) {
	if loc == nil {
		loc = time.UTC
	}
	var r dataResponse
	if err := json.Unmarshal(raw, &r); err != nil {
		return nil, fmt.Errorf("fieldclimate: decode data: %w", err)
	}
	dates := make([]time.Time, len(r.Dates))
	for i, d := range r.Dates {
		t, err := parseDate(d, loc)
		if err != nil {
			return nil, err
		}
		dates[i] = t
	}
	var out []Reading
	for _, s := range r.Data {
		aggs := make([]string, 0, len(s.Values))
		for a := range s.Values {
			aggs = append(aggs, a)
		}
		sort.Strings(aggs)
		for _, a := range aggs {
			vals := s.Values[a]
			if len(vals) > len(dates) {
				return nil, fmt.Errorf("fieldclimate: sensor %d:%d %s has %d values for %d dates", s.Code, s.Ch, a, len(vals), len(dates))
			}
			for i, v := range vals {
				if v == nil {
					continue
				}
				out = append(out, Reading{Code: s.Code, Ch: s.Ch, Name: s.Name, Unit: s.Unit, Agg: a, TS: dates[i], Value: *v})
			}
		}
	}
	return out, nil
}
