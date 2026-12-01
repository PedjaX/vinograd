-- Dnevnik može da se odnosi na celu parcelu (blok/sorta je neobavezan).
ALTER TABLE journal_entries ADD COLUMN parcel_id bigint REFERENCES parcels(id) ON DELETE CASCADE;
ALTER TABLE journal_entries ALTER COLUMN block_id DROP NOT NULL;
UPDATE journal_entries j SET parcel_id = b.parcel_id FROM blocks b WHERE b.id = j.block_id;
ALTER TABLE journal_entries ALTER COLUMN parcel_id SET NOT NULL;
CREATE INDEX journal_parcel_start ON journal_entries (parcel_id, start_at DESC);

-- Dimenzije parcele za računanje površine (redovi × dužina × razmak).
ALTER TABLE parcels ADD COLUMN rows integer;
ALTER TABLE parcels ADD COLUMN row_length_m double precision;
ALTER TABLE parcels ADD COLUMN row_spacing_m double precision;
