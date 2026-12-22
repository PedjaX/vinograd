package store

import (
	"context"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"

	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
)

// RiskKey is one disease of one variety in one vineyard on one day.
type RiskKey struct {
	Vineyard int64
	Variety  string // see NewRiskKey
	Disease  string
	Day      string // YYYY-MM-DD, vineyard's local date
}

// NewRiskKey makes the key; the case of the variety name does not matter.
func NewRiskKey(p journal.Place, disease string, day time.Time) RiskKey {
	return RiskKey{Vineyard: p.Vineyard, Variety: strings.ToLower(strings.TrimSpace(p.Variety)), Disease: disease, Day: day.Format(time.DateOnly)}
}

// SaveRisks records the risk shown on a day; the highest level of the day stays.
func (s *Store) SaveRisks(ctx context.Context, risks map[RiskKey]models.DayRisk) error {
	return pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		for k, r := range risks {
			if _, err := tx.Exec(ctx, `
INSERT INTO risk_days (parcel_id, variety, disease, day, level, fresh) VALUES ($1, $2, $3, $4::text::date, $5, $6)
ON CONFLICT (parcel_id, variety, disease, day) DO UPDATE SET
  level = greatest(risk_days.level, EXCLUDED.level), fresh = risk_days.fresh OR EXCLUDED.fresh`,
				k.Vineyard, k.Variety, k.Disease, k.Day, int16(r.Level), r.Fresh); err != nil {
				return err
			}
		}
		return nil
	})
}

// Risks returns the recorded risk of all parcels of a holding since a day.
func (s *Store) Risks(ctx context.Context, vineyardID int64, since time.Time) (map[RiskKey]models.DayRisk, error) {
	rows, err := s.DB.Query(ctx, `
SELECT r.parcel_id, r.variety, r.disease, r.day::text, r.level, r.fresh
FROM risk_days r JOIN parcels p ON p.id = r.parcel_id
WHERE p.vineyard_id = $1 AND r.day >= $2::text::date`, vineyardID, since.Format(time.DateOnly))
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[RiskKey]models.DayRisk{}
	for rows.Next() {
		var k RiskKey
		var level int16
		var fresh bool
		if err := rows.Scan(&k.Vineyard, &k.Variety, &k.Disease, &k.Day, &level, &fresh); err != nil {
			return nil, err
		}
		out[k] = models.DayRisk{Level: models.Level(level), Fresh: fresh}
	}
	return out, rows.Err()
}
