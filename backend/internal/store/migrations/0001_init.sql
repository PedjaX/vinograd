-- Osnovna šema. Merenja su u jednoj uskoj tabeli (stanica, senzor, agregat, vreme, vrednost).

CREATE TABLE users (
    id          bigserial PRIMARY KEY,
    email       text UNIQUE NOT NULL,
    name        text NOT NULL DEFAULT '',
    lang        text NOT NULL DEFAULT 'sr-Latn',
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE stations (
    id          text PRIMARY KEY,            -- FieldClimate serijski broj
    user_id     bigint REFERENCES users(id) ON DELETE SET NULL,
    name        text NOT NULL DEFAULT '',
    lat         double precision,
    lon         double precision,
    altitude_m  double precision,
    min_date    timestamptz,
    max_date    timestamptz,
    updated_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE sensors (
    station_id  text NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    sensor      text NOT NULL,               -- "kod:kanal", npr. "506:1"
    code        integer NOT NULL,
    ch          integer NOT NULL,
    name        text NOT NULL DEFAULT '',
    unit        text NOT NULL DEFAULT '',
    PRIMARY KEY (station_id, sensor)
);

CREATE TABLE measurements (
    station_id  text NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    sensor      text NOT NULL,
    agg         text NOT NULL,               -- avg, min, max, sum, last, time
    ts          timestamptz NOT NULL,
    value       double precision NOT NULL,
    PRIMARY KEY (station_id, sensor, agg, ts)
);
CREATE INDEX measurements_station_ts ON measurements (station_id, ts);

CREATE TABLE vineyards (
    id          bigserial PRIMARY KEY,
    user_id     bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name        text NOT NULL
);

CREATE TABLE parcels (
    id                      bigserial PRIMARY KEY,
    vineyard_id             bigint NOT NULL REFERENCES vineyards(id) ON DELETE CASCADE,
    name                    text NOT NULL,
    cadastral_municipality  text NOT NULL DEFAULT '',
    cadastral_number        text NOT NULL DEFAULT '',
    boundary                jsonb,           -- [[lat, lon], ...]
    station_id              text REFERENCES stations(id) ON DELETE SET NULL
);

CREATE TABLE varieties (
    id              bigserial PRIMARY KEY,
    user_id         bigint REFERENCES users(id) ON DELETE CASCADE, -- NULL = zajednički katalog
    name            text NOT NULL,
    susceptibility  jsonb NOT NULL DEFAULT '{}'::jsonb,            -- {"downy_mildew": 0..3, ...}
    UNIQUE NULLS NOT DISTINCT (user_id, name)
);

CREATE TABLE blocks (
    id              bigserial PRIMARY KEY,
    parcel_id       bigint NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
    variety_id      bigint NOT NULL REFERENCES varieties(id),
    rows            integer,
    row_length_m    double precision,
    row_spacing_m   double precision,
    vine_spacing_m  double precision
);

CREATE TABLE journal_entries (
    id          bigserial PRIMARY KEY,
    block_id    bigint NOT NULL REFERENCES blocks(id) ON DELETE CASCADE,
    kind        text NOT NULL,
    start_at    timestamptz NOT NULL,
    end_at      timestamptz,
    area_ha     double precision,
    target      text NOT NULL DEFAULT '',
    phenophase  text NOT NULL DEFAULT '',
    note        text NOT NULL DEFAULT '',
    products    jsonb NOT NULL DEFAULT '[]'::jsonb,
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX journal_block_start ON journal_entries (block_id, start_at DESC);
