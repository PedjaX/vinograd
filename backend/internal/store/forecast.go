package store

import (
	"context"
	"math"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/models"
)

// SaveForecast stores one forecast as it arrived (before any correction).
// The same forecast saved twice stays one row.
func (s *Store) SaveForecast(ctx context.Context, station string, r forecast.Run) error {
	if len(r.Hours) == 0 {
		return nil
	}
	first := r.Hours[0].TS.UTC()
	n := int(r.Hours[len(r.Hours)-1].TS.Sub(first)/time.Hour) + 1
	cols := make([][]float32, 4)
	for c := range cols {
		cols[c] = make([]float32, n)
		for i := range cols[c] {
			cols[c][i] = float32(math.NaN())
		}
	}
	for _, h := range r.Hours {
		i := int(h.TS.Sub(first) / time.Hour)
		if i < 0 || i >= n {
			continue
		}
		cols[0][i], cols[1][i], cols[2][i], cols[3][i] = float32(h.TempC), float32(h.RH), float32(h.RainMM), float32(h.WindMS)
	}
	_, err := s.DB.Exec(ctx, `
INSERT INTO forecast_runs (station_id, issued_at, source, first_hour, temp_c, rh, rain_mm, wind_ms)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8) ON CONFLICT DO NOTHING`,
		station, r.IssuedAt.UTC(), r.Source, first, cols[0], cols[1], cols[2], cols[3])
	return err
}

// LastForecast is when the newest stored forecast was fetched (zero if none).
func (s *Store) LastForecast(ctx context.Context, station string) (time.Time, error) {
	var t *time.Time
	err := s.DB.QueryRow(ctx, `SELECT max(issued_at) FROM forecast_runs WHERE station_id = $1`, station).Scan(&t)
	if err != nil || t == nil {
		return time.Time{}, err
	}
	return *t, nil
}

// Forecasts returns the stored forecasts for a source, fetched since a time, oldest first.
func (s *Store) Forecasts(ctx context.Context, station, source string, since time.Time) ([]forecast.Run, error) {
	rows, err := s.DB.Query(ctx, `
SELECT issued_at, first_hour, temp_c, rh, rain_mm, wind_ms FROM forecast_runs
WHERE station_id = $1 AND source = $2 AND issued_at >= $3 ORDER BY issued_at`, station, source, since.UTC())
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []forecast.Run
	for rows.Next() {
		r := forecast.Run{Source: source}
		var first time.Time
		var temp, rh, rain, wind []float32
		if err := rows.Scan(&r.IssuedAt, &first, &temp, &rh, &rain, &wind); err != nil {
			return nil, err
		}
		for i := range temp {
			h := models.NaNHour(first.UTC().Add(time.Duration(i) * time.Hour))
			h.TempC, h.RH, h.RainMM, h.WindMS, h.Forecast = float64(temp[i]), float64(rh[i]), float64(rain[i]), float64(wind[i]), true
			r.Hours = append(r.Hours, h)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}
