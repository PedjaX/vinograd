package api

import (
	"context"
	"encoding/base64"
	"errors"
	"regexp"
	"strings"
	"testing"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/push"
	"vinograd/backend/internal/store"
)

type fakePush struct {
	got []push.Message
	err error
}

func (f *fakePush) PublicKey() string { return "pub" }
func (f *fakePush) Send(_ context.Context, _ store.PushSubscription, m push.Message) error {
	if f.err != nil {
		return f.err
	}
	f.got = append(f.got, m)
	return nil
}

// alertRig drives the checks through time with a changeable forecast.
type alertRig struct {
	t  *testing.T
	s  *Server
	fs *fakeStore
	p  *fakePush
	at time.Time
	// calm: the forecast has light wind, so there is a time for spraying.
	calm bool
}

func newRig(t *testing.T, at time.Time) *alertRig {
	s, fs := setup(t)
	r := &alertRig{t: t, s: s, fs: fs, p: &fakePush{}, at: at}
	fs.hours = nil
	fs.subs = []store.PushSubscription{{Endpoint: "https://fcm.googleapis.com/a", Lang: "sr-Latn"}}
	s.Push = r.p
	s.Now = func() time.Time { return r.at }
	return r
}

// check runs one check and returns the new notifications.
func (r *alertRig) check() []push.Message {
	r.t.Helper()
	r.p.got = nil
	if err := r.s.checkAlerts(context.Background()); err != nil {
		r.t.Fatal(err)
	}
	return r.p.got
}

func (r *alertRig) silent(why string) {
	r.t.Helper()
	if m := r.check(); len(m) != 0 {
		r.t.Fatalf("%s: %+v", why, m)
	}
}

func (r *alertRig) rings(title string) push.Message {
	r.t.Helper()
	m := r.check()
	if len(m) != 1 || m[0].Title != title {
		r.t.Fatalf("want %q, got %+v", title, m)
	}
	return m[0]
}

// mins sets the forecast: the lowest temperature by date, 5 days from now.
func (r *alertRig) mins(byDay map[int]float64) {
	var f forecast.Forecast
	y, m, d := r.at.In(loc).Date()
	for i := range 5 {
		day := time.Date(y, m, d+i, 0, 0, 0, 0, loc)
		tMin, ok := byDay[day.Day()]
		if !ok {
			tMin = 6
		}
		f.Days = append(f.Days, forecast.Day{Date: day, TMinC: tMin, TMaxC: 15})
		for h := range 24 {
			hr := models.NaNHour(day.Add(time.Duration(h) * time.Hour).UTC())
			hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin, hr.Forecast = 10, 60, 0, 0, true
			if h == 5 {
				hr.TempC = tMin
			}
			f.Hours = append(f.Hours, hr)
		}
	}
	r.s.Forecast = hourlyForecast{f}
}

func april(day, hour int) time.Time { return time.Date(2027, 4, day, hour, 0, 0, 0, loc) }

func TestFrostAlerts(t *testing.T) {
	r := newRig(t, april(10, 9))
	r.fs.entries = []journal.Entry{{BlockID: store.ParcelBlockID(1), Kind: journal.Observation, Start: april(5, 0), Phenophase: "pupanje"}}
	r.mins(nil)
	r.silent("no frost")

	r.mins(map[int]float64{13: -1.5})
	m := r.rings("Mraz: utorak 13.4., do -1,5°")
	if m.Body != "Mladi lastari mogu da izmrznu." || m.Tag != "frost" {
		t.Fatalf("%+v", m)
	}
	r.at = april(10, 9).Add(30 * time.Minute)
	r.silent("the same frost")
	r.at = april(11, 9)
	r.mins(map[int]float64{13: -3})
	r.silent("the same frost a day later")
	r.mins(nil)
	r.silent("the forecast hesitates")
	r.at = april(11, 15)
	r.mins(map[int]float64{13: -1})
	r.silent("and it is back")

	// The day before: one more, the last chance to do something.
	r.at = april(12, 5)
	r.silent("night")
	r.at = april(12, 6)
	r.rings("Mraz: sutra, do -1,0°")
	r.at = april(12, 21)
	r.silent("already said")

	// Frost goes on the following night: the same event.
	r.at = april(13, 9)
	r.mins(map[int]float64{13: -2, 14: -2})
	r.silent("continues")
	// Another one later is new.
	r.at = april(14, 12)
	r.mins(map[int]float64{14: -2, 17: 0})
	r.rings("Mraz: subota 17.4., do 0,0°")
	// Postponed before it came: rings again only when it is close.
	r.at = april(15, 12)
	r.mins(map[int]float64{19: 0})
	r.silent("postponed")
	r.at = april(18, 12)
	r.rings("Mraz: sutra, do 0,0°")
}

