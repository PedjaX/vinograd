# Vinograd: praćenje bolesti vinove loze sa iMETOS 5.0 stanice

Aplikacija preuzima podatke sa Pessl iMETOS 5.0 stanice preko FieldClimate API v2, čuva ih u sopstvenoj arhivi,
računa rizik za plamenjaču, pepelnicu i sivu trulež i predlaže preventivne mere dozvoljene u organskoj proizvodnji.

Verzija 1.0.14, spisak promena: [CHANGELOG.md](CHANGELOG.md).

Plan i arhitektura: [docs/ARHITEKTURA.md](docs/ARHITEKTURA.md).

## Struktura

| Folder | Sadržaj |
| --- | --- |
| `backend/` | Go server: FieldClimate klijent (HMAC), arhiva sirovih podataka, modeli bolesti, parcele i bakar |
| `backend/internal/journal` | Dnevnik radova: rezidba, zelena rezidba, đubrenje, zaštita, berba, zapažanja; stanje zaštite, bakar, azot, karenca |
| `backend/cmd/collector` | Program koji povlači podatke na svakih 45 min i upisuje ih u arhivu |
| `backend/cmd/server`, `backend/internal/api` | HTTP API za aplikaciju (vreme, rizik, dnevnik, parcela) i web aplikacija na http://localhost:8080 |
| `backend/cmd/risk` | Izveštaj rizika od bolesti u terminalu |
| `app/` | Flutter aplikacija za web, Android, iOS, Windows, macOS i Linux; čita podatke sa servera |
| `docs/` | Arhitektura, plan i [uputstvo za pokretanje](docs/POKRETANJE.md) |

## Pokretanje

Korak po korak (Docker, ključevi u `.env`): [docs/POKRETANJE.md](docs/POKRETANJE.md).

Sakupljač na startu primenjuje šemu baze, uvozi celu istoriju stanice (nastavlja gde je stao) i zatim na svakih
45 minuta povlači nove podatke. Svaki odgovor API-ja se prvo upisuje u arhivu `data/archive/{stanica}/{godina}/{mesec}/{dan}.ndjson.gz`,
pa se baza uvek može obnoviti iz arhive (`collector -reimport`).

## Testovi

```sh
cd backend && go test ./...
# testovi sa bazom: TEST_DATABASE_URL=postgres://... go test -p 1 ./...
cd app && flutter test
```

Aplikacija bez servera, sa primer podacima: `flutter run -d chrome --dart-define=SAMPLE=true`.
Sa serverom na drugoj adresi: `--dart-define=API_URL=http://adresa:8080`.
