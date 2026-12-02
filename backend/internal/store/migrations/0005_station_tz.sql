-- FieldClimate šalje vreme po lokalnom vremenu stanice (Europe/Belgrade), a sakupljač
-- ga je do sada čitao kao UTC: svi upisi su bili sat (leti dva) unapred, pa je
-- "poslednji podatak" ispadao u budućnosti. Ovde se postojeći upisi pomeraju na
-- tačno vreme; sakupljač od sada podrazumeva STATION_TZ=Europe/Belgrade.
CREATE TEMP TABLE measurements_fix ON COMMIT DROP AS
    SELECT station_id, sensor, agg,
           (ts AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Belgrade' AS ts,
           value
    FROM measurements;
DELETE FROM measurements;
INSERT INTO measurements (station_id, sensor, agg, ts, value)
    SELECT station_id, sensor, agg, ts, value FROM measurements_fix
    ON CONFLICT DO NOTHING;
UPDATE stations SET
    min_date = (min_date AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Belgrade',
    max_date = (max_date AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Belgrade';
