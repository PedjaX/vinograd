-- Biblioteka preparata (po posedu) i voda za prskanje.
-- Kategorije: bolesti, stetocine, prihrana (folijarna prihrana i biostimulatori),
-- domaci (biljni preparati koje vinogradar sam pravi), ostalo.
CREATE TABLE products (
    id                bigserial PRIMARY KEY,
    vineyard_id       bigint NOT NULL REFERENCES vineyards(id) ON DELETE CASCADE,
    code              text NOT NULL DEFAULT '',        -- šifra iz saveta (bakar, sumpor, ...) za ugrađene
    name              text NOT NULL,
    category          text NOT NULL,
    unit              text NOT NULL DEFAULT 'kg',      -- kg ili L
    active_substance  text NOT NULL DEFAULT '',
    copper_pct        double precision NOT NULL DEFAULT 0,  -- metalni bakar, % preparata
    n_pct             double precision NOT NULL DEFAULT 0,  -- azot, % preparata
    dose_ha           double precision NOT NULL DEFAULT 0,  -- uobičajena doza po ha
    concentration_pct double precision NOT NULL DEFAULT 0,  -- uobičajena koncentracija u rezervoaru
    phi_days          integer NOT NULL DEFAULT 0,           -- karenca
    targets           text[] NOT NULL DEFAULT '{}',         -- bolesti protiv kojih se računa kao zaštita
    recipe            text NOT NULL DEFAULT '',             -- recept ili napomena
    created_at        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX products_vineyard ON products (vineyard_id, category, name);

-- Početna biblioteka se upisuje jednom; obrisani preparati se ne vraćaju.
ALTER TABLE vineyards ADD COLUMN products_seeded boolean NOT NULL DEFAULT false;

-- Ukupno vode za prskanje, L.
ALTER TABLE journal_entries ADD COLUMN water_l double precision;
