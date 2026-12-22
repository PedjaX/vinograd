package forecast

import (
	"math"
	"math/rand"
	"testing"
	"time"

	"vinograd/backend/internal/models"
)

var bg, _ = time.LoadLocation("Europe/Belgrade")
var now = time.Date(2027, 5, 20, 12, 30, 0, 0, bg)

func truth(ts time.Time) (temp, rh float64) {
	x := math.Sin(float64(ts.In(bg).Hour()-9) / 24 * 2 * math.Pi)
	return 15 + 6*x, 75 - 20*x
}

// scene: forecasts every 3 h for the last days and the station, which differs
// from them by dT and dRH plus noise.
func scene(days int, dT, dRH func(local int) float64, noise float64) ([]Run, []models.Hour) {
	r := rand.New(rand.NewSource(1))
	start := now.AddDate(0, 0, -days)
	var runs []Run
	for at := start; at.Before(now); at = at.Add(3 * time.Hour) {
		run := Run{IssuedAt: at}
		l := at.In(bg)
		first := time.Date(l.Year(), l.Month(), l.Day(), 0, 0, 0, 0, bg)
		for i := range 120 {
			ts := first.Add(time.Duration(i) * time.Hour)
			a, b := truth(ts)
			run.Hours = append(run.Hours, hour(ts, a, b, 0))
		}
		runs = append(runs, run)
	}
	var ms []models.Hour
	for ts := start.Truncate(time.Hour).UTC(); ts.Before(now); ts = ts.Add(time.Hour) {
		h := models.NaNHour(ts)
		a, b := truth(ts)
		lh := ts.In(bg).Hour()
		h.TempC, h.RH = a+dT(lh)+noise*r.NormFloat64(), math.Min(100, b+dRH(lh)+noise*r.NormFloat64())
		ms = append(ms, h)
	}
	return runs, ms
}

func same(v float64) func(int) float64 { return func(int) float64 { return v } }

func TestCompareLearnsByPartOfDay(t *testing.T) {
	night := func(h int) float64 {
		if h < 6 {
			return -3
		}
		return 1
	}
	runs, ms := scene(28, night, same(-8), 0.5)
	fit := Compare(runs, ms, now, bg)
	if !fit.Temp || !fit.RH || fit.Days < 27 || fit.TempErrCorrected > fit.TempErr/2 {
		t.Fatalf("fit = %+v", fit)
	}
	midnight := time.Date(2027, 5, 21, 0, 0, 0, 0, bg)
	in := Forecast{Days: []Day{{Date: midnight, TMinC: 8.8, TMaxC: 21.3, RainMM: 5}}}
	for i := range 24 {
		ts := midnight.Add(time.Duration(i) * time.Hour)
		a, b := truth(ts)
		in.Hours = append(in.Hours, hour(ts.UTC(), a, b, 0))
	}
	in.Hours[3] = hour(in.Hours[3].TS, 9, 93, 0)
	in.Hours[4] = hour(in.Hours[4].TS, 9, 93, 1)
	in.Hours[6].WindMS, in.Hours[6].WindMaxMS, in.Hours[6].SolarW = 2, 5, 90
	out := fit.Apply(in)
	if h := out.Hours[6]; h.WindMS != 2 || h.WindMaxMS != 5 || h.SolarW != 90 {
		t.Errorf("wind and sun must pass through: %+v", h)
	}
	if d := out.Hours[2].TempC - in.Hours[2].TempC; d > -2.3 || d < -3.1 {
		t.Errorf("night correction %.2f", d)
	}
	if d := out.Hours[14].TempC - in.Hours[14].TempC; d < 0.7 || d > 1.2 {
		t.Errorf("day correction %.2f", d)
	}
	if out.Hours[3].Wet() || !out.Hours[4].Wet() {
		t.Error("wetness must follow the corrected humidity, and rain must stay wet")
	}
	if d := out.Days[0]; d.TMinC > 6.6 || d.TMaxC < 22 || d.RainMM != 5 {
		t.Errorf("day = %+v", d)
	}
	if in.Days[0].TMinC != 8.8 || in.Hours[3].RH != 93 {
		t.Error("the cached forecast was changed")
	}
}

func TestCompareWaitsForEnoughDays(t *testing.T) {
	runs, ms := scene(10, same(-3), same(0), 0.2)
	fit := Compare(runs, ms, now, bg)
	if fit.Temp || fit.RH || fit.Days < 9 || fit.Days >= MinDays {
		t.Fatalf("fit = %+v", fit)
	}
	f := Forecast{Hours: []models.Hour{hour(now, 9, 93, 0)}}
	if got := fit.Apply(f); got.Hours[0].TempC != 9 {
		t.Fatal("corrected too early")
	}
	// No stored forecasts, no measurements.
	if f := Compare(nil, ms, now, bg); f.Days != 0 {
		t.Fatalf("no forecasts: %+v", f)
	}
	if f := Compare(runs, nil, now, bg); f.Days != 0 {
		t.Fatalf("no measurements: %+v", f)
	}
}

// Without a steady difference there is nothing to correct.
func TestCompareLeavesGoodForecastAlone(t *testing.T) {
	runs, ms := scene(28, same(0), same(0), 1.5)
	if fit := Compare(runs, ms, now, bg); fit.Temp || fit.RH || fit.TempErr == 0 {
		t.Fatalf("fit = %+v", fit)
	}
}

// Hours already past when the forecast was made are not a forecast.
func TestCompareIgnoresPastHours(t *testing.T) {
	_, ms := scene(28, same(0), same(0), 0)
	run := Run{IssuedAt: now}
	for _, h := range ms {
		run.Hours = append(run.Hours, hour(h.TS, 0, 50, 0))
	}
	if fit := Compare([]Run{run}, ms, now, bg); fit.Days != 0 {
		t.Fatalf("fit = %+v", fit)
	}
}

// A drier humidity that fits the hygrometer but misses wet leaves is refused.
func TestCompareKeepsLeafWetness(t *testing.T) {
	runs, ms := scene(28, same(0), same(-6), 0.2)
	for i := range ms {
		_, rh := truth(ms[i].TS)
		ms[i].LeafWetMin = 0
		if rh >= WetRH {
			ms[i].LeafWetMin = 60
		}
	}
	if fit := Compare(runs, ms, now, bg); fit.RH {
		t.Fatalf("fit = %+v", fit)
	}
}
