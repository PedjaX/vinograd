# Rezervna kopija baze

Servis `backup` svake noći u **03:00** pravi kopiju cele baze (vinogradi, dnevnik radova,
fenofaze, podaci stanice) i:

- čuva je na serveru u folderu `vinograd/data/backups` (**poslednjih 30 dana**, starije briše sam);
- ako je Google Drive povezan, šalje je na vaš Google Drive u folder **vinograd-rezerva**
  (`baza` = kopije baze, `arhiva` = sirovi podaci sa stanice). I na Drive-u se čuva 30 dana;
  starije kopije idu u Drive-ovu korpu za otpatke.

Kopija se pravi i odmah pri prvom pokretanju, ako tog dana još nema nijedne.

Sve komande se kucaju u Plesk **SSH Terminal**-u, posle:

```
cd /var/www/vhosts/vinovojo.com/vinograd
```

## 1. Uključivanje (jednom)

Posle **Pull Updates** → **Deploy now** u Plesku (Git):

```
docker compose up -d --build
```

Provera (posle minut-dva):

```
cat data/backups/poslednja-kopija.txt
```

Treba da piše današnji datum, npr. `03.12.2026. 12:15 kopija baza-2026-12-03_1215.sql.gz (40K), Google Drive: nije povezan`.

## 2. Povezivanje Google Drive-a (jednom)

```
docker compose run --rm backup povezi-drive
```

1. Na ekranu se pojavi dugačka adresa koja počinje sa `https://accounts.google.com/...`.
   Označite je mišem, kopirajte (Ctrl+Shift+C ili desni klik → Copy) i otvorite u Chrome-u.
2. Izaberite Google nalog i kliknite **Continue** / **Allow**.
   Aplikacija (rclone) dobija pristup **samo fajlovima koje sama napravi**, ne i ostalom sadržaju Drive-a.
3. Chrome zatim prikaže grešku **"This site can't be reached"**. To je očekivano.
   Kopirajte celu adresu iz trake za adresu (počinje sa `http://127.0.0.1:53682/?state=`),
   vratite se u SSH Terminal, nalepite je (Ctrl+Shift+V ili desni klik → Paste) i pritisnite **Enter**.
4. Treba da piše **"Google Drive je povezan"**, a odmah se šalje i prva kopija.
   Na drive.google.com se pojavi folder **vinograd-rezerva**.

Ako piše da Google nije prihvatio adresu, pokrenite istu komandu ponovo i nalepite adresu odmah
posle klika na Allow (adresa važi samo nekoliko minuta i samo jednom).

## 3. Da li kopije rade?

```
cat data/backups/poslednja-kopija.txt
```

Poruke servisa: `docker compose logs --tail 30 backup`.
Kopiju možete napraviti i odmah, bez čekanja noći:

```
docker compose exec backup kopija
```

## 4. Vraćanje kopije

Vraćanje **zamenjuje sve sadašnje podatke** u bazi stanjem iz izabrane kopije. Zato:

```
docker compose stop collector app
docker compose run --rm backup vrati-kopiju
docker compose start collector app
```

`vrati-kopiju` prikaže spisak kopija sa servera (`server`) i sa Google Drive-a (`drive`),
najnovije prve. Upišite broj kopije, zatim **DA** za potvrdu (bilo šta drugo = odustajanje,
ništa se ne menja). Pre vraćanja se sama napravi kopija sadašnjeg stanja
(`pre-vracanja-...sql.gz`), pa se i vraćanje može poništiti istom komandom.

Podaci stanice koji su stigli posle te kopije vratiće se sami: sakupljač ih ponovo povuče
(FieldClimate čuva 30 dana), a starije uvek ima u arhivi (`docker compose run --rm collector -reimport`).

### Ako je server potpuno izgubljen

1. Postavite aplikaciju na novi server po `docs/SERVER.md` (koraci 1–6).
2. Sa drive.google.com preuzmite poslednju kopiju iz `vinograd-rezerva/baza` i (po želji) ceo
   folder `vinograd-rezerva/arhiva`.
3. Preko Plesk **File Manager**-a postavite kopiju u `vinograd/data/backups/`, a arhivu u `vinograd/data/archive/`.
4. Pokrenite vraćanje kao u koraku 4.

Fajl `.env` (lozinke i FieldClimate ključevi) se namerno **ne** šalje na Drive.
Čuvajte ga posebno (npr. u menadžeru lozinki); ključeve za FieldClimate uvek možete napraviti nove.

## Podešavanja (nije obavezno)

U `.env` se može promeniti vreme i broj dana čuvanja, pa `docker compose up -d`:

```
KOPIJA_VREME=03:00
KOPIJA_DANA=30
```
