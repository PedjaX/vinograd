// Package ingest moves data from FieldClimate into the archive and the database:
// a one-time backfill of the station's whole history, then a pull every few minutes.
// Every raw response is archived before it is parsed, so the database can always
// be rebuilt from the archive (Reimport).
package ingest

import (
	"context"
	"fmt"
	"io/fs"
	"log"
	"os"
	"path/filepath"
	"strings"
	"time"

	"vinograd/backend/internal/archive"
	"vinograd/backend/internal/fieldclimate"
	"vinograd/backend/internal/store"
)

// Source is the part of the FieldClimate client ingest needs (fakeable in tests).
type Source interface {
	UserStations(ctx context.Context) ([]fieldclimate.Station, []byte, error)
	DataRange(ctx context.Context, station string, g fieldclimate.Group, from, to time.Time) ([]byte, error)
}

// Ingester ties the source, the archive and the database together.
type Ingester struct {
	Src     Source
	Archive *archive.Store
	DB      *store.Store
	// Loc is the time zone of dates in FieldClimate responses (nil = UTC).
	Loc *time.Location
	// Window is the size of one backfill request (default 7 days).
	Window time.Duration
	// MaxHistory is how far back the backfill may go. FieldClimate only serves
	// the last 30 days of history ("Search history access is limited to 30 days
	// from today"), so the default is DefaultMaxHistory. Older data exists only
	// in our own archive, which is why the collector should run continuously.
	MaxHistory time.Duration
	Now        func() time.Time
	Log        *log.Logger

	// pausedUntil: FieldClimate refused because the daily request quota is used
	// up; no data requests until then.
	pausedUntil time.Time
}

func (in *Ingester) now() time.Time {
	if in.Now != nil {
		return in.Now()
	}
	return time.Now()
}

func (in *Ingester) logf(format string, a ...any) {
	if in.Log != nil {
		in.Log.Printf(format, a...)
	}
}

// SyncStations refreshes the station list in the database and returns it.
func (in *Ingester) SyncStations(ctx context.Context) ([]fieldclimate.Station, error) {
	sts, raw, err := in.Src.UserStations(ctx)
	if err != nil {
		return nil, err
	}
	for _, s := range sts {
		if err := in.Archive.Append(s.ID(), "/user/stations", raw, in.now()); err != nil {
			return nil, err
		}
		row := store.Station{ID: s.ID(), Name: s.Name.Custom}
		if row.Name == "" {
			row.Name = s.ID()
		}
		if c := s.Position.Geo.Coordinates; len(c) == 2 {
			lon, lat := c[0], c[1]
			row.Lat, row.Lon = &lat, &lon
		}
		alt := s.Position.Altitude
		row.AltitudeM = &alt
		row.MinDate = in.parseStationDate(s.Dates.MinDate)
		row.MaxDate = in.parseStationDate(s.Dates.MaxDate)
		if err := in.DB.UpsertStation(ctx, row); err != nil {
			return nil, err
		}
	}
	return sts, nil
}

func (in *Ingester) parseStationDate(s string) *time.Time {
	if s == "" {
		return nil
	}
	loc := in.Loc
	if loc == nil {
		loc = time.UTC
	}
	for _, l := range []string{"2006-01-02 15:04:05", time.RFC3339} {
		if t, err := time.ParseInLocation(l, s, loc); err == nil {
			return &t
		}
	}
	return nil
}

func (in *Ingester) store(ctx context.Context, station, path string, body []byte) (int64, error) {
	if err := in.Archive.Append(station, path, body, in.now()); err != nil {
		return 0, err
	}
	rs, skipped, err := fieldclimate.ParseDataReport(body, in.Loc)
	if err != nil {
		return 0, err
	}
	for _, sk := range skipped {
		in.logf("station %s: sensor entry skipped (%s): name=%q code=%s ch=%s, kept in the archive", station, sk.Reason, sk.Name, sk.Code, sk.Ch)
	}
	return in.DB.InsertMeasurements(ctx, station, toMeasurements(rs))
}

func toMeasurements(rs []fieldclimate.Reading) []store.Measurement {
	ms := make([]store.Measurement, len(rs))
	for i, r := range rs {
		ms[i] = store.Measurement{
			Sensor: store.Sensor{Code: r.Code, Ch: r.Ch, Name: r.Name, Unit: r.Unit, Derived: r.Derived},
			Agg:    r.Agg, TS: r.TS, Value: r.Value,
		}
	}
	return ms
}

// DefaultMaxHistory stays a day inside FieldClimate's 30-day history limit.
const DefaultMaxHistory = 29 * 24 * time.Hour

// historyLimited reports FieldClimate's "older than 30 days" refusal.
func historyLimited(err error) bool {
	apiErr, ok := err.(*fieldclimate.APIError)
	return ok && apiErr.Status == 403 && strings.Contains(strings.ToLower(apiErr.Body), "history access is limited")
}

// quotaReached reports FieldClimate's "Request quota was reached: 48/48":
// the account's daily number of requests per station is used up.
func quotaReached(err error) bool {
	apiErr, ok := err.(*fieldclimate.APIError)
	return ok && apiErr.Status == 403 && strings.Contains(strings.ToLower(apiErr.Body), "quota")
}

