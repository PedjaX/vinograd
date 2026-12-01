# Klijentska aplikacija (Flutter)

Jedan Flutter (Dart) kod za Android, iOS, web, Windows, macOS i Linux.
Aplikacija ne drži FieldClimate ključeve: sve podatke dobija od našeg servera preko REST API-ja.

## Ekrani

| Kartica | Šta prikazuje |
| --- | --- |
| Danas | Šta danas uraditi (dugme „Urađeno" otvara unos), rizik po bolesti, kiša, vlažnost lista, zaštita |
| Upiši | Velike pločice za najčešće radove, „Ostali radovi", „Ponovi isto kao prošli put" |
| Dnevnik | Svi upisani radovi, najnovije prvo |
| Parcela | Površina (redovi × dužina × razmak), stanica, sorte, poslednji radovi, jezik |

Zasad ekrani koriste primer podatke iz `lib/data/repository.dart`; kasnije ih zamenjuje klijent za API servera.

## Izgled

- Boje i veličine su u `lib/theme.dart`. Dugmad su visoka najmanje 56 px (rad u rukavicama), tekst je krupan i kontrastan (sunce).
- Rizik se prikazuje bojom, oblikom i rečju (Nizak / Srednji / Visok), pa se razlikuje i bez boja.
- Font je Atkinson Hyperlegible Next (`assets/fonts`, SIL Open Font License), napravljen za laku čitljivost.

## Jezici

- Svi tekstovi su u `lib/l10n/app_sr.arb` (srpski, latinica, podrazumevano) i `lib/l10n/app_en.arb`.
  Novi jezik: dodati `app_<jezik>.arb` i pokrenuti `flutter gen-l10n`.
- Savete i obrazloženja šalje server, već prevedene (`ServerText`: ključ, parametri i tekst), vidi `backend/internal/i18n`.
  Šifre vrsta radova i bolesti su iste kao na serveru (`journal.kind.*`, `disease.*`).

## Pokretanje

```sh
flutter pub get
flutter run -d chrome     # ili android, ios, windows, macos, linux
flutter test
```
