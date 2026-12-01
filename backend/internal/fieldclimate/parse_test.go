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
	if _, err := ParseData([]byte(`{"dates":["2026-05-10 08:00:00"],"data":[{"code":1,"ch":1,"values":{"avg":[1,2]}}]}`), nil); err == nil {
		t.Fatal("expected length error")
	}
}
