-- Zapažanje: šta je viđeno pri obilasku, po bolesti:
-- [{"disease": "downy_mildew", "amount": "few"}, ...]; amount: none (pregledano, nema), few, many.
-- Prazna lista: bolesti nisu gledane (samo napomena ili fenofaza).
ALTER TABLE journal_entries ADD COLUMN symptoms jsonb NOT NULL DEFAULT '[]'::jsonb;
