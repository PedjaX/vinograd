package models

import (
	"math"
	"time"
)

// Event is a modelled infection (or sporulation) with when it happened and how
// strong it was. Severity is model-specific; Level maps it to low/medium/high.
type Event struct {
	Disease  string // downy_mildew, powdery_mildew, grey_mould
	Kind     string // primary_310, secondary, ascospore, botrytis_infection ...
	Start    time.Time
	End      time.Time
	Severity float64
	Level    Level
	Forecast bool // based (partly) on forecast data
}

// Level is the risk level shown to the grower.
type Level int

const (
	Low Level = iota
	Medium
	High
)

func (l Level) String() string { return [...]string{"low", "medium", "high"}[l] }

// DayRisk is a disease's level on one day. Fresh is false when the level only
// reminds of an older infection that is still incubating.
type DayRisk struct {
	Level Level
	Fresh bool
}

const (
	DiseaseDowny     = "downy_mildew"
	DiseasePowdery   = "powdery_mildew"
	DiseaseGreyMould = "grey_mould"
)

// ---------------------------------------------------------------------------
// Downy mildew incubation (Goidanich calendar).
//
// Incubation length in days by mean daily temperature. The values follow the
// shape of Goidanich's calendar (shortest, about 4 days, at 23–25 °C; no
// development below about 10 °C or above about 29 °C) and FieldClimate's range of
// 5–21 days. Source table to be checked against the original publication.
var goidanichDays = [][2]float64{
	{11, 18}, {12, 16}, {13, 14}, {14, 12.5}, {15, 11}, {16, 10}, {17, 9}, {18, 8},
	{19, 7}, {20, 6}, {21, 5.5}, {22, 5}, {23, 4.5}, {24, 4}, {25, 4}, {26, 4.5},
	{27, 5}, {28, 6},
}

// IncubationDays returns the incubation length at a mean temperature (+Inf if no development).
func IncubationDays(meanTempC float64) float64 {
	t := goidanichDays
	if math.IsNaN(meanTempC) || meanTempC < t[0][0]-1 || meanTempC > t[len(t)-1][0]+1 {
		return math.Inf(1)
	}
	if meanTempC <= t[0][0] {
		return t[0][1]
	}
	for i := 1; i < len(t); i++ {
		if meanTempC <= t[i][0] {
			a, b := t[i-1], t[i]
			return a[1] + (b[1]-a[1])*(meanTempC-a[0])/(b[0]-a[0])
		}
	}
	return t[len(t)-1][1]
}

// Incubation returns, for an infection on day index start, the index of the day
// on which incubation reaches 100% (oil spots expected) and the progress in
// percent on the last day given. done is -1 if not finished yet.
func Incubation(days []Day, start int) (done int, progress float64) {
	done = -1
	for i := start; i < len(days); i++ {
		if d := IncubationDays(days[i].MeanTempC); !math.IsInf(d, 1) {
			progress += 100 / d
		}
		if progress >= 100 {
			return i, 100
		}
	}
	return -1, progress
}

// ---------------------------------------------------------------------------
// Downy mildew secondary infection, simplified from FieldClimate's description:
// sporulation needs T > 12 °C and RH > 95% until about 50 degree-hours are
// accumulated; RH < 50% resets it, T > 29 °C stops it. Infection by the new
// sporangia then needs a wet period of at least SecondaryWetDegreeHours (sum of
// hourly temperatures while wet).
const (
	SporulationMinTempC      = 12.0
	SporulationMinRH         = 95.0
	SporulationMaxTempC      = 29.0
	SporulationResetRH       = 50.0
	SporulationDegreeHours   = 50.0
	SecondaryWetDegreeHours  = 50.0
	SecondaryHighDegreeHours = 100.0
)

