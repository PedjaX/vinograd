-- Upis u dnevnik važi za određene sorte u određenim vinogradima (places):
-- [{"vineyard": <parcels.id>, "variety": "Sremska zelenika"}, ...].
-- Prazna lista znači ceo posed (stari upisi bez sorte).
ALTER TABLE journal_entries ADD COLUMN places jsonb NOT NULL DEFAULT '[]'::jsonb;

-- Stari upisi važe za sve sorte vinograda sa stanicom (kome je dnevnik pripadao).
UPDATE journal_entries j SET places = s.places
FROM (
  SELECT p.id AS parcel_id,
         jsonb_agg(jsonb_build_object('vineyard', p.id, 'variety', v.name) ORDER BY b.id) AS places
  FROM parcels p
  JOIN blocks b ON b.parcel_id = p.id
  JOIN varieties v ON v.id = b.variety_id
  GROUP BY p.id
) s
WHERE s.parcel_id = j.parcel_id;