func TestFrostLimitByPhase(t *testing.T) {
	r := newRig(t, time.Date(2026, 12, 22, 12, 0, 0, 0, loc))
	r.mins(map[int]float64{24: -9})
	r.silent("a dormant vine stands -9")
	r.mins(map[int]float64{24: -16.2})
	r.rings("Mraz: četvrtak 24.12., do -16,2°")

	r = newRig(t, april(1, 12))
	r.mins(map[int]float64{4: -1})
	r.silent("swollen buds stand -1")
	r.mins(map[int]float64{4: -2.5})
	r.rings("Mraz: nedelja 4.4., do -2,5°")
}

func TestFailedSendIsRepeated(t *testing.T) {
	r := newRig(t, april(10, 9))
	r.mins(map[int]float64{13: -5})
	r.p.err = errors.New("no network")
	r.silent("failed")
	r.p.err = nil
	r.rings("Mraz: utorak 13.4., do -5,0°")

	r = newRig(t, april(10, 9))
	r.mins(map[int]float64{13: -5})
	r.p.err = push.ErrGone
	r.silent("gone")
	if len(r.fs.subs) != 0 {
		t.Fatal("a device that is gone must be forgotten")
	}
}

// rainOn makes a warm forecast with a rainy, wet day (downy mildew conditions).
func (r *alertRig) rainOn(days ...int) {
	var f forecast.Forecast
	y, m, d := r.at.In(loc).Date()
	for i := range 5 {
		day := time.Date(y, m, d+i, 0, 0, 0, 0, loc)
		f.Days = append(f.Days, forecast.Day{Date: day, TMinC: 14, TMaxC: 20})
		for h := range 24 {
			hr := models.NaNHour(day.Add(time.Duration(h) * time.Hour).UTC())
			hr.TempC, hr.RH, hr.RainMM, hr.LeafWetMin, hr.Forecast = 17, 60, 0, 0, true
			if r.calm && h >= 6 && h < 20 {
				hr.WindMS, hr.WindMaxMS, hr.SolarW = 1.5, 3, 300
			}
			for _, x := range days {
				if day.Day() == x {
					hr.RH, hr.RainMM, hr.LeafWetMin = 97, 0.7, 60
				}
			}
			f.Hours = append(f.Hours, hr)
		}
	}
	r.s.Forecast = hourlyForecast{f}
}

func TestDiseaseAlerts(t *testing.T) {
	june := func(d, h int) time.Time { return time.Date(2026, 6, d, h, 0, 0, 0, loc) }
	r := newRig(t, june(10, 9))
	r.fs.vineyard.Parcels[0].Varieties = []string{"Panonija", "Sremska zelenika"}
	r.fs.entries = []journal.Entry{{BlockID: store.ParcelBlockID(1), Kind: journal.Observation, Start: june(1, 0), Phenophase: "lastari"}}
	r.rainOn()
	r.silent("dry")
	r.rainOn(13)
	m := r.rings("Pepelnica: visok rizik, subota 13.6.")
	if !strings.HasSuffix(m.Body, "Uraditi najkasnije: petak 12.6.") || strings.Contains(m.Body, "Sorte") {
		t.Fatalf("body %q", m.Body)
	}
	r.at = june(10, 18)
	r.silent("already said")
	r.at = june(11, 9)
	r.silent("already said yesterday")
	// Less time than was said.
	r.rainOn(12, 13)
	if m := r.check(); len(m) != 1 || !strings.Contains(m[0].Body, "najkasnije: danas") {
		t.Fatalf("earlier deadline: %+v", m)
	}
	r.silent("said once")
}

func TestAlertSprayWindow(t *testing.T) {
	r := newRig(t, time.Date(2026, 6, 10, 9, 0, 0, 0, loc))
	r.fs.entries = []journal.Entry{{BlockID: store.ParcelBlockID(1), Kind: journal.Observation, Start: r.at.AddDate(0, 0, -9), Phenophase: "lastari"}}
	r.calm = true
	r.rainOn(13)
	if m := r.check(); len(m) != 1 || !regexp.MustCompile(`\nNajbolji termin: (danas|sutra|petak 12\.6\.) od \d+ do \d+ h$`).MatchString(m[0].Body) {
		t.Fatalf("%+v", m)
	} else {
		t.Log(m[0].Body)
	}
}

