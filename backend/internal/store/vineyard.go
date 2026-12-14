package store

import (
	"context"
	"encoding/json"
	"errors"
	"strings"

	"github.com/jackc/pgx/v5"
)

// Row is one row of vines in a planting (parcel). Rows are numbered by their order.
type Row struct {
	Variety     string   // "" = not entered
	LengthM     float64  // row length in metres, 0 = vines × vine spacing
	Vines       *int     // nil = computed from length and the parcel's vine spacing
	Orientation string   // ns, nesw, ew, senw or ""
	ElevStartM  *float64 // elevation at the start of the row, m above sea level
	ElevEndM    *float64
	Missing     int         // empty places (vines pulled out); the row keeps its length
	Line        [][2]LatLon // parts of the row on the map (start, end); nil = not drawn
}

// LatLon is a WGS84 position, stored as [lat, lon].
type LatLon [2]float64

// Cadastral is one cadastral parcel a planting lies on.
type Cadastral struct {
	Municipality string // katastarska opština
	Number       string // broj parcele
	AreaM2       float64
	Lat, Lon     *float64
}

// ParcelDetail is one planting (a vineyard in the app: table parcels) with its
// cadastral parcels, spacing, varieties and rows.
type ParcelDetail struct {
	ID           int64
	Name         string
	Cadastral    []Cadastral
	RowSpacingM  float64 // distance between rows
	VineSpacingM float64 // usual distance between vines in a row, 0 = not entered
	Varieties    []string
	Rows         []Row
	Main         bool // the station's parcel: holds the journal
	PlantedYear  *int // year the vines were planted, nil = not entered

	// Shape of the planting (all optional).
	Boundary       []LatLon // outline of the vines, not of the cadastral parcel
	BoundaryMode   string   // walk, satellite, manual or ""
	RowBearingDeg  *float64 // direction of a row from start to end, degrees from north
	HeadlandStartM float64  // free space for turning at the start of the rows
	HeadlandEndM   float64
	PassageAtM     *float64 // passage across the rows: distance from the start of the rows
	PassageWidthM  *float64
}

// Vineyard is the whole holding (table vineyards) with all plantings.
type Vineyard struct {
	ID      int64
	Name    string
	Parcels []ParcelDetail
}

// ErrMainParcel: the only parcel holds the station and the journal and cannot be deleted.
var ErrMainParcel = errors.New("store: the last parcel cannot be deleted")

// ErrNotFound: no such parcel in this vineyard.
var ErrNotFound = errors.New("store: parcel not found")

// Vineyard loads a vineyard with all parcels and rows, in the order they were added.
func (s *Store) Vineyard(ctx context.Context, vineyardID int64) (Vineyard, error) {
	v := Vineyard{ID: vineyardID}
	if err := s.DB.QueryRow(ctx, `SELECT name FROM vineyards WHERE id = $1`, vineyardID).Scan(&v.Name); err != nil {
		return v, err
	}
	rows, err := s.DB.Query(ctx, `
SELECT id, name, row_spacing_m, vine_spacing_m, station_id IS NOT NULL,
       boundary, boundary_mode, row_bearing_deg, headland_start_m, headland_end_m, passage_at_m, passage_width_m, planted_year
FROM parcels WHERE vineyard_id = $1 ORDER BY id`, vineyardID)
	if err != nil {
		return v, err
	}
	for rows.Next() {
		var p ParcelDetail
		var spacing, vine *float64
		var boundary []byte
		if err := rows.Scan(&p.ID, &p.Name, &spacing, &vine, &p.Main, &boundary, &p.BoundaryMode, &p.RowBearingDeg,
			&p.HeadlandStartM, &p.HeadlandEndM, &p.PassageAtM, &p.PassageWidthM, &p.PlantedYear); err != nil {
			rows.Close()
			return v, err
		}
		if len(boundary) > 0 {
			if err := json.Unmarshal(boundary, &p.Boundary); err != nil {
				rows.Close()
				return v, err
			}
		}
		if spacing != nil {
			p.RowSpacingM = *spacing
		}
		if vine != nil {
			p.VineSpacingM = *vine
		}
		v.Parcels = append(v.Parcels, p)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return v, err
	}
	for i := range v.Parcels {
		p := &v.Parcels[i]
		r, err := s.DB.Query(ctx, `SELECT v.name FROM blocks b JOIN varieties v ON v.id = b.variety_id WHERE b.parcel_id = $1 ORDER BY b.id`, p.ID)
		if err != nil {
			return v, err
		}
		if p.Varieties, err = pgx.CollectRows(r, pgx.RowTo[string]); err != nil {
			return v, err
		}
		r, err = s.DB.Query(ctx, `
SELECT municipality, number, coalesce(area_m2, 0), lat, lon FROM cadastral_parcels WHERE parcel_id = $1 ORDER BY position`, p.ID)
		if err != nil {
			return v, err
		}
		p.Cadastral, err = pgx.CollectRows(r, func(row pgx.CollectableRow) (Cadastral, error) {
			var c Cadastral
			return c, row.Scan(&c.Municipality, &c.Number, &c.AreaM2, &c.Lat, &c.Lon)
		})
		if err != nil {
			return v, err
		}
		r, err = s.DB.Query(ctx, `
SELECT coalesce(v.name, ''), coalesce(r.length_m, 0), r.vines, r.orientation, r.elev_start_m, r.elev_end_m, r.missing, r.line
FROM vine_rows r LEFT JOIN varieties v ON v.id = r.variety_id
WHERE r.parcel_id = $1 ORDER BY r.position`, p.ID)
		if err != nil {
			return v, err
		}
		p.Rows, err = pgx.CollectRows(r, func(row pgx.CollectableRow) (Row, error) {
			var x Row
			var vines, missing *int32
			var line []byte
			err := row.Scan(&x.Variety, &x.LengthM, &vines, &x.Orientation, &x.ElevStartM, &x.ElevEndM, &missing, &line)
			if err == nil && len(line) > 0 {
				err = json.Unmarshal(line, &x.Line)
			}
			if missing != nil {
				x.Missing = int(*missing)
			}
			if vines != nil {
				n := int(*vines)
				x.Vines = &n
			}
			return x, err
		})
		if err != nil {
			return v, err
		}
	}
	return v, nil
}

