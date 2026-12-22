package api

import (
	"context"
	"errors"
	"math"
	"sort"
	"strconv"
	"strings"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/push"
	"vinograd/backend/internal/store"
)

// Notifications about frost and diseases. They say what the Today screen says;
// what was already sent is remembered (push_alerts) so that the same warning
// does not ring again at every check.
const (
	alertEvery = 30 * time.Minute
	// No notifications at night, from quietFrom to quietTo o'clock.
	quietFrom, quietTo = 22, 6
	// alertGone: a warning that was away for less than this is still the same one
	// (the forecast hesitates), unless the vines were sprayed in between.
	alertGone = 48 * time.Hour
	// alertRest: the shortest time between two notifications about the same
	// subject, unless it became more serious.
	alertRest = 20 * time.Hour
)

// Frost limits by the state of the vine, the same as in the app (weather.dart).
const (
	frostGrowingC  = 0.0
	frostSwellingC = -2.0
	frostDormantC  = -15.0
)

const (
	alertFrost = "frost"

	stageForecast = 1 // expected in the coming days
	stageNow      = 2 // disease: today's risk; frost: today or tomorrow
)

// alert is one thing worth a notification.
type alert struct {
	key         string
	level       int
	stage       int
	date, actBy time.Time // calendar days, UTC midnight
	title, body string
}

// civil is the calendar day of t in the vineyard, as UTC midnight.
func (s *Server) civil(t time.Time) time.Time {
	y, m, d := t.In(s.Loc).Date()
	return time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
}

// RunAlerts checks for new warnings until ctx is done.
func (s *Server) RunAlerts(ctx context.Context) {
	t := time.NewTimer(time.Minute)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
		}
		if err := s.checkAlerts(ctx); err != nil && ctx.Err() == nil {
			s.logf("alerts: %v", err)
		}
		t.Reset(alertEvery)
	}
}

func (s *Server) checkAlerts(ctx context.Context) error {
	if h := s.now().In(s.Loc).Hour(); s.Push == nil || h >= quietFrom || h < quietTo {
		return nil
	}
	p, err := s.parcel(ctx)
	if errors.Is(err, errNoStation) {
		return nil
	} else if err != nil {
		return err
	}
	subs, err := s.DB.PushSubscriptions(ctx, p.VineyardID)
	if err != nil || len(subs) == 0 {
		return err
	}
	d, err := s.load(ctx, s.now().Add(-advice.Lookback))
	if err != nil {
		return err
	}
	v, err := s.DB.Vineyard(ctx, p.VineyardID)
	if err != nil {
		return err
	}
	sent, err := s.DB.PushAlerts(ctx, p.VineyardID)
	if err != nil {
		return err
	}
	f, _ := s.forecast(ctx, d.parcel)
	places := holdingPlaces(v)
	spray := s.lastSpray(d)
	current := s.alerts(d, f, places, i18n.Default)

	var fresh, known []store.PushAlert
	ring := map[string]bool{}
	present := map[string]bool{}
	for _, a := range current {
		present[a.key] = true
		prev, ok := sent[a.key]
		if !ok || isNews(prev, a, d.now, s.civil(d.now), spray) {
			ring[a.key] = true
			fresh = append(fresh, store.PushAlert{Key: a.key, Level: a.level, Stage: a.stage, Date: a.date, ActBy: a.actBy, SentAt: d.now, LastSpray: spray})
		} else {
			known = append(known, follow(prev, a))
		}
	}
	for k, prev := range sent {
		// Without a forecast nothing can be said about the coming days.
		if !present[k] && prev.GoneAt == nil && len(f.Days) > 0 {
			prev.GoneAt = &d.now
			known = append(known, prev)
		}
	}
	if len(fresh) > 0 && s.ring(ctx, subs, func(lang string) push.Message {
		return compose(s.alerts(d, f, places, lang), ring)
	}) {
		known = append(known, fresh...)
	}
	for _, a := range known {
		if err := s.DB.SavePushAlert(ctx, p.VineyardID, a); err != nil {
			return err
		}
	}
	return nil
}

// ring sends a message to every device, in its language. It reports whether at
// least one device got it; otherwise the next check tries again.
func (s *Server) ring(ctx context.Context, subs []store.PushSubscription, msg func(lang string) push.Message) bool {
	delivered := false
	for _, sub := range subs {
		err := s.send(ctx, sub, msg(sub.Lang))
		if err != nil {
			s.logf("alerts: %v", err)
			continue
		}
		delivered = true
	}
	return delivered
}

// send delivers to one device and forgets it if it is gone.
func (s *Server) send(ctx context.Context, sub store.PushSubscription, m push.Message) error {
	err := s.Push.Send(ctx, sub, m)
	if errors.Is(err, push.ErrGone) {
		if derr := s.DB.DeletePushSubscription(ctx, sub.Endpoint); derr != nil {
			return derr
		}
	}
	return err
}

