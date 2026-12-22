# Postavljanje na server (Plesk)

Cilj: sakupljač, baza i aplikacija rade stalno na vašem serveru, a aplikaciju otvarate sa telefona na
**https://app.vinovojo.com**, uz prijavu lozinkom. Glavni sajt vinovojo.com se ne dira.

Sve radite kroz Plesk u pregledaču. Ključeve i lozinke upisujete samo na serveru, nikad u chat.

Server: Ubuntu 20.04, Plesk 18. Ukupno oko sat vremena, od toga pola čekanja.

---

## 1. Proverite da Plesk ima potrebne dodatke

U levom meniju Pleska otvorite **Extensions** → **My Extensions**. Treba da postoje:

- **Docker**
- **Git**
- **SSH Terminal**

Koji nedostaje: **Extensions** → u pretragu upišite ime → **Get It Free** / **Install**.

Proverite i koliko memorije server ima: **Tools & Settings** → **Server Information** (ili početna strana).
Za prvo pravljenje aplikacije treba bar **3 GB RAM-a** (može i 2 GB ako ima swap). Posle rada troši malo.

## 2. Napravite poddomen app.vinovojo.com

1. **Websites & Domains** → kod domena vinovojo.com kliknite **Add Subdomain**.
2. **Subdomain name**: `app`. Ostalo ostavite kako jeste → **OK**.
3. Ako DNS za vinovojo.com ne vodi Plesk nego firma kod koje je domen registrovan, tamo dodajte
   zapis tipa **A** za `app` sa IP adresom servera (istom kao za vinovojo.com).

### HTTPS (katanac)

1. Kod **app.vinovojo.com** kliknite **SSL/TLS Certificates**.
2. U delu **Let's Encrypt** kliknite **Install** (ili **Get it free**). Uključite samo `app.vinovojo.com`
   (i `www.app.vinovojo.com` ako nudi) → **Get it free**.
3. Kod **app.vinovojo.com** → **Hosting & DNS** → **Hosting Settings**: uključite
   **Permanent SEO-safe 301 redirect from HTTP to HTTPS** → **OK**.

## 3. Preuzmite kod sa GitHub-a

1. Kod **app.vinovojo.com** kliknite **Git**.
2. Izaberite **Remote Git hosting**.
3. **Repository URL**: `git@github.com:PedjaX/vinograd.git`
4. Plesk će prikazati **SSH public key** (dugačak red koji počinje sa `ssh-rsa` ili `ssh-ed25519`).
   Kopirajte ga.
5. U drugoj kartici otvorite: https://github.com/PedjaX/vinograd/settings/keys
   → **Add deploy key** → **Title**: `Plesk server` → u **Key** nalepite ključ.
   **Allow write access** NE uključujte. → **Add key**.
6. Vratite se u Plesk:
   - **Deployment mode**: **Manual**
   - **Deployment path**: obrišite ponuđeno (`httpdocs`...) i upišite `vinograd`
     (važno: kod ne sme da bude u `httpdocs`, jer bi tada bio javno vidljiv)
7. **OK**. Zatim obavezno **Deploy now**: u Manual načinu Plesk tek tada stavlja kod u folder `vinograd`.

Kod je sada u folderu `/var/www/vhosts/vinovojo.com/vinograd`.

## 4. Upišite ključeve i lozinke (.env)

1. Levo **Files** (File Manager) → otvorite folder `vinograd`.
2. Označite fajl `.env.example` → **Copy** → ime `.env`.
   (Ako ne vidite fajlove sa tačkom na početku, uključite prikaz skrivenih fajlova u podešavanjima File Manager-a.)
3. Kliknite na `.env` → **Edit in Text Editor** i popunite:
   - `FC_PUBLIC_KEY=` i `FC_PRIVATE_KEY=`: isti FieldClimate ključevi kao na računaru
     (iz `.env` fajla na računaru ili iz FieldClimate → API services).
   - `DB_PASSWORD=`: ista lozinka baze kao u `.env` na računaru (lakši prenos baze), samo slova i brojevi.
   - `APP_USER=`: vaše korisničko ime za prijavu (npr. `pedja`).
   - `APP_PASSWORD=`: **duga lozinka za prijavu u aplikaciju** (bar 12 znakova). Bez nje aplikacija na
     internetu nema zaštitu, zato je obavezna.
   - `FIELDCLIMATE_TZ=Europe/Belgrade` (lokalno vreme stanice; može i da se izostavi).
4. **Save**.

## 5. Pokrenite

Levo **Tools & Settings** → **SSH Terminal** (otvara se crni prozor; komandu nalepite i pritisnite Enter).

```
cd /var/www/vhosts/vinovojo.com/vinograd
docker compose version
```

Ako piše `Command 'docker' not found`: Plesk Docker ekstenzija je samo ekran, sam Docker nije instaliran
(u Plesk Installer-u ga nema). Ne kucajte predloženo `apt install docker.io`, nego nalepite ceo blok
(zvanični Docker za Ubuntu 20.04):

