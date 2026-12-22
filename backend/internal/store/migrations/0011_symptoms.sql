-- Zapažanje: šta je viđeno pri obilasku, po bolesti:
-- [{"disease": "downy_mildew", "amount": "few"}, ...]; amount: none (pregledano, nema), few, many.
-- Prazna lista: bolesti nisu gledane (samo napomena ili fenofaza).
ALTER TABLE journal_entries ADD COLUMN symptoms jsonb NOT NULL DEFAULT '[]'::jsonb;

-- Današnji rizik kako ga je aplikacija prikazala, najviši tog dana, po sorti u
-- vinogradu (parcel_id). level: 0 nizak, 1 srednji, 2 visok. fresh: rizik od nove
-- zaraze, a ne samo podsetnik na inkubaciju ranije. Sorta je malim slovima.
CREATE TABLE risk_days (
    parcel_id bigint   NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
    variety   text     NOT NULL,
    disease   text     NOT NULL,
    day       date     NOT NULL,
    level     smallint NOT NULL,
    fresh     boolean  NOT NULL,
    PRIMARY KEY (parcel_id, variety, disease, day)
);
