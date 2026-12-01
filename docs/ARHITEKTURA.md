# Arhitektura

Živi plan (istraživanje, modeli, organska sredstva, MVP faze) je u Claude dokumentu projekta.
Ovde su tehničke odluke koje važe za kod.

## Tehnologije

| Deo | Izbor | Zašto |
| --- | --- | --- |
| Server | Go | Jedan mali izvršni fajl (oko 10 MB), malo memorije (desetine MB), stabilan jezik sa garancijom kompatibilnosti, lako održavanje |
| Baza | PostgreSQL | Pouzdana, besplatna, dovoljna za satne serije više stanica i više korisnika |
| Arhiva | gzip NDJSON fajlovi po stanici i danu, kopija van servera | Sirovi odgovori API-ja ostaju i kad Pessl ili baza nisu dostupni |
| Klijent | Flutter (Dart) | Jedan kod za Android, iOS, web, Windows, macOS i Linux; nativno kompajliran, bez ugrađenog pregledača |
| Obaveštenja | Firebase Cloud Messaging, Web Push, e-mail | Upozorenje stiže i kad aplikacija nije otvorena |

## Podaci

korisnik → vinograd → parcela → blok sorte (površina, sadnja) → stanica.
Merenja pripadaju stanici; fenofaza, osetljivost sorte, tretmani i bakar pripadaju bloku.
Sorte su slobodan unos (katalog koji korisnik dopunjuje), sa osetljivošću po bolesti.

## Površina parcele

1. Iz sadnje: broj redova × dužina reda × razmak između redova (broj čokota = redovi × dužina reda / razmak u redu).
2. Iz granice: tačke sa Google Maps (`45.25510, 19.84520`) ili nacrtane na karti, površina na elipsoidu.
3. Katastar (RGZ): broj parcele i katastarska opština se čuvaju; automatsko lociranje tek ako RGZ ponudi javni servis
   koji to dozvoljava (nije potvrđeno).

## Bezbednost

FieldClimate ključevi postoje samo na serveru, šifrovani po korisniku. Klijentske aplikacije ih nikad ne dobijaju.