// isNews decides whether a warning must ring although one about the same
// subject was already sent.
func isNews(prev store.PushAlert, a alert, now, today time.Time, spray *time.Time) bool {
	if prev.GoneAt != nil {
		sprayed := spray != nil && (prev.LastSpray == nil || spray.After(*prev.LastSpray))
		if sprayed || now.Sub(*prev.GoneAt) >= alertGone {
			return true
		}
	}
	// More serious, it is happening now, or there is less time than was said.
	if a.level > prev.Level || a.stage > prev.Stage || a.actBy.Before(prev.ActBy) {
		return true
	}
	// Another event: the announced day has come and the next one is not its continuation.
	return !today.Before(prev.Date) && apart(prev.Date, a.date) && now.Sub(prev.SentAt) >= alertRest
}

// apart: the days do not touch, so they are two events.
func apart(a, b time.Time) bool { return b.Sub(a) >= 48*time.Hour }

// follow moves the state of a warning that does not ring along with the forecast.
func follow(prev store.PushAlert, a alert) store.PushAlert {
	if apart(prev.Date, a.date) {
		prev.Stage = a.stage // postponed: it may ring once more when it comes close
	}
	prev.Date, prev.GoneAt = a.date, nil
	return prev
}

// compose joins the warnings that ring into one notification.
func compose(all []alert, ring map[string]bool) push.Message {
	var m push.Message
	var body, tags []string
	for _, a := range all {
		if !ring[a.key] {
			continue
		}
		if m.Title == "" {
			m.Title = a.title
			body = append(body, a.body)
		} else {
			body = append(body, a.title+". "+a.body)
		}
		tags = append(tags, a.key)
	}
	b := []rune(strings.Join(body, "\n"))
	if len(b) > 900 { // a push message holds about 4 KB
		b = append(b[:900], '…')
	}
	m.Body, m.Tag = string(b), strings.Join(tags, "+")
	return m
}

// lastSpray is the day of the newest spraying already done.
func (s *Server) lastSpray(d data) *time.Time {
	var last *time.Time
	for _, e := range d.journal {
		if day := s.civil(e.Start); e.Kind == journal.Protection && !e.Start.After(d.now) && (last == nil || day.After(*last)) {
			last = &day
		}
	}
	return last
}

// alerts lists the current warnings, the most urgent first.
func (s *Server) alerts(d data, f forecast.Forecast, places []place, lang string) []alert {
	out := s.diseaseAlerts(s.buildToday(d, lang, f, places...), lang)
	if a := s.frostAlert(d, f, lang); a != nil {
		out = append(out, *a)
	}
	sort.SliceStable(out, func(i, j int) bool {
		a, b := out[i], out[j]
		if a.stage != b.stage {
			return a.stage > b.stage
		}
		if a.level != b.level {
			return a.level > b.level
		}
		return a.actBy.Before(b.actBy)
	})
	return out
}

