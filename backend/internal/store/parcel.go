package store

import (
	"context"
	"encoding/json"
	"errors"
	"strconv"
	"time"

	"github.com/jackc/pgx/v5"

	"vinograd/backend/internal/journal"
)

// Parcel is what the app shows on the parcel screen.
type Parcel struct {
	ID           int64
	Name         string
	StationID    string
	Rows         int
	RowLengthM   float64
	RowSpacingM  float64
	VineSpacingM float64 // 0 = not entered
	Varieties    []string
	// Cadastral municipality and parcel number (katastarska opština, broj parcele).
	CadastralMunicipality string
	CadastralNumber       string
	// ParcelLat/ParcelLon is the parcel position entered by the user (from Google Maps).
	ParcelLat, ParcelLon *float64
	Lat, Lon             *float64 // station position, for the forecast
}

// Position is where the vineyard is: the station if it reports a position,
// otherwise the coordinates the user entered.
func (p Parcel) Position() (lat, lon *float64) {
	if p.Lat != nil && p.Lon != nil {
		return p.Lat, p.Lon
	}
	return p.ParcelLat, p.ParcelLon
}

// Default names for the first parcel; the user can change them later in the app.
const (
	defaultUserEmail  = "vlasnik@vinograd.local"
	defaultVineyard   = "Moj vinograd"
	defaultParcelName = "Moj vinograd"
)

var defaultVarieties = []string{"Sremska zelenika", "Panonija"}

// EnsureParcel returns the parcel watched by a station, creating the owner,
// vineyard, parcel and variety blocks the first time (single-user setup).
func (s *Store) EnsureParcel(ctx context.Context, stationID string) (Parcel, error) {
	if p, err := s.parcelFor(ctx, stationID); err == nil {
		return p, nil
	} else if !errors.Is(err, pgx.ErrNoRows) {
		return Parcel{}, err
	}
	err := pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		var user, vineyard, parcel int64
		if err := tx.QueryRow(ctx, `INSERT INTO users (email) VALUES ($1) ON CONFLICT (email) DO UPDATE SET email = EXCLUDED.email RETURNING id`, defaultUserEmail).Scan(&user); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `UPDATE stations SET user_id = $1 WHERE id = $2 AND user_id IS NULL`, user, stationID); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `INSERT INTO vineyards (user_id, name) VALUES ($1, $2) RETURNING id`, user, defaultVineyard).Scan(&vineyard); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `INSERT INTO parcels (vineyard_id, name, station_id) VALUES ($1, $2, $3) RETURNING id`, vineyard, defaultParcelName, stationID).Scan(&parcel); err != nil {
			return err
		}
		for _, v := range defaultVarieties {
			var variety int64
			if err := tx.QueryRow(ctx, `INSERT INTO varieties (user_id, name) VALUES ($1, $2) ON CONFLICT (user_id, name) DO UPDATE SET name = EXCLUDED.name RETURNING id`, user, v).Scan(&variety); err != nil {
				return err
			}
			if _, err := tx.Exec(ctx, `INSERT INTO blocks (parcel_id, variety_id) VALUES ($1, $2)`, parcel, variety); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		return Parcel{}, err
	}
	return s.parcelFor(ctx, stationID)
}

func (s *Store) parcelFor(ctx context.Context, stationID string) (Parcel, error) {
	var p Parcel
	var rows *int32
	var length, spacing, vine *float64
	err := s.DB.QueryRow(ctx, `
SELECT p.id, p.name, p.station_id, p.rows, p.row_length_m, p.row_spacing_m, p.vine_spacing_m,
       p.cadastral_municipality, p.cadastral_number, p.lat, p.lon, st.lat, st.lon
FROM parcels p JOIN stations st ON st.id = p.station_id
WHERE p.station_id = $1 ORDER BY p.id LIMIT 1`, stationID).Scan(&p.ID, &p.Name, &p.StationID, &rows, &length, &spacing, &vine,
		&p.CadastralMunicipality, &p.CadastralNumber, &p.ParcelLat, &p.ParcelLon, &p.Lat, &p.Lon)
	if err != nil {
		return Parcel{}, err
	}
	if rows != nil {
		p.Rows = int(*rows)
	}
	if length != nil {
		p.RowLengthM = *length
	}
	if spacing != nil {
		p.RowSpacingM = *spacing
	}
	if vine != nil {
		p.VineSpacingM = *vine
	}
	r, err := s.DB.Query(ctx, `SELECT v.name FROM blocks b JOIN varieties v ON v.id = b.variety_id WHERE b.parcel_id = $1 ORDER BY b.id`, p.ID)
	if err != nil {
		return Parcel{}, err
	}
	p.Varieties, err = pgx.CollectRows(r, pgx.RowTo[string])
	return p, err
}

