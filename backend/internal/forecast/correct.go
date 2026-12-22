package forecast

import (
	"math"
	"time"

	"vinograd/backend/internal/models"
)

// Run is one stored forecast, as it arrived.
type Run struct {
	IssuedAt time.Time
	Source   string // Forecast.Source
	Hours    []models.Hour
}

// The correction learns the usual difference between the forecast and the
// station from the last LearnDays days, separately for each part of the day.
// It starts after MinDays compared days and is used only while it would have
// made the already stored forecasts better.
//
// Rain is stored but not corrected: a month has too few rainy days, the gauge
// does not catch snow, and rain wrongly taken away would hide an infection.
const (
	LearnDays = 30
	MinDays   = 14
	// MaxLead: errors are learned from forecasts at most this old; later days
	// add chance errors, not more of the usual difference.
	MaxLead = 48 * time.Hour

	minDayHours = 12   // a day counts as compared from this many hours
	shrinkDays  = 3.0  // pulls a difference seen on few days towards zero
	minGain     = 0.95 // the mean error must fall at least to this share
	maxTempC    = 4.0  // limits of the correction
	maxRH       = 15.0

	partHours = 3
	parts     = 24 / partHours
)

// Fit is the result of comparing stored forecasts with the station.
type Fit struct {
	Days int // days compared
	// Temp and RH tell whether the value is being corrected.
	Temp, RH bool
	// Mean absolute temperature error on the days used for checking, without and
	// with the correction (0 while there are too few days).
	TempErr, TempErrCorrected float64

	temp, rh [parts]float64 // added to the forecast, by part of the local day
	loc      *time.Location
}

func partOf(ts time.Time, loc *time.Location) int { return ts.In(loc).Hour() / partHours }

// pair is one measured hour with the mean of the forecasts made for it.
type pair struct {
	part      int
	temp, rh  float64 // forecast
	mTemp, mR float64 // measured
	wet       bool    // measured
	leaf      bool    // wet comes from the leaf wetness sensor
	rainy     bool    // rain was forecast, so the hour is wet at any humidity
}

// Compare pairs the stored forecasts with the station's measurements and learns
// the correction. Only forecasts made before the hour began count.
func Compare(runs []Run, measured []models.Hour, now time.Time, loc *time.Location) Fit {
	type mean struct{ temp, tempN, rh, rhN, rain, rainN float64 }
	fc := map[int64]*mean{}
	for _, r := range runs {
		for _, h := range r.Hours {
			lead := h.TS.Sub(r.IssuedAt)
			if lead < 0 || lead >= MaxLead {
				continue
			}
			m := fc[h.TS.Unix()]
			if m == nil {
				m = &mean{}
				fc[h.TS.Unix()] = m
			}
			if !math.IsNaN(h.TempC) {
				m.temp += h.TempC
				m.tempN++
			}
			if !math.IsNaN(h.RH) {
				m.rh += h.RH
				m.rhN++
			}
			if !math.IsNaN(h.RainMM) {
				m.rain += h.RainMM
				m.rainN++
			}
		}
	}
	since := now.AddDate(0, 0, -LearnDays)
	var days [][]pair // compared days, oldest first
	var cur []pair
	key := ""
	flush := func() {
		if len(cur) >= minDayHours {
			days = append(days, cur)
		}
		cur = nil
	}
	for _, h := range measured { // in time order
		if h.Forecast || h.TS.Before(since) || h.TS.Add(time.Hour).After(now) || math.IsNaN(h.TempC) {
			continue
		}
		m := fc[h.TS.Unix()]
		if m == nil || m.tempN == 0 {
			continue
		}
		if k := h.TS.In(loc).Format(time.DateOnly); k != key {
			flush()
			key = k
		}
		p := pair{part: partOf(h.TS, loc), temp: m.temp / m.tempN, rh: math.NaN(), mTemp: h.TempC, mR: h.RH,
			wet: h.Wet(), leaf: !math.IsNaN(h.LeafWetMin)}
		if m.rhN > 0 {
			p.rh = m.rh / m.rhN
		}
		p.rainy = m.rainN > 0 && m.rain/m.rainN >= WetRainMM
		cur = append(cur, p)
	}
	flush()

	fit := Fit{Days: len(days), loc: loc}
	if len(days) < MinDays {
		return fit
	}
	// Check on days the correction has not seen: each day of the second half is
	// corrected with what the days before it taught.
	var n, raw, cor float64
	var rn, rraw, rcor float64
	var hitRaw, hitCor int
	for i := len(days) / 2; i < len(days); i++ {
		t, r := learn(days[:i])
		for _, p := range days[i] {
			n++
			raw += math.Abs(p.temp - p.mTemp)
			cor += math.Abs(p.temp + t[p.part] - p.mTemp)
			if math.IsNaN(p.rh) || math.IsNaN(p.mR) {
				continue
			}
			c := addRH(p.rh, r[p.part])
			rn++
			rraw += math.Abs(p.rh - p.mR)
			rcor += math.Abs(c - p.mR)
			if p.leaf {
				if (p.rainy || p.rh >= WetRH) == p.wet {
					hitRaw++
				}
				if (p.rainy || c >= WetRH) == p.wet {
					hitCor++
				}
			}
		}
	}
	fit.temp, fit.rh = learn(days)
	fit.TempErr, fit.TempErrCorrected = raw/n, cor/n
	fit.Temp = cor <= raw*minGain && cor < raw
	// Humidity serves to estimate leaf wetness, so it must not make that worse.
	fit.RH = rn > 0 && rcor <= rraw*minGain && rcor < rraw && hitCor >= hitRaw
	return fit
}

