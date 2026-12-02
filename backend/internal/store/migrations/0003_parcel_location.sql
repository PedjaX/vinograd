-- U aplikaciji: posed (tabela vineyards) ima jedan ili više vinograda (tabela parcels).
-- Vinograd ima redove (svaki sa svojom sortom, dužinom ili brojem čokota, orijentacijom
-- i nadmorskom visinom početka i kraja) i prostire se na jednoj ili više katastarskih parcela.

-- Uobičajeni razmak čokota u redu (dužina reda = broj čokota × razmak, i obrnuto).
ALTER TABLE parcels ADD COLUMN vine_spacing_m double precision;

CREATE TABLE vine_rows (
    id              bigserial PRIMARY KEY,
    parcel_id       bigint NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
    position        integer NOT NULL,                 -- redni broj reda, od 1
    variety_id      bigint REFERENCES varieties(id) ON DELETE SET NULL,
    length_m        double precision,                 -- NULL: broj čokota × razmak čokota
    vines           integer,                          -- NULL: dužina / razmak čokota
    orientation     text NOT NULL DEFAULT '',         -- ns, nesw, ew, senw ili prazno
    elev_start_m    double precision,
    elev_end_m      double precision,
    UNIQUE (parcel_id, position)
);

CREATE TABLE cadastral_parcels (
    id              bigserial PRIMARY KEY,
    parcel_id       bigint NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
    position        integer NOT NULL,
    municipality    text NOT NULL DEFAULT '',          -- katastarska opština
    number          text NOT NULL DEFAULT '',          -- broj parcele, npr. 1234/5
    area_m2         double precision,                  -- površina iz katastra
    lat             double precision,                  -- koordinate sa Google mapa
    lon             double precision,
    UNIQUE (parcel_id, position)
);

-- Ranije upisano: katastarska parcela i redovi kao broj × dužina (migracija 0002).
INSERT INTO cadastral_parcels (parcel_id, position, municipality, number)
SELECT id, 1, cadastral_municipality, cadastral_number FROM parcels
WHERE cadastral_municipality <> '' OR cadastral_number <> '';

INSERT INTO vine_rows (parcel_id, position, length_m)
SELECT p.id, g.n, p.row_length_m
FROM parcels p CROSS JOIN LATERAL generate_series(1, p.rows) AS g(n)
WHERE p.rows > 0 AND p.row_length_m > 0;