// RenameVineyard changes the vineyard name.
func (s *Store) RenameVineyard(ctx context.Context, vineyardID int64, name string) error {
	_, err := s.DB.Exec(ctx, `UPDATE vineyards SET name = $2 WHERE id = $1`, vineyardID, name)
	return err
}

// SaveParcel adds a parcel (ID 0) or replaces one of the vineyard, with its
// rows. Varieties of the rows are added to the parcel's varieties.
// It returns the parcel ID.
func (s *Store) SaveParcel(ctx context.Context, vineyardID int64, p ParcelDetail) (int64, error) {
	varieties := []string{}
	seen := map[string]bool{}
	for _, v := range p.Varieties {
		if k := strings.ToLower(v); v != "" && !seen[k] {
			seen[k] = true
			varieties = append(varieties, v)
		}
	}
	for _, r := range p.Rows {
		if k := strings.ToLower(r.Variety); r.Variety != "" && !seen[k] {
			seen[k] = true
			varieties = append(varieties, r.Variety)
		}
	}
	opt := func(v float64) *float64 {
		if v > 0 {
			return &v
		}
		return nil
	}
	var boundary []byte
	if len(p.Boundary) > 0 {
		var err error
		if boundary, err = json.Marshal(p.Boundary); err != nil {
			return 0, err
		}
	}
	id := p.ID
	err := pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		var user int64
		if err := tx.QueryRow(ctx, `SELECT user_id FROM vineyards WHERE id = $1`, vineyardID).Scan(&user); err != nil {
			return err
		}
		if id == 0 {
			if err := tx.QueryRow(ctx, `
INSERT INTO parcels (vineyard_id, name, row_spacing_m, vine_spacing_m) VALUES ($1, $2, $3, $4) RETURNING id`,
				vineyardID, p.Name, opt(p.RowSpacingM), opt(p.VineSpacingM)).Scan(&id); err != nil {
				return err
			}
		} else {
			tag, err := tx.Exec(ctx, `
UPDATE parcels SET name = $3, row_spacing_m = $4, vine_spacing_m = $5, rows = NULL, row_length_m = NULL
WHERE id = $1 AND vineyard_id = $2`,
				id, vineyardID, p.Name, opt(p.RowSpacingM), opt(p.VineSpacingM))
			if err != nil {
				return err
			}
			if tag.RowsAffected() == 0 {
				return ErrNotFound
			}
		}
		if _, err := tx.Exec(ctx, `
UPDATE parcels SET boundary = $2, boundary_mode = $3, row_bearing_deg = $4, headland_start_m = $5, headland_end_m = $6,
  passage_at_m = $7, passage_width_m = $8, planted_year = $9
WHERE id = $1`, id, boundary, p.BoundaryMode, p.RowBearingDeg, p.HeadlandStartM, p.HeadlandEndM, p.PassageAtM, p.PassageWidthM,
			p.PlantedYear); err != nil {
			return err
		}

		// Varieties: matched by name; a missing name removes its block
		// (journal entries stay, they belong to the parcel).
		if _, err := tx.Exec(ctx, `
UPDATE journal_entries SET block_id = NULL WHERE block_id IN (
  SELECT b.id FROM blocks b JOIN varieties v ON v.id = b.variety_id
  WHERE b.parcel_id = $1 AND NOT (v.name = ANY($2)))`, id, varieties); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
DELETE FROM blocks b USING varieties v
WHERE v.id = b.variety_id AND b.parcel_id = $1 AND NOT (v.name = ANY($2))`, id, varieties); err != nil {
			return err
		}
		ids := map[string]int64{}
		for _, name := range varieties {
			var variety int64
			if err := tx.QueryRow(ctx, `INSERT INTO varieties (user_id, name) VALUES ($1, $2) ON CONFLICT (user_id, name) DO UPDATE SET name = EXCLUDED.name RETURNING id`, user, name).Scan(&variety); err != nil {
				return err
			}
			ids[strings.ToLower(name)] = variety
			if _, err := tx.Exec(ctx, `
INSERT INTO blocks (parcel_id, variety_id) SELECT $1, $2
WHERE NOT EXISTS (SELECT 1 FROM blocks WHERE parcel_id = $1 AND variety_id = $2)`, id, variety); err != nil {
				return err
			}
		}

		if _, err := tx.Exec(ctx, `DELETE FROM cadastral_parcels WHERE parcel_id = $1`, id); err != nil {
			return err
		}
		for i, c := range p.Cadastral {
			if _, err := tx.Exec(ctx, `
INSERT INTO cadastral_parcels (parcel_id, position, municipality, number, area_m2, lat, lon)
VALUES ($1, $2, $3, $4, $5, $6, $7)`, id, i+1, c.Municipality, c.Number, opt(c.AreaM2), c.Lat, c.Lon); err != nil {
				return err
			}
		}
		if _, err := tx.Exec(ctx, `DELETE FROM vine_rows WHERE parcel_id = $1`, id); err != nil {
			return err
		}
		for i, r := range p.Rows {
			var variety *int64
			if v, ok := ids[strings.ToLower(r.Variety)]; ok && r.Variety != "" {
				variety = &v
			}
			var line []byte
			if len(r.Line) > 0 {
				var err error
				if line, err = json.Marshal(r.Line); err != nil {
					return err
				}
			}
			if _, err := tx.Exec(ctx, `
INSERT INTO vine_rows (parcel_id, position, variety_id, length_m, vines, orientation, elev_start_m, elev_end_m, missing, line)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)`, id, i+1, variety, opt(r.LengthM), r.Vines, r.Orientation, r.ElevStartM, r.ElevEndM,
				r.Missing, line); err != nil {
				return err
			}
		}
		return nil
	})
	return id, err
}

// DeleteParcel removes a parcel and its rows. The station's parcel holds the
// journal and phenophases: when it is deleted, the station and the journal move
// to the remaining parcel with the lowest id. The last parcel cannot be deleted.
func (s *Store) DeleteParcel(ctx context.Context, vineyardID, id int64) error {
	return pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		var station *string
		var journal bool
		err := tx.QueryRow(ctx, `SELECT station_id, EXISTS (SELECT 1 FROM journal_entries WHERE parcel_id = $1)
