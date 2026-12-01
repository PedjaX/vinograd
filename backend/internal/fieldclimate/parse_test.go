package fieldclimate

import (
	"testing"
	"time"
)

const sample = `{
 "dates": ["2026-05-10 08:00:00", "2026-05-10 08:15:00", "2026-05-10 08:30:00"],
 "data": [
  {"name": "HC Air temperature", "code": 506, "ch": 1, "unit": "°C",
   "values": {"avg": [14.2, 14.6, null], "max": [14.5, 15.0, 15.4], "min": [13.9, 14.3, 14.9]}},
  {"name": "Precipitation", "code": 6, "ch": 5, "unit": "mm", "values": {"sum": [0, 0.2, 1.4]}},
  {"name": "Leaf Wetness", "code": 4, "ch": 6, "unit": "min", "values": {"time": [0, 15, 15]}}
 ]
}`

func TestParseData(t *testing.T) {
	rs, err := ParseData([]byte(sample), nil)
	if err != nil {
		t.Fatal(err)
	}
	// 3 temp aggs × 3 dates − 1 null + 3 rain + 3 wetness = 14
	if len(rs) != 14 {
		t.Fatalf("got %d readings", len(rs))
	}
	var rain float64
	for _, r := range rs {
		if r.Code == 6 && r.Agg == "sum" {
			rain += r.Value
		}
	}
	if rain < 1.5999 || rain > 1.6001 {
		t.Fatalf("rain sum = %v", rain)
	}
	if !rs[0].TS.Equal(time.Date(2026, 5, 10, 8, 0, 0, 0, time.UTC)) {
		t.Fatalf("first ts = %v", rs[0].TS)
	}
}

func TestParseDataLocation(t *testing.T) {
	bg, _ := time.LoadLocation("Europe/Belgrade")
	rs, err := ParseData([]byte(sample), bg)
	if err != nil {
		t.Fatal(err)
	}
	if got := rs[0].TS.UTC(); !got.Equal(time.Date(2026, 5, 10, 6, 0, 0, 0, time.UTC)) {
		t.Fatalf("local 08:00 in summer must be 06:00 UTC, got %v", got)
	}
}

func TestParseDataErrors(t *testing.T) {
	if _, err := ParseData([]byte(`{"dates":["bad"],"data":[]}`), nil); err == nil {
		t.Fatal("expected date error")
	}
	if _, err := ParseData([]byte(`not json`), nil); err == nil {
		t.Fatal("expected decode error")
	}
}

// Real FieldClimate responses mix types: "unit": false, codes as strings,
// booleans or text inside value arrays, aggregates that are not arrays.
const messy = `{
 "dates": ["2026-11-30 10:00:00", "2026-11-30 10:15:00"],
 "data": [
  {"name": "Solar Panel", "code": "30", "ch": 1, "unit": false, "values": {"last": [12.9, "13.1"]}},
  {"name": "Battery", "code": 7, "ch": 2, "unit": null, "values": {"last": [true, 6512]}},
  {"name": 5, "code": 600, "ch": 3, "unit": "%", "values": {"avg": [81, null], "info": {"x": 1}, "max": [1, 2, 3]}},
  {"name": "ET0", "values": {"result": [null, 1.8]}},
  {"values": {"avg": [1, 2]}},
  "not an object"
 ]
}`

func TestParseDataTolerant(t *testing.T) {
	rs, skipped, err := ParseDataReport([]byte(messy), nil)
	if err != nil {
		t.Fatal(err)
	}
	if len(skipped) != 2 || skipped[0].Reason != "no name and no numeric code/ch" {
		t.Fatalf("skipped = %+v", skipped)
	}
	// solar 2 + battery 1 + humidity avg 1 + ET0 1 = 5
	if len(rs) != 5 {
		t.Fatalf("got %d readings: %+v", len(rs), rs)
	}
	for _, r := range rs {
		if r.Code == 30 && r.Unit != "" {
			t.Fatalf("bool unit must become empty, got %q", r.Unit)
		}
		if r.Name == "ET0" && (!r.Derived || r.Value != 1.8 || r.Agg != "result") {
			t.Fatalf("ET0 reading = %+v", r)
		}
		if r.Code == 600 && r.Name != "5" {
			t.Fatalf("numeric name = %q", r.Name)
		}
	}
}
