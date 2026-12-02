-- Položaj parcele (koordinate sa Google mapa) i razmak čokota u redu (za broj čokota).
ALTER TABLE parcels ADD COLUMN lat double precision;
ALTER TABLE parcels ADD COLUMN lon double precision;
ALTER TABLE parcels ADD COLUMN vine_spacing_m double precision;
