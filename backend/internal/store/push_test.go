package store

import (
	"context"
	"os"
	"testing"
	"time"
)

func TestPush(t *testing.T) {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	s, err := Open(ctx, url)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	if _, err := s.DB.Exec(ctx, `DROP SCHEMA public CASCADE; CREATE SCHEMA public`); err != nil {
		t.Fatal(err)
	}
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err := s.EnsureStation(ctx, "ST"); err != nil {
		t.Fatal(err)
	}
	p, err := s.EnsureParcel(ctx, "ST")
	if err != nil {
		t.Fatal(err)
	}
	v := p.VineyardID

	// The key pair is made once.
	n := 0
	gen := func() (string, string, error) { n++; return "priv", "pub", nil }
	for range 2 {
		if priv, pub, err := s.PushKeys(ctx, gen); err != nil || priv != "priv" || pub != "pub" {
			t.Fatalf("keys %q %q %v", priv, pub, err)
		}
	}
	if n != 1 {
		t.Fatalf("generated %d times", n)
	}

	// The same device twice stays one device.
	for _, auth := range []string{"a", "b"} {
		if err := s.SavePushSubscription(ctx, v, PushSubscription{Endpoint: "https://x/1", P256dh: "k", Auth: auth, Lang: "sr-Latn"}); err != nil {
			t.Fatal(err)
		}
	}
	subs, err := s.PushSubscriptions(ctx, v)
	if err != nil || len(subs) != 1 || subs[0].Auth != "b" {
		t.Fatalf("subs %+v %v", subs, err)
	}
	if err := s.DeletePushSubscription(ctx, "https://x/1"); err != nil {
		t.Fatal(err)
	}
	if subs, _ := s.PushSubscriptions(ctx, v); len(subs) != 0 {
		t.Fatalf("still there: %+v", subs)
	}

	day := time.Date(2027, 4, 12, 0, 0, 0, 0, time.UTC)
	a := PushAlert{Key: "frost", Level: 1, Stage: 1, Date: day, ActBy: day, SentAt: day.Add(8 * time.Hour)}
	if err := s.SavePushAlert(ctx, v, a); err != nil {
		t.Fatal(err)
	}
	gone := day.Add(9 * time.Hour)
	a.Stage, a.GoneAt, a.LastSpray = 2, &gone, &day
	if err := s.SavePushAlert(ctx, v, a); err != nil {
		t.Fatal(err)
	}
	all, err := s.PushAlerts(ctx, v)
	g := all["frost"]
	if err != nil || len(all) != 1 || g.Stage != 2 || !g.Date.Equal(day) || !g.SentAt.Equal(a.SentAt) || g.GoneAt == nil || !g.GoneAt.Equal(gone) || g.LastSpray == nil || !g.LastSpray.Equal(day) {
		t.Fatalf("alerts %+v %v", all, err)
	}
}
