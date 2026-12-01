package models

import (
	"math"
	"sort"
	"time"
)

// Hour is one hour of station (or forecast) data. NaN means "not measured".
type Hour struct {
	TS         time.Time // start of the hour, UTC
	TempC      float64
	RH         float64 // %
	RainMM     float64
	LeafWetMin float64 // minutes of leaf wetness in the hour; NaN without a sensor
	Forecast   bool

	// Extra values for the weather screens (NaN when the station has no such sensor).
	WindMS      float64 // mean wind speed, m/s
	WindMaxMS   float64 // highest wind speed in the hour, m/s
	SolarW      float64 // mean solar radiation, W/m²
	BatteryV    float64 // station battery
	SolarPanelV float64 // station solar panel
}

// NaNHour returns an hour at ts with every value missing.
func NaNHour(ts time.Time) Hour {
	n := math.NaN()
	return Hour{TS: ts, TempC: n, RH: n, RainMM: n, LeafWetMin: n, WindMS: n, WindMaxMS: n, SolarW: n, BatteryV: n, SolarPanelV: n}
}

// Measured reports whether the station sent anything for this hour.
func (h Hour) Measured() bool {
	return !math.IsNaN(h.TempC) || !math.IsNaN(h.RH) || !math.IsNaN(h.RainMM)
}

// Wet thresholds. With a leaf wetness sensor an hour is wet from this many
// wet minutes; without one, high relative humidity stands in for wetness.
const (
	WetMinutesPerHour = 30.0
	WetRHFallback     = 90.0
)

// Wet reports whether the leaf counts as wet during the hour.
func (h Hour) Wet() bool {
	if !math.IsNaN(h.LeafWetMin) {
		return h.LeafWetMin >= WetMinutesPerHour
	}
	return !math.IsNaN(h.RH) && h.RH >= WetRHFallback
}

// Days groups hours into calendar days in loc (the vineyard's time zone).
func Days(hours []Hour, loc *time.Location) []Day {
	if loc == nil {
		loc = time.UTC
	}
	byDay := map[time.Time]*Day{}
	var keys []time.Time
	sums := map[time.Time][2]float64{}
	for _, h := range hours {
		l := h.TS.In(loc)
		k := time.Date(l.Year(), l.Month(), l.Day(), 0, 0, 0, 0, loc)
		d, ok := byDay[k]
		if !ok {
			d = &Day{Date: k}
			byDay[k] = d
			keys = append(keys, k)
		}
		if !math.IsNaN(h.RainMM) {
			d.RainMM += h.RainMM
		}
		if h.Wet() {
			d.WetHours++
		}
		if !math.IsNaN(h.TempC) {
			d.HourlyTempC = append(d.HourlyTempC, h.TempC)
			s := sums[k]
			s[0] += h.TempC
			s[1]++
			sums[k] = s
			if len(d.HourlyTempC) == 1 || h.TempC < d.MinTempC {
				d.MinTempC = h.TempC
			}
			if len(d.HourlyTempC) == 1 || h.TempC > d.MaxTempC {
				d.MaxTempC = h.TempC
			}
		}
		if !math.IsNaN(h.RH) {
			d.rhSum += h.RH
			d.rhN++
		}
		d.Forecast = d.Forecast || h.Forecast
	}
	sort.Slice(keys, func(i, j int) bool { return keys[i].Before(keys[j]) })
	out := make([]Day, 0, len(keys))
	for _, k := range keys {
		d := byDay[k]
		if s := sums[k]; s[1] > 0 {
			d.MeanTempC = s[0] / s[1]
		}
		if d.rhN > 0 {
			d.MeanRH = d.rhSum / float64(d.rhN)
		} else {
			d.MeanRH = math.NaN()
		}
		out = append(out, *d)
	}
	return out
}

// GDDBase is the base temperature for grapevine growing degree days (same as the app).
const GDDBase = 10.0

// GDD returns the day's growing degree days, (Tmin + Tmax) / 2 − base, not below 0.
func (d Day) GDD() float64 {
	if len(d.HourlyTempC) == 0 {
		return 0
	}
	return math.Max(0, (d.MinTempC+d.MaxTempC)/2-GDDBase)
}

// WetPeriod is a run of consecutive wet hours.
type WetPeriod struct {
	Start, End time.Time // End is the start of the last wet hour + 1h
	Hours      int
	MeanTempC  float64
	RainMM     float64
	Forecast   bool
}

// WetPeriods finds runs of wet hours. A dry gap shorter than MaxDryGapHours
// does not end a period (dew drying for an hour in the morning, for example).
const MaxDryGapHours = 1

func WetPeriods(hours []Hour) []WetPeriod {
	var out []WetPeriod
	var cur *WetPeriod
	var tSum float64
	var tN, gap int
	flush := func() {
		if cur != nil {
			if tN > 0 {
				cur.MeanTempC = tSum / float64(tN)
			} else {
				cur.MeanTempC = math.NaN()
			}
			out = append(out, *cur)
		}
		cur, tSum, tN, gap = nil, 0, 0, 0
	}
	for _, h := range hours {
		if h.Wet() {
			if cur == nil {
				cur = &WetPeriod{Start: h.TS}
			}
			cur.Hours++
			cur.End = h.TS.Add(time.Hour)
			if !math.IsNaN(h.TempC) {
				tSum += h.TempC
				tN++
			}
			if !math.IsNaN(h.RainMM) {
				cur.RainMM += h.RainMM
			}
			cur.Forecast = cur.Forecast || h.Forecast
			gap = 0
			continue
		}
		if cur != nil {
			gap++
			if gap > MaxDryGapHours {
				flush()
			}
		}
	}
	flush()
	return out
}
