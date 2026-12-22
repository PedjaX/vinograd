# Pokretanje na vašem računaru

Sakupljač podataka i baza rade na vašem računaru (Windows ili Mac). FieldClimate ključevi stoje samo u fajlu `.env`
na tom računaru: ne šaljete ih nikome, ni u chat ni na GitHub.

## 1. Instalirajte programe (jednom)

1. **Docker Desktop**: https://www.docker.com/products/docker-desktop/ → instalirajte i pokrenite ga.
   Sačekajte da u donjem levom uglu piše da Docker radi.
2. **GitHub Desktop**: https://desktop.github.com/ → prijavite se nalogom PedjaX.

## 2. Preuzmite kod

U GitHub Desktop: **File → Clone repository → PedjaX/vinograd → Clone**.
Zapamtite folder u koji je kod preuzet (npr. `Documents/GitHub/vinograd`).

## 3. Napravite FieldClimate ključeve

1. Prijavite se na https://ng.fieldclimate.com.
2. Gore desno otvorite meni korisnika → **API services** → **GENERATE NEW**.
3. Ostavite tu stranicu otvorenu: trebaju vam **Public key** i **Private key**.

## 4. Upišite ključeve u `.env`

1. U folderu `vinograd` napravite kopiju fajla `.env.example` i nazovite je tačno `.env`.
   - Windows: ako ne vidite ekstenzije, u File Exploreru uključite **View → File name extensions**.
   - Mac: fajlovi sa tačkom su skriveni; u Finderu pritisnite **Cmd + Shift + .** da ih vidite.
2. Otvorite `.env` u Notepadu (Windows) ili TextEditu (Mac).
3. Posle `FC_PUBLIC_KEY=` nalepite javni ključ, a posle `FC_PRIVATE_KEY=` privatni ključ, bez razmaka i navodnika.
4. Posle `DB_PASSWORD=` upišite dugu lozinku po izboru (samo slova i brojevi, npr. 20 znakova).
5. Sačuvajte fajl.

## 5. Pokrenite

Otvorite terminal u folderu `vinograd`:
- Windows: u File Exploreru, u traku sa putanjom foldera ukucajte `cmd` i Enter.
- Mac: desni klik na folder → **Services → New Terminal at Folder**.

Ukucajte:

```
docker compose up -d --build
```

Prvi put traje nekoliko minuta. Posle toga sakupljač radi u pozadini i sam se pokreće kad se Docker pokrene.

## 6. Proverite da radi

```
docker compose logs -f collector
```

Treba da vidite red `1 station(s) on the account`, zatim redove uvoza istorije po nedeljama i na kraju
`history imported`. Izlaz iz pregleda: **Ctrl + C** (sakupljač nastavlja da radi).

Ako piše `station list: ... 401`, ključevi u `.env` nisu tačni: proverite ih i ponovo pokrenite `docker compose up -d`.

Sirovi podaci se čuvaju u folderu `data/archive` (kompresovani dnevni fajlovi). To je vaša rezervna kopija
nezavisna od Pessl-a; povremeno je kopirajte na drugi disk ili u oblak.

## Aplikacija u pregledaču

Isti `docker compose up -d --build` pokreće i aplikaciju. Kad se završi, otvorite u pregledaču (Chrome, Edge):

    http://localhost:8080

Prvo pokretanje traje duže (10–15 minuta), jer Docker jednom preuzima alat za pravljenje aplikacije.
Posle toga ide brzo. Aplikacija radi samo na ovom računaru; telefon dolazi kasnije.

Šta se vidi:
- **Danas**: rizik od plamenjače, pepelnice i sive truleži i šta uraditi, iz podataka vaše stanice; ispod je
  procena rizika za naredne dane iz vremenske prognoze, sa upozorenjem i organskom merom.
- **Vreme**: kiša, kiša od prskanja, toplotna suma, fenofaze, prognoza (Open-Meteo, za tačku i visinu iz `FORECAST_POINT` i `FORECAST_ELEVATION`) i stanje stanice.
- **Upiši** i **Dnevnik**: radovi se čuvaju u bazi na ovom računaru, zajedno sa merenjima.
- **Parcela**: sorte i potrošnja bakra. Dimenzije parcele se za sada ne mogu menjati iz aplikacije.

Ako aplikacija javi da server nije dostupan: proverite da li Docker Desktop radi, pa `docker compose up -d`.

## Korisne komande

| Šta | Komanda |
| --- | --- |
| Zaustavi | `docker compose stop` |
| Ponovo pokreni | `docker compose up -d` |
| Poruke aplikacije (servera) | `docker compose logs -f app` |
| Posle preuzimanja nove verzije koda | `docker compose up -d --build` |
| Obnovi bazu iz arhive | `docker compose run --rm collector -reimport` |
| Procena rizika od bolesti (danas) | `docker compose run --rm --entrypoint /app/risk collector` |
| Procena „šta ako“ (zadata fenofaza i dan) | `docker compose run --rm --entrypoint /app/risk collector -phase cvetanje -at 2026-11-20` |

**Važno:** FieldClimate daje istoriju samo za poslednjih 30 dana. Sakupljač zato pri prvom pokretanju uvozi
poslednjih 29 dana, a sve starije postoji samo u vašoj arhivi `data/archive`. Ako sakupljač ne radi duže od 30 dana,
podaci iz tog perioda se gube.

## Preuzimanje nove verzije

1. U GitHub Desktop kliknite **Fetch origin**, pa **Pull origin**.
2. U terminalu, u folderu `vinograd`: `docker compose up -d --build`

Računar mora biti uključen da bi se podaci povlačili. Za rad na serveru sa pristupom sa telefona pogledajte `docs/SERVER.md`.
