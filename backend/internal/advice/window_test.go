package advice

import (
	"math"
	"testing"
	"time"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/models"
)

// spraying weather: light from 5 to 20 h, dew until 6 h, calm until 9 h and windy after.
func sprayable(h models.Hour, ts time.Time) models.Hour {
	h.SolarW, h.WindMS, h.WindMaxMS = 0, 6, 9
	if ts.Hour() >= 5 && ts.Hour() < 20 {
		h.SolarW = 200
	}
	if ts.Hour() < 9 {
		h.WindMS, h.WindMaxMS = 2, 4
	}
	if ts.Hour() < 5 {
		h.RH, h.LeafWetMin = 95, 60
	}
	return h
}

func at(day, hour int) time.Time { return time.Date(2026, 6, day, hour, 0, 0, 0, time.UTC) }

func checkWindow(t *testing.T, w *OutlookWarning, from, to time.Time) {
	t.Helper()
	if w == nil || w.Window == nil || !w.Window.From.Equal(from) || !w.Window.To.Equal(to) {
		t.Fatalf("want %s - %s, got %+v", from, to, w)
	}
	for _, lang := range []string{"sr-Latn", "en"} {
		if s := i18n.MustLoad().T(lang, w.Window.Conditions); s == w.Window.Conditions.Key {
			t.Errorf("%s: conditions not translated", lang)
		}
	}
}

func TestWindowCalmDryMorning(t *testing.T) {
	// Rain on the 13th; now is 09:00 on the 10th and today is already windy.
	w := outlook(t, input(), ahead(func(ts time.Time) models.Hour { return sprayable(rainOn13(ts), ts) })).Warning
	checkWindow(t, w, at(11, 6), at(11, 9)) // at 5 h the leaf is still drying
	if w.NoWindow != nil || !w.ActBy.Equal(date(12)) {
		t.Fatalf("warning = %+v", w)
	}
}

func TestWindowAvoidsWashOff(t *testing.T) {
	// A shower on the 11th in the evening: spray on the 12th.
	w := outlook(t, input(), ahead(func(ts time.Time) models.Hour {
		h := sprayable(rainOn13(ts), ts)
		if ts.Equal(at(11, 20)) {
			h.RainMM = 8
		}
		return h
	})).Warning
	checkWindow(t, w, at(12, 6), at(12, 9))
}

func TestWindowNeedsDryHoursAfter(t *testing.T) {
	// Showers at 11 h on both mornings: only 6-7 h would be dry long enough, too short.
	w := outlook(t, input(), ahead(func(ts time.Time) models.Hour {
		h := sprayable(rainOn13(ts), ts)
		if ts.Hour() == 11 && ts.Day() < 13 {
			h.RainMM = 0.9
		}
		return h
	})).Warning
	if w == nil || w.Window != nil || w.NoWindow == nil {
		t.Fatalf("no window expected: %+v", w)
	}
}

func TestWindowLimits(t *testing.T) {
	good := models.Hour{TempC: 18, RH: 60, LeafWetMin: 0, WindMS: 2, WindMaxMS: 4, SolarW: 200, Forecast: true}
	if !goodSprayHour(good) {
		t.Fatal("good hour refused")
	}
	nan := math.NaN()
	for name, f := range map[string]func(*models.Hour){
		"wind":     func(h *models.Hour) { h.WindMS = 4.5 },
		"gusts":    func(h *models.Hour) { h.WindMaxMS = 9 },
		"heat":     func(h *models.Hour) { h.TempC = 26 },
		"cold":     func(h *models.Hour) { h.TempC = 6 },
		"night":    func(h *models.Hour) { h.SolarW = 0 },
		"wet leaf": func(h *models.Hour) { h.LeafWetMin = 60 },
		"rain":     func(h *models.Hour) { h.RainMM = 0.4 },
		"no wind":  func(h *models.Hour) { h.WindMS = nan },
		"no gust":  func(h *models.Hour) { h.WindMaxMS = nan },
		"no temp":  func(h *models.Hour) { h.TempC = nan },
		"no rain":  func(h *models.Hour) { h.RainMM = nan },
		"no RH":    func(h *models.Hour) { h.RH = nan },
		"no light": func(h *models.Hour) { h.SolarW = nan },
	} {
		h := good
		f(&h)
		if goodSprayHour(h) {
			t.Errorf("%s: hour accepted", name)
		}
	}
}

