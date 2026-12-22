# Promene

## 1.0.14 (decembar 2026)

- **Nova ikona aplikacije** (grozd na zelenoj podlozi) na početnom ekranu telefona, u obaveštenjima i na kartici
  pregledača. Mala ikona u vrhu ekrana kad stigne obaveštenje je beli obris grozda. Aplikaciju instaliranu sa starom ikonom najsigurnije je ukloniti i ponovo instalirati iz Chrome-a.
- Aplikacija se zove **Vinograd** na svakom jeziku telefona.
- Bez migracija baze.

## 1.0.13 (decembar 2026)

- **Najbolji termin za prskanje i na kartici „Danas uradi“**, kad ona predlaže prskanje: prvi dan sa dobrim
  terminom, danas ili u naredna dva dana. Ako ga nema, to piše. Današnji rizik i izbor mere su ostali isti.
- Kad i današnji savet i upozorenje iz prognoze traže isti preparat, pišu isti termin, jer je to jedno prskanje.
- U prognozi na ekranu Vreme kod slabe kiše piše „< 1 mm“ umesto crtice. Crtica znači da kiše nema.
- Bez migracija baze.

## 1.0.12 (decembar 2026)

- Kad se dozvola za obaveštenja promeni u podešavanjima telefona, aplikacija to vidi čim se vratite u nju i po potrebi
  ponovo nudi uključivanje.
- U podešavanju obaveštenja piše šta uraditi ako probno ne stigne. Bez migracija baze.

## 1.0.11 (decembar 2026)

- **Upozorenja na telefon.** Kad se očekuje mraz ili zaraza (plamenjača, pepelnica, siva trulež), na uređaj stiže
  obaveštenje i kad je aplikacija zatvorena. Uključuje se dugmetom „Uključi obaveštenja“ na ekranu Danas, posebno
  na svakom uređaju, i odmah stiže probno. Ne treba dodatna aplikacija ni nalog.
- **Isto upozorenje se ne ponavlja.** Novo stiže samo ako se rizik poveća, rok za meru skrati, opasnost sasvim
  približi (mraz: dan ranije) ili je reč o novom događaju. Noću, od 22 do 6 h, ne stiže ništa.
- Uz meru i krajnji rok piše i najbolji termin za prskanje, ako ga ima. Kad ranije prskanje još štiti, ništa se ne šalje.
- Na iPhone-u obaveštenja rade samo iz aplikacije dodate na početni ekran; aplikacija pokazuje kako se to radi.
- Kad se aplikacija ponovo otvori, podaci se odmah osveže.
- Migracija baze 0012. Nema novih zahteva ka FieldClimate-u ni izmena u `.env`.

## 1.0.10 (decembar 2026)

- **Izveštaj za organsku kontrolu.** Dugme u Dnevniku otvara godišnji pregled za štampu ili PDF: vinogradi sa
  katastarskim parcelama, sva prskanja (datum, gde, preparat, aktivna materija, protiv čega, količina, karenca),
  sva đubrenja i utrošen bakar po vinogradu i sorti, za godinu i za sedam godina. Godina se bira na vrhu.
- Iznad izveštaja piše šta nedostaje u dnevniku (npr. broj katastarske parcele ili udeo bakra); to se ne štampa.
- Podaci o proizvođaču i kontrolnom telu upisuju se rukom na odštampanom listu. Nema migracija baze.

## 1.0.9 (decembar 2026)

- **Upis viđenih bolesti.** Zapažanje u „Upiši“ za plamenjaču, pepelnicu i sivu trulež nudi Nema, Malo ili Mnogo,
  za izabrane vinograde i sorte. Nije obavezno; samo napomena može i dalje.
- **Tačnost predviđanja.** U Dnevniku, čim postoji bar jedan takav pregled, dugme otvara poređenje viđenog sa rizikom
  koji je aplikacija pokazala 3 do 21 dan ranije (trajanje inkubacije): pogođeno, propušteno ili lažna uzbuna,
  po bolesti i po sorti u vinogradu.
- Ne računa se kao greška kad je prskanje tada štitilo, kad je rano da se bolest vidi ili kad stanica nije merila.
- **Pragovi se ne menjaju sami.** Aplikacija samo napiše da li neku bolest propušta ili prečesto najavljuje.
- Server od sada svakih pola sata beleži današnji rizik za svaku sortu, onako kako ga ekran Danas prikazuje.
  Za dane bez beleške rizik se računa iz merenja stanice.
