package store

import (
	"context"

	"github.com/jackc/pgx/v5"

	"vinograd/backend/internal/journal"
)

const productCols = `id, code, name, category, unit, active_substance, copper_pct, n_pct, dose_ha, concentration_pct, phi_days, targets, recipe,
	p_pct, k_pct, ca_pct, mg_pct, s_pct, om_pct`

// Products returns the vineyard's preparations library, by category and name.
// The first time it fills the library with journal.DefaultLibrary.
func (s *Store) Products(ctx context.Context, vineyardID int64) ([]journal.LibraryProduct, error) {
	if err := s.seedProducts(ctx, vineyardID); err != nil {
		return nil, err
	}
	rows, err := s.DB.Query(ctx, `SELECT `+productCols+` FROM products WHERE vineyard_id = $1
ORDER BY array_position(ARRAY['bolesti','stetocine','prihrana','domaci','ostalo','djubrivo'], category), lower(name), id`, vineyardID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []journal.LibraryProduct{}
	for rows.Next() {
		var p journal.LibraryProduct
		var cat string
		if err := rows.Scan(&p.ID, &p.Code, &p.Name, &cat, &p.Unit, &p.ActiveSubstance, &p.CopperPct, &p.NPct, &p.DoseHa,
			&p.ConcentrationPct, &p.PHIDays, &p.Targets, &p.Recipe,
			&p.PPct, &p.KPct, &p.CaPct, &p.MgPct, &p.SPct, &p.OMPct); err != nil {
			return nil, err
		}
		p.Category = journal.Category(cat)
		if p.Targets == nil {
			p.Targets = []string{}
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func (s *Store) seedProducts(ctx context.Context, vineyardID int64) error {
	return pgx.BeginFunc(ctx, s.DB, func(tx pgx.Tx) error {
		var seeded, fertSeeded bool
		if err := tx.QueryRow(ctx, `SELECT products_seeded, fertilizers_seeded FROM vineyards WHERE id = $1 FOR UPDATE`,
			vineyardID).Scan(&seeded, &fertSeeded); err != nil || seeded && fertSeeded {
			return err
		}
		var add []journal.LibraryProduct
		if !seeded {
			add = append(add, journal.DefaultLibrary...)
		}
		if !fertSeeded {
			add = append(add, journal.DefaultFertilizers...)
		}
		for _, p := range add {
			if _, err := insertProduct(ctx, tx, vineyardID, p); err != nil {
				return err
			}
		}
		_, err := tx.Exec(ctx, `UPDATE vineyards SET products_seeded = true, fertilizers_seeded = true WHERE id = $1`, vineyardID)
		return err
	})
}

type querier interface {
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
}

func insertProduct(ctx context.Context, q querier, vineyardID int64, p journal.LibraryProduct) (int64, error) {
	if p.Targets == nil {
		p.Targets = []string{}
	}
	var id int64
	err := q.QueryRow(ctx, `
INSERT INTO products (vineyard_id, code, name, category, unit, active_substance, copper_pct, n_pct, dose_ha, concentration_pct, phi_days, targets, recipe,
                      p_pct, k_pct, ca_pct, mg_pct, s_pct, om_pct)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19) RETURNING id`,
		vineyardID, p.Code, p.Name, string(p.Category), p.Unit, p.ActiveSubstance, p.CopperPct, p.NPct, p.DoseHa,
		p.ConcentrationPct, p.PHIDays, p.Targets, p.Recipe, p.PPct, p.KPct, p.CaPct, p.MgPct, p.SPct, p.OMPct).Scan(&id)
	return id, err
}

// SaveProduct adds a preparation (ID 0) or changes one; it returns the id.
// The advice code of a built-in preparation is kept.
func (s *Store) SaveProduct(ctx context.Context, vineyardID int64, p journal.LibraryProduct) (int64, error) {
	if err := p.Validate(); err != nil {
		return 0, err
	}
	if p.ID == 0 {
		return insertProduct(ctx, s.DB, vineyardID, p)
	}
	tag, err := s.DB.Exec(ctx, `
UPDATE products SET name = $3, category = $4, unit = $5, active_substance = $6, copper_pct = $7, n_pct = $8,
       dose_ha = $9, concentration_pct = $10, phi_days = $11, targets = $12, recipe = $13,
       p_pct = $14, k_pct = $15, ca_pct = $16, mg_pct = $17, s_pct = $18, om_pct = $19
WHERE vineyard_id = $1 AND id = $2`,
		vineyardID, p.ID, p.Name, string(p.Category), p.Unit, p.ActiveSubstance, p.CopperPct, p.NPct, p.DoseHa,
		p.ConcentrationPct, p.PHIDays, p.Targets, p.Recipe, p.PPct, p.KPct, p.CaPct, p.MgPct, p.SPct, p.OMPct)
	if err != nil {
		return 0, err
	}
	if tag.RowsAffected() == 0 {
		return 0, ErrNotFound
	}
	return p.ID, nil
}

// DeleteProduct removes a preparation from the library. Journal entries keep
// their own copy of name, copper and dose, so past sprayings do not change.
func (s *Store) DeleteProduct(ctx context.Context, vineyardID, id int64) error {
	tag, err := s.DB.Exec(ctx, `DELETE FROM products WHERE vineyard_id = $1 AND id = $2`, vineyardID, id)
	if err == nil && tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return err
}