// Today is windy, the infection comes tomorrow afternoon: tomorrow morning is
// still in time, and the deadline moves with it.
func TestWindowOnInfectionDayBeforeRain(t *testing.T) {
	fc := ahead(func(ts time.Time) models.Hour {
		h := dry(0, ts)
		if ts.Day() == 11 && ts.Hour() >= 14 {
			h.TempC, h.RH, h.RainMM, h.LeafWetMin = 17, 97, 2, 60
		}
		return sprayable(h, ts)
	})
	w := outlook(t, input(), fc).Warning
	checkWindow(t, w, at(11, 6), at(11, 9))
	if !w.ActBy.Equal(date(11)) {
		t.Fatalf("deadline = %s", w.ActBy)
	}
	// After the rain it is too late.
	fc = ahead(func(ts time.Time) models.Hour {
		h := dry(0, ts)
		if ts.Day() == 11 && ts.Hour() < 5 {
			h.TempC, h.RH, h.RainMM, h.LeafWetMin = 17, 97, 4, 60
		}
		h = sprayable(h, ts)
		if ts.Day() == 11 && ts.Hour() >= 9 {
			h.WindMS, h.WindMaxMS = 1, 2
		}
		return h
	})
	if w := outlook(t, input(), fc).Warning; w == nil || w.Window != nil || w.NoWindow == nil {
		t.Fatalf("spraying after the infection: %+v", w)
	}
}

func TestWindowUnknownWithoutWind(t *testing.T) {
	fc := ahead(func(ts time.Time) models.Hour {
		h := sprayable(rainOn13(ts), ts)
		h.WindMS, h.WindMaxMS = math.NaN(), math.NaN()
		return h
	})
	if w := outlook(t, input(), fc).Warning; w == nil || w.Window != nil || w.NoWindow != nil {
		t.Fatalf("nothing can be said without wind: %+v", w)
	}
}

func TestTodayWindow(t *testing.T) {
	in := input()
	in.Hours = series(30*24, wetSpell) // infection two days ago: today's advice is to spray
	a := Assess(in)
	if a.Action.Product != ProductCopperSulphur {
		t.Fatalf("action = %+v", a.Action)
	}
	// Today is already windy: tomorrow morning, although the 12th is calmer.
	o := outlook(t, in, ahead(func(ts time.Time) models.Hour {
		h := sprayable(dry(0, ts), ts)
		if ts.Day() == 12 {
			h.WindMS = 0.5
		}
		return h
	}))
	if w := o.Today; w == nil || !w.From.Equal(at(11, 6)) || !w.To.Equal(at(11, 9)) || o.TodayNone != nil {
		t.Fatalf("today's window = %+v", w)
	}
	// Windy all the time: say so.
	o = outlook(t, in, ahead(func(ts time.Time) models.Hour {
		h := sprayable(dry(0, ts), ts)
		h.WindMS = 6
		return h
	}))
	if o.Today != nil || o.TodayNone == nil {
		t.Fatalf("no window expected: %+v", o.Today)
	}
	for _, lang := range []string{"sr-Latn", "en"} {
		if s := i18n.MustLoad().T(lang, *o.TodayNone); s == o.TodayNone.Key {
			t.Errorf("%s: not translated", lang)
		}
	}
	// Nothing known without wind; nothing to say when nothing is to be sprayed.
	if o = outlook(t, in, ahead(dryAhead2)); o.Today != nil || o.TodayNone != nil {
		t.Fatalf("no wind data: %+v", o)
	}
	if o = outlook(t, input(), ahead(func(ts time.Time) models.Hour { return sprayable(dry(0, ts), ts) })); o.Today != nil || o.TodayNone != nil {
		t.Fatalf("no spraying today: %+v", o)
	}
}

func dryAhead2(ts time.Time) models.Hour {
	h := dry(0, ts)
	h.WindMS, h.WindMaxMS, h.SolarW = math.NaN(), math.NaN(), math.NaN()
	return h
}

// The same preparation is due today and before the coming rain: one spraying, one time.
func TestOneTimeForTheSameSpraying(t *testing.T) {
	in := input()
	in.Hours = series(30*24, wetSpell)
	o := outlook(t, in, ahead(func(ts time.Time) models.Hour {
		h := sprayable(rainOn13(ts), ts)
		if ts.Day() == 12 { // a better morning
			h.WindMS = h.WindMS / 4
		}
		return h
	}))
	w := o.Warning
	if w == nil || w.Action.Product != Assess(in).Action.Product || o.Today == nil || w.Window == nil {
		t.Fatalf("outlook = %+v, warning = %+v", o, w)
	}
	if !w.Window.From.Equal(o.Today.From) || !o.Today.From.Equal(at(11, 6)) {
		t.Fatalf("two times for one spraying: %s and %s", o.Today.From, w.Window.From)
	}
}