- Migracija baze 0011 dodaje polje i tabelu za zabeležen rizik; raniji upisi ostaju isti. Nema novih zahteva ka FieldClimate-u.

## 1.0.8 (decembar 2026)

- **Najbolji termin za prskanje.** Uz upozorenje na bolest iz prognoze sada piše i kada prskati, npr.
  „Sutra od 6 do 9 h“, sa očekivanim vetrom i temperaturom. Bira se dva do tri sata po danu, pre zaraze, kad je:
  vetar do 4 m/s (udari do 8 m/s), od 8 do 25 °C, list suv (bez rose i kiše) i bez kiše bar 4 sata posle prskanja.
  Prednost ima mirnije vreme i termin posle kog kiša neće sprati preparat pre zaraze.
- Ako takvog termina nema, aplikacija to kaže. Granice su početne; uputstvo sa etikete preparata uvek ima prednost.
- Satni vetar i svetlost dolaze u istom zahtevu ka Open-Meteo. Nema novih zahteva ka FieldClimate-u ni migracije baze.

## 1.0.7 (decembar 2026)

- **Prognoza se čuva i ispravlja prema stanici.** Server svaka tri sata sam sačuva prognozu i poredi je sa
  merenjima stanice, i kad niko ne otvara aplikaciju. Kad se skupi 14 uporedivih dana, temperatura i vlažnost
  u prognozi ispravljaju se za uobičajenu razliku, posebno za svaki deo dana. Uči se iz poslednjih 30 dana.
- Ispravka se uključuje samo ako bi na već sačuvanim danima smanjila grešku; inače prognoza ostaje kakva jeste.
  Na ekranu Vreme, ispod prognoze, piše dokle se stiglo i kolika je prosečna greška.
- Kiša se čuva, ali se ne ispravlja: kišnih dana je premalo za pouzdano poređenje, a pogrešno umanjena kiša
  mogla bi da sakrije uslove za zarazu.
- Upozorenje na bolesti za naredne dane koristi ispravljenu prognozu. **Današnji rizik je ostao isti**, samo iz
  merenja stanice.
- Nema novih zahteva ka FieldClimate-u. Migracija baze 0010 dodaje tabelu za sačuvane prognoze.

## 1.0.6 (decembar 2026)

- **Prognoza sa severne strane brda.** Prognoza se više ne uzima sa tačke na vrhu brda (45.157566, 20.206726),
  nego sa tačke na strani vinograda prema Dunavu (45.173836, 20.216644), a temperatura se računa za visinu
  stanice od 140 m. Menja se u `.env`: `FORECAST_POINT` i `FORECAST_ELEVATION`. Stanica na mapi ostaje gde jeste.

## 1.0.5 (decembar 2026)

- **Upozorenje na bolesti iz vremenske prognoze.** Na ekranu Danas, ispod današnjeg rizika, novi deo
  „Naredni dani“ pokazuje očekivani rizik od plamenjače, pepelnice i sive truleži za danas i naredna četiri dana.
  Kad prognoza donosi uslove za zarazu, piše koji dan, zašto, koju organsku meru preduzeti i najkasnije kada
  (poslednji dan bez kiše pre zaraze). Ako ranije prskanje još štiti tog dana, to piše umesto nove mere.
- Računa se posebno za svaku sortu, prema njenoj fenofazi i dnevniku. Predlog poštuje preostali bakar i
  ne predlaže sumpor kad se očekuje više od 30 °C.
- **Današnji rizik je ostao isti**: računa se samo iz merenja stanice, prognoza ga ne menja.
- Vlažnost lista u prognozi je procena (kiša ili vlažnost vazduha od bar 90 %), jer je Open-Meteo ne daje po satima.
- Nema novih zahteva ka FieldClimate-u (satni podaci dolaze u istom zahtevu ka Open-Meteo) ni migracija baze.

## 1.0.4 (decembar 2026)

- **Đubrenje sa sopstvenim đubrivima.** U unosu đubrenja dugme „Novo đubrivo“ otvara unos đubriva
  (npr. kompostirani stajnjak), a „Sastav i podaci“ menja sastav izabranog. Đubriva su u spisku
  preparata kao nova vrsta „Đubriva (u zemlju)“ i ne pojavljuju se pri prskanju.
- **Sastav đubriva**: azot (N), fosfor (P₂O₅), kalijum (K₂O), kalcijum (CaO), magnezijum (MgO),
  sumpor (S) i organska materija, u % kao na deklaraciji ili u analizi.