```
apt-get update && apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu focal stable" > /etc/apt/sources.list.d/docker.list
apt-get update && apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
```

Zatim:

```
mkdir -p data/archive && chown -R 10001:10001 data
docker compose up -d --build
```

Prvi put traje 10–20 minuta (preuzima alat za pravljenje aplikacije). Kad završi, proverite:

```
docker compose ps
```

Treba da vidite `db`, `collector`, `app` i `backup`, sva četiri **Up** (ili **running**).

## 6. Povežite poddomen sa aplikacijom

1. Kod **app.vinovojo.com** → **Hosting & DNS** → **Apache & nginx Settings**.
2. Dole, u polje **Additional nginx directives**, nalepite tačno ovo:

```
location ~ ^/ {
    proxy_pass http://127.0.0.1:8080;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 120s;
}
```

3. **OK** (ili **Apply**).
4. Na telefonu otvorite **https://app.vinovojo.com**. Treba da se pojavi strana **Vinograd** sa prijavom.
   Upišite `APP_USER` i `APP_PASSWORD` iz `.env`. Telefon pamti prijavu oko 6 meseci.

Savet: u Chrome-u na telefonu meni (tri tačke) → **Add to Home screen**, pa se aplikacija otvara kao ikonica.

Upozorenja na mraz i bolesti: na ekranu **Danas** dodirnite **Uključi obaveštenja** i dozvolite ih. Odmah stiže probno
obaveštenje. Na iPhone-u prvo dodajte aplikaciju na početni ekran (Safari → **Share** → **Add to Home Screen**) i otvorite je odatle.

## 7. Prenesite podatke sa računara

Na računaru su arhiva sirovih podataka (`data\archive`) i baza sa vašim dnevnikom. FieldClimate daje samo
30 dana unazad, pa starije postoji samo kod vas.

### Na Windows računaru

1. Otvorite Command Prompt u folderu `vinograd` (kao i do sada, iz GitHub Desktop-a).
   Dok Docker Desktop radi, ukucajte (koristite **Command Prompt**, ne PowerShell):

   ```
   docker compose exec -T db pg_dump -U vinograd --clean --if-exists vinograd > baza.sql
   ```

   U folderu `vinograd` pojaviće se fajl `baza.sql`.
2. U File Explorer-u otvorite folder `vinograd\data`, desni klik na folder `archive` →
   **Send to** → **Compressed (zipped) folder**. Nastaje `archive.zip`.

### Na serveru

1. Plesk → **Files** → folder `vinograd` → **Upload** → izaberite `baza.sql`.
2. Uđite u folder `vinograd/data` → **Upload** → `archive.zip`.
   Desni klik (ili meni) na `archive.zip` → **Extract Files** → potvrdite. Ako pita, dozvolite da zameni postojeće fajlove.
3. U **SSH Terminal**:

   ```
   cd /var/www/vhosts/vinovojo.com/vinograd
   chown -R 10001:10001 data
   docker compose stop collector app
   docker compose exec -T db psql -q -U vinograd vinograd < baza.sql
   docker compose up -d
   rm baza.sql data/archive.zip
   ```

4. Osvežite aplikaciju na telefonu: treba da vidite iste podatke i dnevnik kao na računaru.

### Ugasite sakupljač na računaru

Kad server radi dan-dva bez problema, na računaru u Command Prompt-u u folderu `vinograd`:

```
docker compose down
```

(Podaci na računaru ostaju; samo se više ne skupljaju dvostruko.)

## Nova verzija aplikacije

1. Plesk → **app.vinovojo.com** → **Git** → **Pull Updates** → **Deploy now**.
2. **SSH Terminal**:

   ```
   cd /var/www/vhosts/vinovojo.com/vinograd
   docker compose up -d --build
   ```

## Ako nešto ne radi

| Šta vidite | Šta uraditi |
| --- | --- |
| **502 Bad Gateway** na app.vinovojo.com | Aplikacija ne radi: `docker compose ps`, pa `docker compose logs --tail 50 app` |
| Ne pojavljuje se prijava, već prazna Plesk strana | Proverite korak 6 (nginx direktive) |
| Aplikacija ili sakupljač bez interneta posle izmene Plesk Firewall-a | `systemctl restart docker` |
| Sakupljač javlja `permission denied` | `chown -R 10001:10001 data` u folderu `vinograd` |
| `station list: ... 401` | FieldClimate ključevi u `.env` nisu tačni |
| Zaboravili ste lozinku | Promenite `APP_PASSWORD` u `.env`, pa `docker compose up -d` |

Poruke sakupljača: `docker compose logs --tail 50 collector`.

## Rezervna kopija

Baza se sama kopira svake noći (na server i na Google Drive). Uključivanje, povezivanje
Google Drive-a i vraćanje kopije: `docs/REZERVNA-KOPIJA.md`.

Arhiva `data/archive` i kopije u `data/backups` su u folderu domena, pa ih obuhvata i
Plesk-ova rezervna kopija (**Backup Manager**).
