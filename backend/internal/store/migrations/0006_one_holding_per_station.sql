-- Kada je aplikacija prvi put otvorena, više istovremenih zahteva je napravilo
-- više poseda za istu stanicu (EnsureParcel nije bio zaključan). Aplikacija
-- prikazuje posed parcele sa najmanjim brojem, pa je posle brisanja vinograda
-- prelazila na drugi, prazan posed. Ovde se svi posedi iste stanice spajaju u
-- jedan: onaj sa najviše upisa u dnevnik, pa najviše redova, pa najstariji.

CREATE TEMP TABLE holding_keep ON COMMIT DROP AS
SELECT station_id, vineyard_id FROM (
    SELECT s.station_id, s.vineyard_id,
           row_number() OVER (PARTITION BY s.station_id ORDER BY
               (SELECT count(*) FROM journal_entries j JOIN parcels q ON q.id = j.parcel_id WHERE q.vineyard_id = s.vineyard_id) DESC,
               (SELECT count(*) FROM vine_rows r JOIN parcels q ON q.id = r.parcel_id WHERE q.vineyard_id = s.vineyard_id) DESC,
               s.vineyard_id) AS n
    FROM (SELECT DISTINCT station_id, vineyard_id FROM parcels WHERE station_id IS NOT NULL) s
) x WHERE n = 1;

-- Posedi koji nestaju (imaju parcelu iste stanice, a nisu izabrani).
CREATE TEMP TABLE holding_drop ON COMMIT DROP AS
SELECT DISTINCT p.vineyard_id, k.vineyard_id AS keep_id, p.station_id
FROM parcels p JOIN holding_keep k ON k.station_id = p.station_id
WHERE p.vineyard_id <> k.vineyard_id;

-- Prazne, automatski napravljene parcele se brišu (bez redova, katastra,
-- granice i dnevnika).
DELETE FROM parcels p USING holding_drop d
WHERE p.vineyard_id = d.vineyard_id
  AND NOT EXISTS (SELECT 1 FROM vine_rows r WHERE r.parcel_id = p.id)
  AND NOT EXISTS (SELECT 1 FROM cadastral_parcels c WHERE c.parcel_id = p.id)
  AND NOT EXISTS (SELECT 1 FROM journal_entries j WHERE j.parcel_id = p.id)
  AND (p.boundary IS NULL OR p.boundary IN ('null'::jsonb, '[]'::jsonb));

-- Ostale parcele prelaze u izabrani posed, da se ništa ne izgubi.
UPDATE parcels p SET vineyard_id = d.keep_id FROM holding_drop d WHERE p.vineyard_id = d.vineyard_id;

-- Sopstveni preparati prelaze ako ih izabrani posed nema pod istim imenom.
UPDATE products pr SET vineyard_id = d.keep_id FROM holding_drop d
WHERE pr.vineyard_id = d.vineyard_id
  AND NOT EXISTS (SELECT 1 FROM products o WHERE o.vineyard_id = d.keep_id AND lower(o.name) = lower(pr.name));

DELETE FROM vineyards v USING holding_drop d WHERE v.id = d.vineyard_id;

-- U izabranom posedu stanica ostaje samo na jednoj parceli (najviše upisa u
-- dnevnik, pa najstarija); dnevnik ostalih prelazi na nju.
CREATE TEMP TABLE station_parcel ON COMMIT DROP AS
SELECT station_id, id FROM (
    SELECT p.station_id, p.id,
           row_number() OVER (PARTITION BY p.station_id ORDER BY
               (SELECT count(*) FROM journal_entries j WHERE j.parcel_id = p.id) DESC, p.id) AS n
    FROM parcels p WHERE p.station_id IS NOT NULL
) x WHERE n = 1;

UPDATE journal_entries j SET parcel_id = s.id, block_id = NULL
FROM parcels p JOIN station_parcel s ON s.station_id = p.station_id
WHERE j.parcel_id = p.id AND p.id <> s.id;

UPDATE parcels p SET station_id = NULL
FROM station_parcel s WHERE s.station_id = p.station_id AND p.id <> s.id;