// UpdateParcel saves the name, dimensions, location and varieties of a parcel.
// Varieties are matched by name: a new name adds a block, a missing name
// removes its block (journal entries stay, they belong to the parcel).
func (s *Store) UpdateParcel(ctx context.Context, p Parcel) error {
	var vine *float64
	if p.VineSpacingM > 0 {
		vine = &p.VineSpacingM
	}
	return pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		var user int64
		if err := tx.QueryRow(ctx, `
UPDATE parcels p SET name = $2, rows = $3, row_length_m = $4, row_spacing_m = $5, vine_spacing_m = $6,
       cadastral_municipality = $7, cadastral_number = $8, lat = $9, lon = $10
FROM vineyards v WHERE p.id = $1 AND v.id = p.vineyard_id RETURNING v.user_id`,
			p.ID, p.Name, p.Rows, p.RowLengthM, p.RowSpacingM, vine,
			p.CadastralMunicipality, p.CadastralNumber, p.ParcelLat, p.ParcelLon).Scan(&user); err != nil {
			return err
		}
		if p.Varieties == nil {
			return nil
		}
		if _, err := tx.Exec(ctx, `
UPDATE journal_entries SET block_id = NULL WHERE block_id IN (
  SELECT b.id FROM blocks b JOIN varieties v ON v.id = b.variety_id
  WHERE b.parcel_id = $1 AND NOT (v.name = ANY($2)))`, p.ID, p.Varieties); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
DELETE FROM blocks b USING varieties v
WHERE v.id = b.variety_id AND b.parcel_id = $1 AND NOT (v.name = ANY($2))`, p.ID, p.Varieties); err != nil {
			return err
		}
		for _, name := range p.Varieties {
			var variety int64
			if err := tx.QueryRow(ctx, `INSERT INTO varieties (user_id, name) VALUES ($1, $2) ON CONFLICT (user_id, name) DO UPDATE SET name = EXCLUDED.name RETURNING id`, user, name).Scan(&variety); err != nil {
				return err
			}
			if _, err := tx.Exec(ctx, `
INSERT INTO blocks (parcel_id, variety_id) SELECT $1, $2
WHERE NOT EXISTS (SELECT 1 FROM blocks WHERE parcel_id = $1 AND variety_id = $2)`, p.ID, variety); err != nil {
				return err
			}
		}
		return nil
	})
}

// ParcelBlockID is the BlockID used for journal entries that cover the whole parcel.
func ParcelBlockID(parcelID int64) string { return "parcel:" + strconv.FormatInt(parcelID, 10) }

// Journal returns all entries of a parcel, newest first.
func (s *Store) Journal(ctx context.Context, parcelID int64) ([]journal.Entry, error) {
	rows, err := s.DB.Query(ctx, `
SELECT id, kind, start_at, end_at, area_ha, target, phenophase, note, products
FROM journal_entries WHERE parcel_id = $1 ORDER BY start_at DESC, id DESC`, parcelID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []journal.Entry
	for rows.Next() {
		var id int64
		var kind string
		var end *time.Time
		var area *float64
		var products []byte
		e := journal.Entry{BlockID: ParcelBlockID(parcelID)}
		if err := rows.Scan(&id, &kind, &e.Start, &end, &area, &e.Target, &e.Phenophase, &e.Note, &products); err != nil {
			return nil, err
		}
		e.ID = strconv.FormatInt(id, 10)
		e.Kind = journal.Kind(kind)
		if end != nil {
			e.End = *end
		}
		if area != nil {
			e.AreaHa = *area
		}
		if err := json.Unmarshal(products, &e.Products); err != nil {
			return nil, err
		}
		out = append(out, e)
	}
	return out, rows.Err()
}

// AddJournal saves a new entry and returns its id. An entry that marks the
// start of a phenophase replaces an earlier mark of the same phase that year.
func (s *Store) AddJournal(ctx context.Context, parcelID int64, e journal.Entry) (string, error) {
	if e.BlockID == "" {
		e.BlockID = ParcelBlockID(parcelID)
	}
	if err := e.Validate(); err != nil {
		return "", err
	}
	products, err := json.Marshal(e.Products)
	if err != nil {
		return "", err
	}
	if e.Products == nil {
		products = []byte("[]")
	}
	var end *time.Time
	if !e.End.IsZero() {
		end = &e.End
	}
	var area *float64
	if e.AreaHa > 0 {
		area = &e.AreaHa
	}
	var id int64
	err = pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		if e.Phenophase != "" {
			if _, err := tx.Exec(ctx, `DELETE FROM journal_entries WHERE parcel_id = $1 AND phenophase = $2 AND extract(year FROM start_at) = $3`,
				parcelID, e.Phenophase, e.Start.Year()); err != nil {
				return err
			}
		}
		return tx.QueryRow(ctx, `
INSERT INTO journal_entries (parcel_id, kind, start_at, end_at, area_ha, target, phenophase, note, products)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id`,
			parcelID, string(e.Kind), e.Start, end, area, e.Target, e.Phenophase, e.Note, products).Scan(&id)
	})
	if err != nil {
		return "", err
	}
	return strconv.FormatInt(id, 10), nil
}

// DeleteJournal removes one entry of a parcel.
func (s *Store) DeleteJournal(ctx context.Context, parcelID int64, id string) error {
	n, err := strconv.ParseInt(id, 10, 64)
	if err != nil {
		return err
	}
	_, err = s.DB.Exec(ctx, `DELETE FROM journal_entries WHERE parcel_id = $1 AND id = $2`, parcelID, n)
	return err
}

// FirstStation returns the station to show when none is configured.
func (s *Store) FirstStation(ctx context.Context) (string, error) {
	var id string
	err := s.DB.QueryRow(ctx, `SELECT id FROM stations ORDER BY id LIMIT 1`).Scan(&id)
	return id, err
}
