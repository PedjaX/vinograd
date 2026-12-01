package fieldclimate

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestSignKnownValue(t *testing.T) {
	// Reference computed independently with Python's hmac module:
	// hmac.new(b"priv", b"GET/user/stationsWed, 25 Nov 2014 12:45:26 GMTpub", sha256).hexdigest()
	got := Sign("priv", "GET", "/user/stations", "Wed, 25 Nov 2014 12:45:26 GMT", "pub")
	want := "f2abdd74d7fd0000d1f5b0ee6447db662e65c3df5e80797c7c2546b8f84acca0"
	if got != want {
		t.Fatalf("Sign = %s, want %s", got, want)
	}
}

func TestFormatDate(t *testing.T) {
	ts := time.Date(2014, 11, 25, 12, 45, 26, 0, time.UTC)
	if got := FormatDate(ts); got != "Tue, 25 Nov 2014 12:45:26 GMT" {
		t.Fatalf("FormatDate = %q", got)
	}
}

func TestDoSendsSignedHeaders(t *testing.T) {
	fixed := time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)
	var gotAuth, gotDate, gotPath string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotAuth, gotDate, gotPath = r.Header.Get("Authorization"), r.Header.Get("Date"), r.URL.Path
		w.Write([]byte(`[{"name":{"original":"00208E6F","custom":"Vinograd"},"position":{"geo":{"coordinates":[19.85,45.25]},"altitude":120}}]`))
	}))
	defer srv.Close()

	c := New("pub", "priv")
	c.BaseURL = srv.URL
	c.Now = func() time.Time { return fixed }

	st, raw, err := c.UserStations(context.Background())
	if err != nil {
		t.Fatal(err)
	}
	if len(raw) == 0 || len(st) != 1 || st[0].ID() != "00208E6F" {
		t.Fatalf("unexpected stations: %+v", st)
	}
	if gotPath != "/user/stations" {
		t.Fatalf("path = %q", gotPath)
	}
	wantDate := "Tue, 01 Dec 2026 10:00:00 GMT"
	if gotDate != wantDate {
		t.Fatalf("Date = %q", gotDate)
	}
	wantAuth := "hmac pub:" + Sign("priv", "GET", "/user/stations", wantDate, "pub")
	if gotAuth != wantAuth {
		t.Fatalf("Authorization = %q, want %q", gotAuth, wantAuth)
	}
}

func TestDoReturnsAPIError(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
	}))
	defer srv.Close()
	c := New("pub", "priv")
	c.BaseURL = srv.URL
	_, err := c.DataLast(context.Background(), "X", Raw, 5)
	if e, ok := err.(*APIError); !ok || e.Status != 401 {
		t.Fatalf("err = %v", err)
	}
}
