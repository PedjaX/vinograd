package advice

import (
	"math"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/models"
)

// SprayWindow is the best time for a spraying according to the hourly forecast.
type SprayWindow struct {
	From, To   time.Time
	Conditions i18n.Message // the wind, temperature and rain expected then
}

// Limits for a good spraying hour. They are starting values, to be tuned with
// experience; the label of the preparation always comes first. Sources: Ontario
// "How weather conditions affect spray applications" (steady wind to 9.6 km/h
// ideal, from 14.5 km/h not; no spraying in heat above 25 °C with dry air, or
// on wet leaves) and Penn State "Fungicides and rain" (at least 4 h to dry).
// The gust and the lowest temperature limits are our own estimate.
const (
	SprayMaxWindMS   = 4.0 // forecast wind, 10 m above ground
	SprayMaxGustMS   = 8.0
	SprayMinTempC    = 8.0
	SprayMaxTempC    = 25.0
	SprayDryHours    = 4   // hours without rain after the spraying
	SprayDryMaxRain  = 0.5 // mm in those hours that still count as no rain
	SprayMinSolarW   = 10.0
	sprayBestHours   = 3
	sprayLeastHours  = 2
	sprayShortCost   = 0.3 // a 2-hour window must be this much better than a 3-hour one
	sprayRainCostMM  = 0.1 // per mm that falls between the spraying and the infection
	sprayIdealTempLo = 12.0
	sprayIdealTempHi = 20.0
)

// goodSprayHour: daylight, a dry leaf, light wind and a moderate temperature.
// A missing value makes the hour unsuitable (comparisons with NaN are false).
func goodSprayHour(h models.Hour) bool {
	return h.Forecast && !h.Wet() && h.RainMM < 0.2 && h.RH <= 100 &&
		h.WindMS <= SprayMaxWindMS && h.WindMaxMS <= SprayMaxGustMS &&
		h.TempC >= SprayMinTempC && h.TempC <= SprayMaxTempC && h.SolarW >= SprayMinSolarW
}

// sprayCost grows with the wind and with the distance from mild temperatures.
func sprayCost(h models.Hour) float64 {
	off := math.Max(0, math.Max(h.TempC-sprayIdealTempHi, sprayIdealTempLo-h.TempC))
	return h.WindMS/SprayMaxWindMS + off/10
}

// hasSprayData reports whether the forecast carries wind and daylight at all;
// without them nothing can be said about the time.
func hasSprayData(hours []models.Hour) bool {
	for _, h := range hours {
		if h.Forecast && !math.IsNaN(h.WindMS) && !math.IsNaN(h.WindMaxMS) && !math.IsNaN(h.SolarW) {
			return true
		}
	}
	return false
}

// bestWindow finds the best 2 or 3 hours that begin after now and end by until.
// infection is when the infection is expected: rain before it washes the product
// off. With beforeRain the spraying must also come before any rain (the infection
// is expected on the same day). hours must be in order. nil: no suitable time.
func bestWindow(hours []models.Hour, now, until, infection time.Time, beforeRain bool) *SprayWindow {
	var best *SprayWindow
	bestCost := math.Inf(1)
	fallen := 0.0
	for i, h := range hours {
		if h.TS.Before(now) {
			continue
		}
		if beforeRain && fallen >= DryDayMaxRainMM {
			break
		}
		if !math.IsNaN(h.RainMM) {
			fallen += h.RainMM
		}
		if i == 0 || hours[i-1].Wet() { // the leaf is still drying
			continue
		}
		cost := 0.0
		for n := 1; n <= sprayBestHours && i+n <= len(hours); n++ {
			last := hours[i+n-1]
			end := h.TS.Add(time.Duration(n) * time.Hour)
			if !goodSprayHour(last) || !last.TS.Equal(end.Add(-time.Hour)) || end.After(until) {
				break
			}
			cost += sprayCost(last)
			if n < sprayLeastHours || !staysDry(hours[i+n:], end) {
				continue
			}
			c := cost / float64(n)
			if n < sprayBestHours {
				c += sprayShortCost
			}
			for _, l := range hours[i+n:] {
				if l.TS.Before(infection) && !math.IsNaN(l.RainMM) {
					c += l.RainMM * sprayRainCostMM
				}
			}
			if c < bestCost-1e-9 { // on ties the earlier one: there is time to repeat the plan
				bestCost = c
				best = &SprayWindow{From: h.TS, To: end, Conditions: sprayConditions(hours[i : i+n])}
			}
		}
	}
	return best
}

// staysDry: no rain in the hours after the spraying; they must all be known.
func staysDry(after []models.Hour, end time.Time) bool {
	if len(after) < SprayDryHours {
		return false
	}
	sum := 0.0
	for i, h := range after[:SprayDryHours] {
		if !h.TS.Equal(end.Add(time.Duration(i) * time.Hour)) {
			return false
		}
		sum += h.RainMM
	}
	return sum < SprayDryMaxRain
}

func sprayConditions(hs []models.Hour) i18n.Message {
	wind, lo, hi := 0.0, math.Inf(1), math.Inf(-1)
	for _, h := range hs {
		wind = math.Max(wind, h.WindMS)
		lo, hi = math.Min(lo, h.TempC), math.Max(hi, h.TempC)
	}
	return i18n.M("outlook.window.conditions", "wind", math.Ceil(wind), "tmin", math.Round(lo), "tmax", math.Round(hi), "dry", SprayDryHours)
}

// SprayTodayDays: for today's advice the window is sought today and on the next days.
const SprayTodayDays = 3

// todayWindow finds when to do the spraying that today's advice proposes. The
// risk is already here, so the first day with a suitable time wins, not the best
// day. Both results are nil when nothing is to be sprayed or there is no data.
func todayWindow(in Input, today Assessment, hours []models.Hour) (*SprayWindow, *i18n.Message) {
	if today.Action.Product == "" || !hasSprayData(hours) {
		return nil, nil
	}
	n := in.Now.In(in.Loc)
	for i := 1; i <= SprayTodayDays; i++ {
		until := time.Date(n.Year(), n.Month(), n.Day()+i, 0, 0, 0, 0, in.Loc)
		if w := bestWindow(hours, in.Now, until, in.Now, false); w != nil {
			return w, nil
		}
	}
	m := i18n.M("advice.window.none", "days", SprayTodayDays, "tmin", SprayMinTempC, "tmax", SprayMaxTempC)
	return nil, &m
}
