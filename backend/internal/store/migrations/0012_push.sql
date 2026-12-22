-- Obaveštenja na telefon (Web Push).
-- Ključ kojim se server predstavlja servisima za obaveštenja; pravi se jednom, sam.
CREATE TABLE push_keys (
  id          boolean PRIMARY KEY DEFAULT true CHECK (id),
  public_key  text NOT NULL,
  private_key text NOT NULL
);

-- Uređaji na kojima su obaveštenja uključena.
CREATE TABLE push_subscriptions (
  endpoint    text PRIMARY KEY,
  vineyard_id bigint NOT NULL REFERENCES vineyards(id) ON DELETE CASCADE,
  p256dh      text NOT NULL,
  auth        text NOT NULL,
  lang        text NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- Šta je već javljeno, da isto upozorenje ne stiže više puta.
CREATE TABLE push_alerts (
  vineyard_id bigint NOT NULL REFERENCES vineyards(id) ON DELETE CASCADE,
  key         text NOT NULL,        -- frost, downy_mildew, powdery_mildew, grey_mould
  level       int NOT NULL,
  stage       int NOT NULL,         -- 1 = iz prognoze, 2 = sada
  date        date NOT NULL,        -- dan na koji se odnosi
  act_by      date NOT NULL,        -- poslednji dan za meru
  sent_at     timestamptz NOT NULL,
  gone_at     timestamptz,          -- od kada upozorenja više nema
  last_spray  date,                 -- poslednje prskanje u trenutku slanja
  PRIMARY KEY (vineyard_id, key)
);
