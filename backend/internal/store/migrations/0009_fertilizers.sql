-- Đubriva u biblioteci (kategorija djubrivo) i njihov sastav, % proizvoda:
-- fosfor i kalijum kao oksidi (P2O5, K2O), kalcijum i magnezijum kao oksidi
-- (CaO, MgO), sumpor i organska materija. Azot je već u n_pct.
ALTER TABLE products ADD COLUMN p_pct  double precision NOT NULL DEFAULT 0;
ALTER TABLE products ADD COLUMN k_pct  double precision NOT NULL DEFAULT 0;
ALTER TABLE products ADD COLUMN ca_pct double precision NOT NULL DEFAULT 0;
ALTER TABLE products ADD COLUMN mg_pct double precision NOT NULL DEFAULT 0;
ALTER TABLE products ADD COLUMN s_pct  double precision NOT NULL DEFAULT 0;
ALTER TABLE products ADD COLUMN om_pct double precision NOT NULL DEFAULT 0;

-- Početna đubriva se upisuju jednom, i postojećim korisnicima; obrisana se ne vraćaju.
ALTER TABLE vineyards ADD COLUMN fertilizers_seeded boolean NOT NULL DEFAULT false;