FROM parcels WHERE id = $1 AND vineyard_id = $2 FOR UPDATE`, id, vineyardID).Scan(&station, &journal)
		if errors.Is(err, pgx.ErrNoRows) {
			return ErrNotFound
		}
		if err != nil {
			return err
		}
		if station != nil || journal {
			var heir int64
			err := tx.QueryRow(ctx, `SELECT id FROM parcels WHERE vineyard_id = $1 AND id <> $2 ORDER BY id LIMIT 1`,
				vineyardID, id).Scan(&heir)
			if errors.Is(err, pgx.ErrNoRows) {
				return ErrMainParcel
			}
			if err != nil {
				return err
			}
			// The blocks (varieties) of the deleted parcel go away with it.
			if _, err := tx.Exec(ctx, `UPDATE journal_entries SET parcel_id = $1, block_id = NULL WHERE parcel_id = $2`, heir, id); err != nil {
				return err
			}
			if station != nil {
				if _, err := tx.Exec(ctx, `UPDATE parcels SET station_id = NULL WHERE id = $1`, id); err != nil {
					return err
				}
				if _, err := tx.Exec(ctx, `UPDATE parcels SET station_id = $1 WHERE id = $2`, *station, heir); err != nil {
					return err
				}
			}
		}
		// Work done only in the deleted parcel goes with it; other entries no
		// longer name its varieties.
		if _, err := tx.Exec(ctx, `
DELETE FROM journal_entries j
WHERE j.parcel_id IN (SELECT id FROM parcels WHERE vineyard_id = $2) AND jsonb_array_length(j.places) > 0
  AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(j.places) x WHERE (x->>'vineyard')::bigint <> $1)`, id, vineyardID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
UPDATE journal_entries j SET places = COALESCE((SELECT jsonb_agg(x) FROM jsonb_array_elements(j.places) x WHERE (x->>'vineyard')::bigint <> $1), '[]'::jsonb)
WHERE j.parcel_id IN (SELECT id FROM parcels WHERE vineyard_id = $2) AND j.places @> jsonb_build_array(jsonb_build_object('vineyard', $1::bigint))`,
			id, vineyardID); err != nil {
			return err
		}
		_, err = tx.Exec(ctx, `DELETE FROM parcels WHERE id = $1 AND vineyard_id = $2`, id, vineyardID)
		return err
	})
}
