-- Oblik vinograda: granica zasada (obilazak telefonom, crtanje na satelitu ili
-- bez mape), pravac redova, uvratine i prolaz preko redova. Redovi dobijaju
-- svoju liniju na mapi i broj praznih mesta (izvađeni čokoti).

-- parcels.boundary (iz 0001) se sada koristi: [[lat, lon], ...] granica zasada.
ALTER TABLE parcels
    ADD COLUMN boundary_mode     text NOT NULL DEFAULT '',  -- walk, satellite, manual ili prazno
    ADD COLUMN row_bearing_deg   double precision,          -- pravac reda od početka ka kraju, stepeni od severa
    ADD COLUMN headland_start_m  double precision NOT NULL DEFAULT 0,
    ADD COLUMN headland_end_m    double precision NOT NULL DEFAULT 0,
    ADD COLUMN passage_at_m      double precision,          -- prolaz preko redova: udaljenost od početka
    ADD COLUMN passage_width_m   double precision;

ALTER TABLE vine_rows
    ADD COLUMN missing  integer NOT NULL DEFAULT 0,          -- prazna mesta (izvađeni čokoti)
    ADD COLUMN line     jsonb;                               -- delovi reda: [[[lat, lon], [lat, lon]], ...]