// diseaseAlerts gives one warning per disease that asks for a measure: today's
// advice, or else the one expected from the forecast.
func (s *Server) diseaseAlerts(t TodayJSON, lang string) []alert {
	T := func(key string, kv ...any) string { return s.Catalog.T(lang, i18n.M(key, kv...)) }
	today := s.civil(t.Date)
	ps := t.Places
	if len(ps) == 0 {
		ps = []PlaceTodayJSON{{Risks: t.Risks, ActionKind: t.ActionKind, ActionTitle: t.ActionTitle, ActionReason: t.ActionReason,
			Outlook: t.Outlook, actionDisease: t.actionDisease}}
	}
	type found struct {
		alert
		varieties []string
	}
	byDisease := map[string]*found{}
	var order []string
	add := func(a alert, variety string) {
		b := byDisease[a.key]
		if b == nil {
			b = &found{alert: a}
			byDisease[a.key] = b
			order = append(order, a.key)
		} else if a.stage > b.stage || a.stage == b.stage && (a.level > b.level || a.level == b.level && a.actBy.Before(b.actBy)) {
			b.alert = a
		}
		for _, v := range b.varieties {
			if strings.EqualFold(v, variety) {
				return
			}
		}
		b.varieties = append(b.varieties, variety)
	}
	all := map[string]bool{}
	for _, p := range ps {
		all[strings.ToLower(p.Variety)] = true
		if p.actionDisease != "" && (p.ActionKind == string(journal.Protection) || p.ActionKind == string(journal.GreenPruning)) {
			level := "medium"
			for _, r := range p.Risks {
				if r.Disease == p.actionDisease {
					level = r.Level
				}
			}
			add(alert{key: p.actionDisease, level: levelRank[level], stage: stageNow, date: today, actBy: today,
				title: T("push.disease.title", "disease", T("disease."+p.actionDisease), "level", T("level."+level), "day", s.dayName(today, today, lang)),
				body:  p.ActionTitle.Text + ". " + p.ActionReason.Text}, p.Variety)
		}
		if p.Outlook == nil || p.Outlook.Warning == nil || p.Outlook.Warning.ActionKind == "monitor" {
			continue
		}
		w := p.Outlook.Warning
		date, err1 := time.Parse(time.DateOnly, w.Date)
		actBy, err2 := time.Parse(time.DateOnly, w.ActBy)
		if err1 != nil || err2 != nil {
			continue
		}
		body := w.ActionTitle.Text + ".\n" + T("push.act_by", "day", s.dayName(actBy, today, lang))
		if w.Window != nil {
			from, err1 := time.Parse(windowLayout, w.Window.From)
			to, err2 := time.Parse(windowLayout, w.Window.To)
			if err1 == nil && err2 == nil {
				body += "\n" + T("push.window", "day", s.dayName(from.Truncate(24*time.Hour), today, lang), "from", from.Hour(), "to", to.Hour())
			}
		}
		add(alert{key: w.Disease, level: levelRank[w.Level], stage: stageForecast, date: date, actBy: actBy,
			title: T("push.disease.title", "disease", T("disease."+w.Disease), "level", T("level."+w.Level), "day", s.dayName(date, today, lang)),
			body:  body}, p.Variety)
	}
	var out []alert
	for _, k := range order {
		b := byDisease[k]
		if len(b.varieties) < len(all) { // not all of them: say which
			b.body += "\n" + T("push.varieties", "names", strings.Join(b.varieties, ", "))
		}
		out = append(out, b.alert)
	}
	return out
}

// dayName: today, tomorrow, or the weekday with the date.
func (s *Server) dayName(day, today time.Time, lang string) string {
	switch day.Sub(today) {
	case 0:
		return s.Catalog.T(lang, i18n.M("push.today"))
	case 24 * time.Hour:
		return s.Catalog.T(lang, i18n.M("push.tomorrow"))
	}
	return s.Catalog.T(lang, i18n.M("push.date", "weekday", s.Catalog.T(lang, i18n.M("weekday."+strconv.Itoa(int(day.Weekday())))),
		"day", day.Day(), "month", int(day.Month())))
}

// frostState is the state of the vine that decides how much frost it stands,
// from the phenophases logged this year (frostStage in weather.dart).
func (s *Server) frostState(d data) (state string, limitC float64) {
	today := s.civil(d.now)
	var last *journal.Entry
	for i := range d.journal {
		e := &d.journal[i]
		if day := s.civil(e.Start); e.Phenophase == "" || day.Year() != today.Year() || day.After(today) {
			continue
		}
		if last == nil || e.Start.After(last.Start) {
			last = e
		}
	}
	m := today.Month()
	switch {
	case last == nil && m >= time.March && m <= time.May:
		return "swelling", frostSwellingC
	case last == nil, last.Phenophase == advice.PhaseHarvest && m >= time.November:
		return "dormant", frostDormantC
	case last.Phenophase == advice.PhaseHarvest:
		return "autumn", frostGrowingC
	}
	return "growing", frostGrowingC
}

// frostAlert is the first frosty day ahead that can harm the vine, or nil.
func (s *Server) frostAlert(d data, f forecast.Forecast, lang string) *alert {
	state, limit := s.frostState(d)
	today := s.civil(d.now)
	for _, day := range f.Days {
		date, tMin := s.civil(day.Date), day.TMinC
		if date.Before(today) {
			continue
		}
		if date.Equal(today) { // this morning is over: only the hours still to come
			tMin = math.Inf(1)
			for _, h := range f.Hours {
				if s.civil(h.TS).Equal(today) && h.TS.Add(time.Hour).After(d.now) && h.TempC < tMin {
					tMin = h.TempC
				}
			}
		}
		if tMin > limit {
			continue
		}
		stage := stageForecast
		if date.Sub(today) <= 24*time.Hour {
			stage = stageNow
		}
		T := func(key string, kv ...any) string { return s.Catalog.T(lang, i18n.M(key, kv...)) }
		temp := strings.Replace(strconv.FormatFloat(math.Round(tMin*10)/10+0, 'f', 1, 64), ".", T("number.decimal"), 1)
		return &alert{key: alertFrost, level: levelRank["high"], stage: stage, date: date, actBy: date,
			title: T("push.frost.title", "day", s.dayName(date, today, lang), "temp", temp),
			body:  T("push.frost." + state)}
	}
	return nil
}
