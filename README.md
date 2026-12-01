# Vinograd: praćenje bolesti vinove loze sa iMETOS 5.0 stanice

Aplikacija preuzima podatke sa Pessl iMETOS 5.0 stanice preko FieldClimate API v2, čuva ih u sopstvenoj arhivi,
računa rizik za plamenjaču, pepelnicu i sivu trulež i predlaže preventivne mere dozvoljene u organskoj proizvodnji.

Plan i arhitektura: [docs/ARHITEKTURA.md](docs/ARHITEKTURA.md).

## Struktura

| Folder | Sadržaj |
| --- | --- |
| `backend/` | Go server: FieldClimate klijent (HMAC), arhiva sirovih podataka, modeli bolesti, parcele i bakar |
| `backend/internal/journal` | Dnevnik radova: rezidba, zelena rezidba, đubrenje, zaštita, berba, zapažanja; stanje zaštite, bakar, azot, karenca |
| `backend/cmd/collector` | Program koji povlači podatke na svakih 15 min i upisuje ih u arhivu |
| `app/` | Flutter aplikacija za web, Android, iOS, Windows, macOS i Linux (faza 4) |
| `docs/` | Arhitektura i plan |

## Pokretanje sakupljača

```sh
cp .env.example .env   # upisati FieldClimate ključeve
set -a; . ./.env; set +a
cd backend && go run ./cmd/collector
```

Arhiva se piše u `data/archive/{stanica}/{godina}/{mesec}/{dan}.ndjson.gz`: svaki odgovor API-ja ostaje sačuvan
u izvornom obliku, nezavisno od Pessl platforme.

## Testovi

```sh
cd backend && go test ./...
```