// learn returns the mean difference station − forecast by part of the day.
func learn(days [][]pair) (temp, rh [parts]float64) {
	var td, rd [parts]float64 // number of days with data
	for _, day := range days {
		var t, tn, r, rn [parts]float64
		for _, p := range day {
			t[p.part] += p.mTemp - p.temp
			tn[p.part]++
			if !math.IsNaN(p.rh) && !math.IsNaN(p.mR) {
				r[p.part] += p.mR - p.rh
				rn[p.part]++
			}
		}
		for i := range parts {
			if tn[i] > 0 {
				temp[i] += t[i] / tn[i]
				td[i]++
			}
			if rn[i] > 0 {
				rh[i] += r[i] / rn[i]
				rd[i]++
			}
		}
	}
	for i := range parts {
		temp[i] = clamp(temp[i]/(td[i]+shrinkDays), -maxTempC, maxTempC)
		rh[i] = clamp(rh[i]/(rd[i]+shrinkDays), -maxRH, maxRH)
	}
	return temp, rh
}

func clamp(v, lo, hi float64) float64 { return math.Max(lo, math.Min(hi, v)) }

func addRH(rh, d float64) float64 { return clamp(rh+d, 0, 100) }

// Apply returns the corrected forecast; f itself is not changed.
func (c Fit) Apply(f Forecast) Forecast {
	if !c.Temp && !c.RH {
		return f
	}
	type ext struct{ lo, hi, clo, chi float64 }
	byDay := map[string]*ext{}
	hours := make([]models.Hour, len(f.Hours))
	for i, h := range f.Hours {
		p := partOf(h.TS, c.loc)
		n := h
		if c.Temp && !math.IsNaN(h.TempC) {
			n.TempC += c.temp[p]
			k := h.TS.In(c.loc).Format(time.DateOnly)
			e := byDay[k]
			if e == nil {
				e = &ext{math.Inf(1), math.Inf(-1), math.Inf(1), math.Inf(-1)}
				byDay[k] = e
			}
			e.lo, e.hi = math.Min(e.lo, h.TempC), math.Max(e.hi, h.TempC)
			e.clo, e.chi = math.Min(e.clo, n.TempC), math.Max(e.chi, n.TempC)
		}
		if c.RH && !math.IsNaN(h.RH) {
			n.RH = addRH(h.RH, c.rh[p])
			n.LeafWetMin = leafWet(n.RH, n.RainMM)
		}
		hours[i] = n
	}
	f.Hours = hours
	days := append([]Day(nil), f.Days...)
	for i := range days {
		// The daily extremes move as much as the hourly ones did.
		if e := byDay[days[i].Date.In(c.loc).Format(time.DateOnly)]; e != nil {
			days[i].TMinC = round1(days[i].TMinC + e.clo - e.lo)
			days[i].TMaxC = round1(days[i].TMaxC + e.chi - e.hi)
		}
	}
	f.Days = days
	return f
}

func round1(v float64) float64 { return math.Round(v*10) / 10 }
