package auth

import (
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

func app() http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.Write([]byte("ok")) })
}

func do(h http.Handler, method, path string, form url.Values, cookie *http.Cookie) *httptest.ResponseRecorder {
	var r *http.Request
	if form != nil {
		r = httptest.NewRequest(method, path, strings.NewReader(form.Encode()))
		r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	} else {
		r = httptest.NewRequest(method, path, nil)
	}
	if cookie != nil {
		r.AddCookie(cookie)
	}
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	return w
}

func TestNoPasswordMeansOpen(t *testing.T) {
	h := (&Guard{}).Wrap(app())
	if w := do(h, "GET", "/api/today", nil, nil); w.Code != 200 {
		t.Fatalf("got %d", w.Code)
	}
	var g *Guard
	if w := do(g.Wrap(app()), "GET", "/", nil, nil); w.Code != 200 {
		t.Fatalf("nil guard: got %d", w.Code)
	}
}

func TestLoginFlow(t *testing.T) {
	now := time.Date(2026, 12, 1, 12, 0, 0, 0, time.UTC)
	g := &Guard{User: "peda", Password: "tajna", Now: func() time.Time { return now }}
	h := g.Wrap(app())

	if w := do(h, "GET", "/api/today", nil, nil); w.Code != 401 {
		t.Fatalf("api without login: %d", w.Code)
	}
	if w := do(h, "GET", "/", nil, nil); w.Code != 303 || w.Header().Get("Location") != "/login" {
		t.Fatalf("page without login: %d %s", w.Code, w.Header().Get("Location"))
	}
	if w := do(h, "GET", "/login", nil, nil); w.Code != 200 || !strings.Contains(w.Body.String(), "Prijavi se") {
		t.Fatalf("login page: %d", w.Code)
	}
	if w := do(h, "POST", "/login", url.Values{"user": {"peda"}, "password": {"pogresna"}}, nil); w.Code != 401 {
		t.Fatalf("wrong password: %d", w.Code)
	}
	w := do(h, "POST", "/login", url.Values{"user": {"peda"}, "password": {"tajna"}}, nil)
	if w.Code != 303 {
		t.Fatalf("login: %d", w.Code)
	}
	c := w.Result().Cookies()[0]
	if !c.HttpOnly {
		t.Fatal("cookie must be HttpOnly")
	}
	if w := do(h, "GET", "/api/today", nil, c); w.Code != 200 {
		t.Fatalf("api with cookie: %d", w.Code)
	}
	// Forged or tampered cookie.
	bad := *c
	bad.Value = "9999999999." + strings.SplitN(c.Value, ".", 2)[1]
	if w := do(h, "GET", "/api/today", nil, &bad); w.Code != 401 {
		t.Fatalf("tampered cookie: %d", w.Code)
	}
	// Password change signs out.
	g2 := &Guard{User: "peda", Password: "nova", Now: g.Now}
	if w := do(g2.Wrap(app()), "GET", "/api/today", nil, c); w.Code != 401 {
		t.Fatalf("old cookie after password change: %d", w.Code)
	}
	// Expiry.
	now = now.Add(181 * 24 * time.Hour)
	if w := do(h, "GET", "/api/today", nil, c); w.Code != 401 {
		t.Fatalf("expired cookie: %d", w.Code)
	}
}

func TestLockout(t *testing.T) {
	g := &Guard{User: "u", Password: "p"}
	g.failures = map[string]*failure{}
	for i := 0; i < maxFailures; i++ {
		g.fail("1.2.3.4")
	}
	if !g.locked("1.2.3.4") || g.locked("5.6.7.8") {
		t.Fatal("lockout per IP")
	}
}

// The phone reads the app's name and icons without the cookie; nothing else is open.
func TestPublicFiles(t *testing.T) {
	h := (&Guard{User: "u", Password: "p"}).Wrap(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {}))
	for path, want := range map[string]int{"/manifest.json": 200, "/icons/Icon-192.png": 200, "/icons/badge-96.png": 200, "/": 303, "/main.dart.js": 303, "/push-sw.js": 303, "/icons/../api/today": 303, "/api/push/key": 401} {
		if w := do(h, "GET", path, nil, nil); w.Code != want {
			t.Errorf("%s: %d, want %d", path, w.Code, want)
		}
	}
	if w := do(h, "POST", "/manifest.json", nil, nil); w.Code != 303 {
		t.Errorf("POST: %d", w.Code)
	}
}