func TestAlertNamesVarieties(t *testing.T) {
	r := newRig(t, time.Date(2026, 6, 10, 9, 0, 0, 0, loc))
	r.fs.vineyard.Parcels[0].Varieties = []string{"Panonija", "Sremska zelenika"}
	day := time.Date(2026, 6, 10, 0, 0, 0, 0, loc)
	r.fs.entries = []journal.Entry{
		{BlockID: store.ParcelBlockID(1), Kind: journal.Observation, Start: day.AddDate(0, 0, -9), Phenophase: "lastari"},
		{BlockID: store.ParcelBlockID(1), Kind: journal.Protection, Start: day, Products: []journal.Product{{Name: "Bakar", Category: journal.CatDisease, DoseHa: 1, Targets: []string{"downy_mildew", "powdery_mildew"}}},
			Places: []journal.Place{{Vineyard: 1, Variety: "Panonija"}}}}
	r.rainOn(13)
	if m := r.check(); len(m) != 1 || !strings.HasSuffix(m[0].Body, "Sorte: Sremska zelenika") {
		t.Fatalf("%+v", m)
	}
}

func TestIsNews(t *testing.T) {
	day := func(d int) time.Time { return time.Date(2026, 6, d, 0, 0, 0, 0, time.UTC) }
	p := func(t time.Time) *time.Time { return &t }
	prev := store.PushAlert{Key: "x", Level: 1, Stage: 1, Date: day(10), ActBy: day(9), SentAt: day(8).Add(8 * time.Hour), LastSpray: p(day(1))}
	same := alert{key: "x", level: 1, stage: 1, date: day(10), actBy: day(9)}
	now := day(9).Add(12 * time.Hour)
	mod := func(f func(*store.PushAlert, *alert)) bool {
		a, b := prev, same
		f(&a, &b)
		return isNews(a, b, now, day(9), p(day(1)))
	}
	for name, c := range map[string]struct {
		want bool
		f    func(*store.PushAlert, *alert)
	}{
		"same":           {false, func(*store.PushAlert, *alert) {}},
		"higher level":   {true, func(_ *store.PushAlert, a *alert) { a.level = 2 }},
		"lower level":    {false, func(p *store.PushAlert, _ *alert) { p.Level = 2 }},
		"now":            {true, func(_ *store.PushAlert, a *alert) { a.stage = 2 }},
		"away for hours": {false, func(s *store.PushAlert, _ *alert) { s.GoneAt = p(now.Add(-5 * time.Hour)) }},
		"away for days":  {true, func(s *store.PushAlert, _ *alert) { s.GoneAt = p(now.Add(-50 * time.Hour)) }},
		"back after spraying": {true, func(s *store.PushAlert, _ *alert) {
			s.GoneAt, s.LastSpray = p(now.Add(-5*time.Hour)), nil
		}},
		"sprayed but never away": {false, func(s *store.PushAlert, _ *alert) { s.LastSpray = nil }},
	} {
		if got := mod(c.f); got != c.want {
			t.Errorf("%s: %v", name, got)
		}
	}
}

func TestPushEndpoints(t *testing.T) {
	s, fs := setup(t)
	h := s.Handler()
	if rec := do(t, h, "GET", "/api/push/key", ""); rec.Code != 404 {
		t.Fatalf("off: %d", rec.Code)
	}
	p := &fakePush{}
	s.Push = p
	if rec := do(t, h, "GET", "/api/push/key", ""); rec.Code != 200 || !strings.Contains(rec.Body.String(), `"pub"`) {
		t.Fatalf("key: %d %s", rec.Code, rec.Body)
	}
	b := func(n int) string { return base64.RawURLEncoding.EncodeToString(make([]byte, n)) }
	sub := func(url string) string {
		return `{"endpoint":"` + url + `","keys":{"p256dh":"` + b(65) + `","auth":"` + b(16) + `"},"lang":"en"}`
	}
	if rec := do(t, h, "POST", "/api/push", sub("https://evil.example/x")); rec.Code != 400 {
		t.Fatalf("unknown service: %d", rec.Code)
	}
	ok := sub("https://web.push.apple.com/x")
	if rec := do(t, h, "POST", "/api/push/test", ok); rec.Code != 404 {
		t.Fatalf("not saved yet: %d", rec.Code)
	}
	for range 2 {
		if rec := do(t, h, "POST", "/api/push", ok); rec.Code != 204 || len(fs.subs) != 1 || fs.subs[0].Lang != "en" {
			t.Fatalf("save: %d %+v", rec.Code, fs.subs)
		}
	}
	if rec := do(t, h, "POST", "/api/push/test", ok); rec.Code != 204 || len(p.got) != 1 || p.got[0].Title != "Notifications work" {
		t.Fatalf("test: %d %+v", rec.Code, p.got)
	}
	p.err = errors.New("boom")
	if rec := do(t, h, "POST", "/api/push/test", ok); rec.Code != 502 {
		t.Fatalf("failed test: %d", rec.Code)
	}
	if rec := do(t, h, "DELETE", "/api/push", ok); rec.Code != 204 || len(fs.subs) != 0 {
		t.Fatalf("delete: %d", rec.Code)
	}
}
