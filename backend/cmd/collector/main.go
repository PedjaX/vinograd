// Command collector pulls raw data from FieldClimate for every station on the
// account and writes each response to the local archive (backup independent of Pessl).
//
// Configuration (environment variables, never committed):
//
//	FC_PUBLIC_KEY, FC_PRIVATE_KEY  FieldClimate HMAC keys
//	ARCHIVE_DIR                    archive root (default ./data/archive)
//	INTERVAL                       pull interval, e.g. 15m (default: run once and exit)
package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"os/signal"
	"time"

	"vinograd/backend/internal/archive"
	"vinograd/backend/internal/fieldclimate"
)

func main() {
	pub, priv := os.Getenv("FC_PUBLIC_KEY"), os.Getenv("FC_PRIVATE_KEY")
	if pub == "" || priv == "" {
		log.Fatal("set FC_PUBLIC_KEY and FC_PRIVATE_KEY")
	}
	dir := os.Getenv("ARCHIVE_DIR")
	if dir == "" {
		dir = "data/archive"
	}
	c := fieldclimate.New(pub, priv)
	store := &archive.Store{Root: dir}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt)
	defer stop()

	every, _ := time.ParseDuration(os.Getenv("INTERVAL"))
	for {
		if err := pull(ctx, c, store); err != nil {
			log.Printf("pull failed: %v", err)
		}
		if every <= 0 {
			return
		}
		select {
		case <-ctx.Done():
			return
		case <-time.After(every):
		}
	}
}

func pull(ctx context.Context, c *fieldclimate.Client, store *archive.Store) error {
	now := time.Now()
	stations, raw, err := c.UserStations(ctx)
	if err != nil {
		return err
	}
	for _, s := range stations {
		id := s.ID()
		if err := store.Append(id, "/user/stations", raw, now); err != nil {
			return err
		}
		// The last 12 raw records overlap between pulls on purpose; duplicates are removed on import.
		path := fmt.Sprintf("/data/%s/%s/last/%d", id, fieldclimate.Raw, 12)
		body, err := c.DataLast(ctx, id, fieldclimate.Raw, 12)
		if err != nil {
			log.Printf("station %s: %v", id, err)
			continue
		}
		if err := store.Append(id, path, body, now); err != nil {
			return err
		}
		log.Printf("station %s: archived %d bytes", id, len(body))
	}
	return nil
}
