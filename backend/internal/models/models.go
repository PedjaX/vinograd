// Package models holds the vineyard disease risk models. Every threshold is a
// named constant so an agronomist can review and tune it.
package models

import "time"

// Day is one day of aggregated station (or forecast) data.
type Day struct {
	Date      time.Time
	MeanTempC float64
	MinTempC  float64
	MaxTempC  float64
	MeanRH    float64
	RainMM    float64
	WetHours  int
	// HourlyTempC holds 24 hourly means (may be shorter on partial days).
	HourlyTempC []float64
	Forecast    bool // true when the values come from a forecast, not measurements

	rhSum float64
	rhN   int
}

// ---------------------------------------------------------------------------
// Downy mildew (Plasmopara viticola): 3-10 rule for primary infection.

const (
	Rule310MinMeanTempC  = 10.0
	Rule310MinRainMM     = 10.0
	Rule310MinShootCM    = 10.0
	Rule310RainWindowDay = 2 // rain summed over this day and the previous one (24–48 h)
)

// Rule310 reports, for each day, whether the conditions for a primary
// downy mildew infection are met. shootCM is the shoot length on that day.
func Rule310(days []Day, shootCM func(time.Time) float64) []bool {
	out := make([]bool, len(days))
	for i, d := range days {
		rain := 0.0
		for j := i; j >= 0 && j > i-Rule310RainWindowDay; j-- {
			rain += days[j].RainMM
		}
		out[i] = d.MeanTempC >= Rule310MinMeanTempC &&
			rain >= Rule310MinRainMM &&
			shootCM(d.Date) >= Rule310MinShootCM
	}
	return out
}

// ---------------------------------------------------------------------------
// Powdery mildew (Erysiphe necator): Gubler-Thomas risk index, as described
// for FieldClimate's "Californian risk model".

const (
	GTLowC          = 21.0
	GTHighC         = 30.0
	GTHotC          = 32.0
	GTMinHours      = 6
	GTStartDays     = 3
	GTGain          = 20
	GTLoss          = 10
	GTMax           = 100
	GTHighRiskIndex = 60 // above this, shorten the spray interval
)

func qualifies(d Day) bool {
	run, best := 0, 0
	for _, t := range d.HourlyTempC {
		if t >= GTLowC && t <= GTHighC {
			run++
			if run > best {
				best = run
			}
		} else {
			run = 0
		}
	}
	return best >= GTMinHours
}

func tooHot(d Day) bool {
	for _, t := range d.HourlyTempC {
		if t > GTHotC {
			return true
		}
	}
	return false
}

// GublerThomas returns the daily risk index (0–100). The index starts only
// after GTStartDays consecutive qualifying days; until then it stays 0.
func GublerThomas(days []Day) []int {
	out := make([]int, len(days))
	started, streak, idx := false, 0, 0
	for i, d := range days {
		q := qualifies(d)
		if !started {
			if q {
				streak++
			} else {
				streak = 0
			}
			if streak >= GTStartDays {
				started = true
				idx = GTStartDays * GTGain
			}
			out[i] = idx
			continue
		}
		if q && !tooHot(d) {
			idx += GTGain
		} else {
			idx -= GTLoss
		}
		if idx > GTMax {
			idx = GTMax
		}
		if idx < 0 {
			idx = 0
		}
		out[i] = idx
	}
	return out
}
