// Package store is the PostgreSQL layer: schema migrations and the queries the
// collector and the API need.
package store

import (
	"context"
	"embed"
	"fmt"
	"io/fs"
	"sort"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

//go:embed migrations/*.sql
var migrations embed.FS

// Store wraps a connection pool.
type Store struct {
	DB *pgxpool.Pool
}

// Open connects to the database given by url (e.g. postgres://user:pass@host/db).
func Open(ctx context.Context, url string) (*Store, error) {
	pool, err := pgxpool.New(ctx, url)
	if err != nil {
		return nil, err
	}
	if err := pool.Ping(ctx); err != nil {
		pool.Close()
		return nil, fmt.Errorf("store: connect: %w", err)
	}
	return &Store{DB: pool}, nil
}

// Close releases the pool.
func (s *Store) Close() { s.DB.Close() }

// Migrate applies every migration that has not run yet, each in its own transaction.
func (s *Store) Migrate(ctx context.Context) error {
	if _, err := s.DB.Exec(ctx, `CREATE TABLE IF NOT EXISTS schema_migrations (name text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())`); err != nil {
		return err
	}
	names, err := fs.Glob(migrations, "migrations/*.sql")
	if err != nil {
		return err
	}
	sort.Strings(names)
	for _, n := range names {
		var done bool
		if err := s.DB.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM schema_migrations WHERE name = $1)`, n).Scan(&done); err != nil {
			return err
		}
		if done {
			continue
		}
		sql, err := migrations.ReadFile(n)
		if err != nil {
			return err
		}
		err = pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
			if _, err := tx.Exec(ctx, string(sql)); err != nil {
				return err
			}
			_, err := tx.Exec(ctx, `INSERT INTO schema_migrations (name) VALUES ($1)`, n)
			return err
		})
		if err != nil {
			return fmt.Errorf("store: migration %s: %w", n, err)
		}
	}
	return nil
}

// Station is a weather station row.
type Station struct {
	ID        string
	Name      string
	Lat, Lon  *float64
	AltitudeM *float64
	MinDate   *time.Time
	MaxDate   *time.Time
}

// UpsertStation creates or refreshes a station.
func (s *Store) UpsertStation(ctx context.Context, st Station) error {
	_, err := s.DB.Exec(ctx, `
INSERT INTO stations (id, name, lat, lon, altitude_m, min_date, max_date, updated_at)
VALUES ($1, $2, $3, $4, $5, $6, $7, now())
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name, lat = EXCLUDED.lat, lon = EXCLUDED.lon, altitude_m = EXCLUDED.altitude_m,
  min_date = EXCLUDED.min_date, max_date = EXCLUDED.max_date, updated_at = now()`,
		st.ID, st.Name, st.Lat, st.Lon, st.AltitudeM, st.MinDate, st.MaxDate)
	return err
}

// Sensor describes one sensor channel on a station.
type Sensor struct {
	Code, Ch   int
	Name, Unit string
	// Derived marks a value calculated by FieldClimate (e.g. ET0) with no code/ch.
	Derived bool
}

// Key is the sensor id used in measurements: "code:ch", or "calc:<name>" for derived values.
func (s Sensor) Key() string {
	if s.Derived {
		return "calc:" + strings.ToLower(strings.Join(strings.Fields(s.Name), "_"))
	}
	return fmt.Sprintf("%d:%d", s.Code, s.Ch)
}

// Measurement is one value of one aggregate of one sensor at one time.
type Measurement struct {
	Sensor Sensor
	Agg    string
	TS     time.Time
	Value  float64
}

// InsertMeasurements stores measurements; values already present are left unchanged.
// It returns how many rows were new.
func (s *Store) InsertMeasurements(ctx context.Context, stationID string, ms []Measurement) (int64, error) {
	if len(ms) == 0 {
		return 0, nil
	}
	var inserted int64
	err := pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		seen := map[string]bool{}
		b := &pgx.Batch{}
		for _, m := range ms {
			if k := m.Sensor.Key(); !seen[k] {
				seen[k] = true
				b.Queue(`INSERT INTO sensors (station_id, sensor, code, ch, name, unit) VALUES ($1,$2,$3,$4,$5,$6)
ON CONFLICT (station_id, sensor) DO UPDATE SET name = EXCLUDED.name, unit = EXCLUDED.unit`,
					stationID, k, m.Sensor.Code, m.Sensor.Ch, m.Sensor.Name, m.Sensor.Unit)
			}
		}
		for _, m := range ms {
			b.Queue(`INSERT INTO measurements (station_id, sensor, agg, ts, value) VALUES ($1,$2,$3,$4,$5) ON CONFLICT DO NOTHING`,
				stationID, m.Sensor.Key(), m.Agg, m.TS.UTC(), m.Value)
		}
		br := tx.SendBatch(ctx, b)
		for i := 0; i < b.Len(); i++ {
			tag, err := br.Exec()
			if err != nil {
				br.Close()
				return err
			}
			if strings.HasPrefix(tag.String(), "INSERT") && i >= len(seen) {
				inserted += tag.RowsAffected()
			}
		}
		return br.Close()
	})
	return inserted, err
}

// LastMeasurement returns the newest measurement time for a station (zero if none).
func (s *Store) LastMeasurement(ctx context.Context, stationID string) (time.Time, error) {
	var t *time.Time
	err := s.DB.QueryRow(ctx, `SELECT max(ts) FROM measurements WHERE station_id = $1`, stationID).Scan(&t)
	if err != nil || t == nil {
		return time.Time{}, err
	}
	return *t, nil
}

// CountMeasurements returns the number of stored measurements for a station.
func (s *Store) CountMeasurements(ctx context.Context, stationID string) (int64, error) {
	var n int64
	err := s.DB.QueryRow(ctx, `SELECT count(*) FROM measurements WHERE station_id = $1`, stationID).Scan(&n)
	return n, err
}

// EnsureStation creates a station row with just its id if it does not exist yet.
func (s *Store) EnsureStation(ctx context.Context, id string) error {
	_, err := s.DB.Exec(ctx, `INSERT INTO stations (id, name) VALUES ($1, $1) ON CONFLICT (id) DO NOTHING`, id)
	return err
}