// SecondaryInfections finds secondary downy mildew infections in hourly data.
// It should only be applied after the first oil spots are expected (see Incubation).
func SecondaryInfections(hours []Hour) []Event {
	var out []Event
	sporeDH := 0.0
	sporulated := false
	var wetDH float64
	var wetStart time.Time
	var forecast bool
	for i, h := range hours {
		if math.IsNaN(h.TempC) {
			continue
		}
		switch {
		case !math.IsNaN(h.RH) && h.RH < SporulationResetRH:
			sporeDH = 0
		case h.TempC > SporulationMaxTempC:
			// stopped, keep what was accumulated
		case h.TempC > SporulationMinTempC && !math.IsNaN(h.RH) && h.RH > SporulationMinRH:
			sporeDH += h.TempC
			if sporeDH >= SporulationDegreeHours {
				sporulated = true
			}
		}
		if sporulated && h.Wet() {
			if wetDH == 0 {
				wetStart, forecast = h.TS, false
			}
			wetDH += h.TempC
			forecast = forecast || h.Forecast
		}
		endOfWet := !h.Wet() || i == len(hours)-1
		if sporulated && endOfWet && wetDH > 0 {
			if wetDH >= SecondaryWetDegreeHours {
				lvl := Medium
				if wetDH >= SecondaryHighDegreeHours {
					lvl = High
				}
				out = append(out, Event{Disease: DiseaseDowny, Kind: "secondary", Start: wetStart, End: h.TS.Add(time.Hour), Severity: wetDH, Level: lvl, Forecast: forecast})
				sporulated, sporeDH = false, 0
			}
			wetDH = 0
		}
	}
	return out
}

// ---------------------------------------------------------------------------
// Powdery mildew ascospore infection (FieldClimate description): at least
// 2.5 mm of rain releases ascospores, then a wet period of 8–12 hours at
// 10–15 °C or warmer infects. Shorter wetness is enough when warmer.
const (
	AscosporeMinRainMM = 2.5
	AscosporeMinTempC  = 10.0
)

// AscosporeHoursNeeded is the wet period needed at a mean temperature.
func AscosporeHoursNeeded(meanTempC float64) int {
	switch {
	case meanTempC < AscosporeMinTempC:
		return math.MaxInt32
	case meanTempC < 13:
		return 12
	case meanTempC < 15:
		return 10
	default:
		return 8
	}
}

// AscosporeInfections checks every wet period with enough rain.
func AscosporeInfections(periods []WetPeriod) []Event {
	var out []Event
	for _, p := range periods {
		if p.RainMM < AscosporeMinRainMM || math.IsNaN(p.MeanTempC) {
			continue
		}
		need := AscosporeHoursNeeded(p.MeanTempC)
		if p.Hours < need {
			continue
		}
		lvl := Medium
		if p.Hours >= need+4 {
			lvl = High
		}
		out = append(out, Event{Disease: DiseasePowdery, Kind: "ascospore", Start: p.Start, End: p.End, Severity: float64(p.Hours), Level: lvl, Forecast: p.Forecast})
	}
	return out
}

// GTLevel maps the Gubler-Thomas index to a risk level (FieldClimate's bands).
func GTLevel(index int) Level {
	switch {
	case index > GTHighRiskIndex:
		return High
	case index >= 40:
		return Medium
	default:
		return Low
	}
}

// ---------------------------------------------------------------------------
// Grey mould (Botrytis cinerea) infection index, Broome et al. 1995
// (Phytopathology 85:97–102): logit(I) = −4.268 + 0.0294·W·T − 0.0901·W −
// 0.0000235·W·T³, with W the wetness duration in hours and T its mean
// temperature in °C. Level bands below are a starting point to calibrate.
const (
	BotrytisMediumIndex = 0.3
	BotrytisHighIndex   = 0.6
)

// BroomeIndex returns the infection index 0..1 for a wet period.
func BroomeIndex(wetHours, tempC float64) float64 {
	if wetHours <= 0 || math.IsNaN(tempC) {
		return 0
	}
	x := -4.268 + 0.0294*wetHours*tempC - 0.0901*wetHours - 0.0000235*wetHours*tempC*tempC*tempC
	return 1 / (1 + math.Exp(-x))
}

// BotrytisInfections scores every wet period with the Broome index.
func BotrytisInfections(periods []WetPeriod) []Event {
	var out []Event
	for _, p := range periods {
		idx := BroomeIndex(float64(p.Hours), p.MeanTempC)
		if idx < BotrytisMediumIndex {
			continue
		}
		lvl := Medium
		if idx >= BotrytisHighIndex {
			lvl = High
		}
		out = append(out, Event{Disease: DiseaseGreyMould, Kind: "botrytis_infection", Start: p.Start, End: p.End, Severity: idx, Level: lvl, Forecast: p.Forecast})
	}
	return out
}