- **Količina se upisuje ukupno** za izabrane vinograde i sorte, u kg ili t (npr. 500 kg na Vinograd
  pored kuće). Aplikacija sama računa koliko je to po hektaru i koliko je uneto N, P₂O₅, K₂O… po hektaru.
- Postojeći korisnici dobijaju četiri početna đubriva (stajnjak, kompost, kokošiji pelet, glistenjak)
  sa tipičnim sastavom koji treba proveriti. Raniji upisi đubrenja ostaju kakvi su bili.
  Migracija baze 0009 dodaje polja za sastav.

## 1.0.3 (decembar 2026)

- **Godina sadnje vinograda.** Pri unosu novog vinograda i u podešavanjima vinograda može da se upiše
  godina kada je vinograd zasađen (nije obavezno). Prikazuje se u podacima vinograda.
  Migracija baze 0008 dodaje polje; postojeći vinogradi ostaju bez godine dok se ne upiše.

## 1.0.2 (decembar 2026)

- **Ikonica vremena prikazuje stvarno stanje.** Uz trenutnu temperaturu na ekranu Danas stajalo je uvek
  sunce, a u prognozi sunce svakog dana bez kiše. Sada ikonica sledi stanje neba iz prognoze Open-Meteo
  (vedro, delimično oblačno, oblačno, magla, kiša, sneg, grmljavina), noću mesec, a kad stanica u vinogradu
  izmeri kišu prikazuje se kiša. Ako stanje nije poznato, prikazuje se termometar umesto sunca.
  Nema novih zahteva ka FieldClimate-u (stanje neba dolazi u istom zahtevu za prognozu).

## 1.0.1 (decembar 2026)

- **Sakupljač poštuje dnevnu kvotu FieldClimate-a** (48 zahteva po stanici dnevno). Ranije je trošio
  oko 96 zahteva dnevno, pa je FieldClimate oko podneva prestajao da daje podatke ("Request quota was reached").
  Sada pita jednom na 45 minuta (oko 32 zahteva dnevno), jednim zahtevom preuzima sve od poslednjeg sačuvanog
  podatka, a kad je kvota potrošena čeka sat vremena umesto da troši nove zahteve.
- Posle prekida (server, mreža, kvota) sakupljač sam dopunjuje rupu u podacima.
- Stanica se smatra neaktivnom tek posle 2 sata bez podatka (ranije 1,5 h).

## 1.0.0 (decembar 2026)

Prva stabilna verzija. Aplikacija radi na https://app.vinovojo.com.

Šta aplikacija ima:

- **Podaci sa stanice**: sakupljač na 45 minuta preuzima podatke sa iMETOS 5.0 stanice (FieldClimate),
  čuva ih u sopstvenoj arhivi i u bazi, i nastavlja gde je stao posle prekida.
- **Danas**: rizik od plamenjače, pepelnice i sive truleži i savet šta danas uraditi, posebno za
  svaku sortu u svakom vinogradu; samo mere dozvoljene u organskoj proizvodnji.
- **Vreme**: izmereni dani, poslednja 24 sata, prognoza, kiša, toplotna suma, stanje stanice i upozorenje na mraz prema fenofazi.
- **Upiši i Dnevnik**: rezidba, zelena rezidba, đubrenje (sa azotom), prskanje sa vodom i više preparata
  (doza, koncentracija, bakar po hektaru, karenca), berba, zapažanja i fenofaze, za ceo vinograd ili pojedine sorte.
- **Vinograd**: više vinograda, katastarske parcele, mapa sa satelitom, šema redova, sorta i broj čokota po redu.
- **Spisak preparata** sa podacima o bakru, azotu i karenci.
- **Prijava lozinkom**, potvrda pre svakog brisanja.
- **Rezervna kopija** baze svake noći na server i na Google Drive, sa upozorenjem na ekranu Danas ako ne uspe.

Optimizacija u ovoj verziji:

- Aplikacija se brže otvara, naročito na telefonu: veliki delovi aplikacije šalju se sažeto
  (oko 3 MB umesto oko 10 MB pri prvom otvaranju), a odgovori servera takođe.
- Posle ažuriranja servera pregledač uvek preuzima novu verziju aplikacije (ranije je mogao da
  zadrži staru iz keša); kad nema promena, proverava se samo da li je nešto novo.
- Naslov, opis i boje aplikacije na telefonu (kad se doda na početni ekran) više nisu podrazumevani „vinograd“ i plava boja.
- Ekran Danas više ne prikazuje 0° kad stanica duže vreme nije poslala merenje, već crticu.
- Uklonjen kod koji se nigde nije koristio.
