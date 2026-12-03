// Command collector keeps the local database and archive in sync with FieldClimate.
//
// On start it applies database migrations, refreshes the station list and
// imports each station's full history (resuming where it stopped). Then it
// pulls new data every INTERVAL. Every raw response is archived first.
//
// Configuration (environment variables; keys live only in the .env file on the server):
//
//	FC_PUBLIC_KEY, FC_PRIVATE_KEY  FieldClimate HMAC keys
//	DATABASE_URL                   e.g. postgres://vinograd:secret@db:5432/vinograd
//	ARCHIVE_DIR                    archive root (default data/archive)
//	INTERVAL                       pull interval (default 45m, at least 40m; 0 = run once and exit)
//	STATION_TZ                     time zone of FieldClimate dates (default Europe/Belgrade)
//
// Flags:
//
//	-reimport   rebuild measurements from the archive, then exit
package main

import (
	"context"
	"flag"
	"log"
	"os"
	"os/signal"
	"syscall"
	"time"

	"vinograd/backend/internal/archive"
	"vinograd/backend/internal/fieldclimate"
	"vinograd/backend/internal/ingest"
	"vinograd/backend/internal/store"
	"vinograd/backend/internal/version"
)

// FieldClimate's basic plan allows 48 requests per station a day. One pull is
// one request per station: every 45 minutes is 32 a day, which leaves room for
// restarts (each start makes one request).
const (
	defaultInterval = 45 * time.Minute
	minInterval     = 40 * time.Minute
	// The station list (name, position) rarely changes.
	stationsEvery = 6 * time.Hour
)

func env(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}

func main() {
	reimport := flag.Bool("reimport", false, "rebuild measurements from the archive and exit")
	flag.Parse()
	logger := log.New(os.Stdout, "", log.LstdFlags)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		logger.Fatal("set DATABASE_URL")
	}
	db, err := store.Open(ctx, dbURL)
	if err != nil {
		logger.Fatal(err)
	}
	defer db.Close()
	if err := db.Migrate(ctx); err != nil {
		logger.Fatal(err)
	}

	loc, err := time.LoadLocation(env("STATION_TZ", "Europe/Belgrade"))
	if err != nil {
		logger.Fatalf("STATION_TZ: %v", err)
	}
	in := &ingest.Ingester{Archive: &archive.Store{Root: env("ARCHIVE_DIR", "data/archive")}, DB: db, Loc: loc, Log: logger}

	if *reimport {
		n, err := in.Reimport(ctx, in.Archive.Root)
		if err != nil {
			logger.Fatal(err)
		}
		logger.Printf("reimport: %d values restored", n)
		return
	}

	pub, priv := os.Getenv("FC_PUBLIC_KEY"), os.Getenv("FC_PRIVATE_KEY")
	if pub == "" || priv == "" {
		logger.Fatal("set FC_PUBLIC_KEY and FC_PRIVATE_KEY in .env")
	}
	in.Src = fieldclimate.New(pub, priv)

	sts, err := in.SyncStations(ctx)
	if err != nil {
		logger.Fatalf("station list: %v (check the keys in .env)", err)
	}
	logger.Printf("vinograd %s: %d station(s) on the account", version.Version, len(sts))
	for _, s := range sts {
		n, err := in.Backfill(ctx, s)
		if err != nil {
			logger.Printf("history import for %s stopped: %v (will resume on next start)", s.ID(), err)
			continue
		}
		logger.Printf("station %s: history imported, %d new values", s.ID(), n)
	}

	every, err := time.ParseDuration(env("INTERVAL", defaultInterval.String()))
	if err != nil {
		logger.Fatalf("INTERVAL: %v", err)
	}
	if every <= 0 {
		return
	}
	if every < minInterval {
		logger.Printf("INTERVAL %s is too short for the FieldClimate quota (48 requests per station a day), using %s", every, minInterval)
		every = minInterval
	}
	synced := time.Now()
	t := time.NewTicker(every)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
			if time.Since(synced) >= stationsEvery {
				if s, err := in.SyncStations(ctx); err == nil {
					sts, synced = s, time.Now()
				} else {
					logger.Printf("station list: %v", err)
				}
			}
			if err := in.Pull(ctx, sts); err != nil {
				logger.Printf("pull: %v", err)
			}
		}
	}
}