// QuotaPause is how long the collector waits after FieldClimate says the daily
// request quota is used up (every refused request may count too).
const QuotaPause = time.Hour

// Overlap: each pull starts this much before the newest stored value, so a
// sensor that reported a little late is not missed. Duplicates are ignored.
const Overlap = time.Hour

// Backfill imports raw history for one station from where the database ends
// (or from the station's first day) up to now, one window at a time. It is
// safe to stop and rerun: it resumes from the last stored measurement.
func (in *Ingester) Backfill(ctx context.Context, s fieldclimate.Station) (int64, error) {
	return in.fetchSince(ctx, s, 0)
}

// Pull fetches everything since the newest stored value of every station, in
// one request per station (more only after a break of over a week). This keeps
// the collector within FieldClimate's daily quota (48 requests per station on
// the basic plan) and fills any gap after the collector, the server or the
// network was down. A problem with one station does not stop the others.
func (in *Ingester) Pull(ctx context.Context, sts []fieldclimate.Station) error {
	for _, s := range sts {
		n, err := in.fetchSince(ctx, s, Overlap)
		if err != nil {
			in.logf("station %s: %v", s.ID(), err)
			continue
		}
		in.logf("station %s: %d new values", s.ID(), n)
	}
	return nil
}

// fetchSince fetches raw data from the newest stored value minus overlap.
func (in *Ingester) fetchSince(ctx context.Context, s fieldclimate.Station, overlap time.Duration) (int64, error) {
	window := in.Window
	if window <= 0 {
		window = 7 * 24 * time.Hour // FieldClimate serves at most 7 days of raw data per request
	}
	maxHist := in.MaxHistory
	if maxHist <= 0 {
		maxHist = DefaultMaxHistory
	}
	now := in.now()
	if now.Before(in.pausedUntil) {
		return 0, fmt.Errorf("daily FieldClimate request quota used up, waiting until %s", in.pausedUntil.Format("15:04"))
	}
	from, err := in.DB.LastMeasurement(ctx, s.ID())
	if err != nil {
		return 0, err
	}
	if from.IsZero() {
		if d := in.parseStationDate(s.Dates.MinDate); d != nil {
			from = *d
		} else {
			from = now.Add(-maxHist)
		}
	} else {
		from = from.Add(-overlap)
	}
	if from.Before(now.Add(-maxHist)) {
		from = now.Add(-maxHist)
	}
	var total int64
	for start := from; start.Before(now); start = start.Add(window) {
		end := start.Add(window)
		if end.After(now) {
			end = now
		}
		body, err := in.Src.DataRange(ctx, s.ID(), fieldclimate.Raw, start, end)
		if err != nil {
			if apiErr, ok := err.(*fieldclimate.APIError); ok && apiErr.Status == 204 {
				continue
			}
			if historyLimited(err) {
				// This window is older than the provider allows: skip ahead.
				in.logf("station %s: %s..%s is outside the 30-day history limit, skipped", s.ID(), start.Format(time.DateOnly), end.Format(time.DateOnly))
				continue
			}
			if quotaReached(err) {
				in.pausedUntil = now.Add(QuotaPause)
			}
			return total, fmt.Errorf("data %s %s..%s: %w", s.ID(), start.Format(time.DateOnly), end.Format(time.DateOnly), err)
		}
		if len(strings.TrimSpace(string(body))) == 0 {
			continue // no data in this window
		}
		n, err := in.store(ctx, s.ID(), fmt.Sprintf("/data/%s/raw/from/%d/to/%d", s.ID(), start.Unix(), end.Unix()), body)
		if err != nil {
			return total, err
		}
		total += n
		if window < now.Sub(from) { // several windows: show progress
			in.logf("station %s: %s..%s, %d new values", s.ID(), start.Format(time.DateOnly), end.Format(time.DateOnly), n)
		}
	}
	return total, nil
}

// Reimport rebuilds measurements from every archived /data response under root.
func (in *Ingester) Reimport(ctx context.Context, root string) (int64, error) {
	var total int64
	if _, err := os.Stat(root); os.IsNotExist(err) {
		return 0, nil
	}
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() || !strings.HasSuffix(p, ".ndjson.gz") {
			return err
		}
		rel, _ := filepath.Rel(root, p)
		station := strings.Split(filepath.ToSlash(rel), "/")[0]
		recs, err := archive.Read(p)
		if err != nil {
			return fmt.Errorf("%s: %w", p, err)
		}
		for _, r := range recs {
			if !strings.HasPrefix(r.Path, "/data/") {
				continue
			}
			rs, err := fieldclimate.ParseData(r.Body, in.Loc)
			if err != nil {
				return fmt.Errorf("%s %s: %w", p, r.Path, err)
			}
			if err := in.DB.EnsureStation(ctx, station); err != nil {
				return err
			}
			n, err := in.DB.InsertMeasurements(ctx, station, toMeasurements(rs))
			if err != nil {
				return err
			}
			total += n
		}
		return nil
	})
	return total, err
}
