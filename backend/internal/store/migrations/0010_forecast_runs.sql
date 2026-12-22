-- Sačuvane prognoze, neispravljene, kako su stigle: jedan red je jedna prognoza.
-- Nizovi su vrednosti po satima od first_hour (NaN = nema podatka). Porede se sa
-- merenjima stanice i ne brišu se. source je tačka i visina za koje je tražena;
-- posle promene tačke poređenje počinje iznova.
CREATE TABLE forecast_runs (
    station_id  text NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    issued_at   timestamptz NOT NULL,
    source      text NOT NULL,
    first_hour  timestamptz NOT NULL,
    temp_c      real[] NOT NULL,
    rh          real[] NOT NULL,
    rain_mm     real[] NOT NULL,
    wind_ms     real[] NOT NULL,
    PRIMARY KEY (station_id, issued_at)
);
