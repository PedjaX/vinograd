// Package auth puts a password login in front of the app.
//
// One user for now (APP_USER / APP_PASSWORD). After a successful login the
// browser gets a signed cookie valid for Days days, renewed on every visit, so
// a phone stays signed in. The signing key is derived from the password:
// changing the password signs everybody out.
package auth

import (
	"crypto/hmac"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"html/template"
	"net"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"
)

const cookieName = "vinograd_session"

// Guard checks the login. A nil *Guard or an empty password lets everybody in
// (local use on one computer).
type Guard struct {
	User     string
	Password string
	Days     int // session length (default 180)
	Now      func() time.Time

	mu       sync.Mutex
	failures map[string]*failure // by client IP
}

type failure struct {
	n     int
	until time.Time
}

const (
	maxFailures = 10
	lockout     = 15 * time.Minute
)

func (g *Guard) enabled() bool { return g != nil && g.Password != "" }

func (g *Guard) now() time.Time {
	if g.Now != nil {
		return g.Now()
	}
	return time.Now()
}

func (g *Guard) ttl() time.Duration {
	d := g.Days
	if d <= 0 {
		d = 180
	}
	return time.Duration(d) * 24 * time.Hour
}

func (g *Guard) key() []byte {
	k := sha256.Sum256([]byte("vinograd-session\x00" + g.User + "\x00" + g.Password))
	return k[:]
}

func (g *Guard) sign(payload string) string {
	m := hmac.New(sha256.New, g.key())
	m.Write([]byte(payload))
	return base64.RawURLEncoding.EncodeToString(m.Sum(nil))
}

// token: "<expiry unix>.<signature>"
func (g *Guard) token(exp time.Time) string {
	p := strconv.FormatInt(exp.Unix(), 10)
	return p + "." + g.sign(p)
}

func (g *Guard) valid(tok string) bool {
	p, sig, ok := strings.Cut(tok, ".")
	if !ok || !hmac.Equal([]byte(sig), []byte(g.sign(p))) {
		return false
	}
	exp, err := strconv.ParseInt(p, 10, 64)
	return err == nil && g.now().Unix() < exp
}

func secure(r *http.Request) bool {
	return r.TLS != nil || strings.EqualFold(r.Header.Get("X-Forwarded-Proto"), "https")
}

func (g *Guard) setCookie(w http.ResponseWriter, r *http.Request) {
	exp := g.now().Add(g.ttl())
	http.SetCookie(w, &http.Cookie{
		Name: cookieName, Value: g.token(exp), Path: "/", Expires: exp,
		MaxAge: int(g.ttl().Seconds()), HttpOnly: true, Secure: secure(r), SameSite: http.SameSiteLaxMode,
	})
}

func clientIP(r *http.Request) string {
	// Behind Plesk's nginx the real address is in X-Real-IP / X-Forwarded-For.
	if ip := strings.TrimSpace(r.Header.Get("X-Real-IP")); ip != "" {
		return ip
	}
	if f := r.Header.Get("X-Forwarded-For"); f != "" {
		ip, _, _ := strings.Cut(f, ",")
		return strings.TrimSpace(ip)
	}
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return host
}

func (g *Guard) locked(ip string) bool {
	g.mu.Lock()
	defer g.mu.Unlock()
	f := g.failures[ip]
	return f != nil && g.now().Before(f.until)
}

func (g *Guard) fail(ip string) {
	g.mu.Lock()
	defer g.mu.Unlock()
	if g.failures == nil {
		g.failures = map[string]*failure{}
	}
	f := g.failures[ip]
	if f == nil || (!f.until.IsZero() && g.now().After(f.until)) {
		f = &failure{}
		g.failures[ip] = f
	}
	f.n++
	if f.n >= maxFailures {
		f.until = g.now().Add(lockout)
		f.n = 0
	}
}

func (g *Guard) succeed(ip string) {
	g.mu.Lock()
	defer g.mu.Unlock()
	delete(g.failures, ip)
}

func (g *Guard) check(user, pass string) bool {
	u := subtle.ConstantTimeCompare([]byte(strings.TrimSpace(user)), []byte(g.User))
	p := subtle.ConstantTimeCompare([]byte(pass), []byte(g.Password))
	return u&p == 1
}

// public: the app's name and icons. Browsers fetch them without the cookie when
// the app is added to the home screen; behind the login the phone would install
// a plain bookmark, which cannot receive notifications on an iPhone.
func public(r *http.Request) bool {
	if r.Method != http.MethodGet && r.Method != http.MethodHead {
		return false
	}
	switch r.URL.Path {
	case "/manifest.json", "/favicon.png", "/icons/Icon-192.png", "/icons/Icon-512.png", "/icons/Icon-maskable-192.png", "/icons/Icon-maskable-512.png", "/icons/badge-96.png":
		return true
	}
	return false
}

// Wrap protects h. /login and /logout are handled here; everything else needs
// the cookie. API calls without it get 401, pages are sent to /login.
func (g *Guard) Wrap(h http.Handler) http.Handler {
	if !g.enabled() {
		return h
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/login":
			g.login(w, r)
			return
		case "/logout":
			http.SetCookie(w, &http.Cookie{Name: cookieName, Value: "", Path: "/", MaxAge: -1, HttpOnly: true, Secure: secure(r), SameSite: http.SameSiteLaxMode})
			http.Redirect(w, r, "/login", http.StatusSeeOther)
			return
		}
		if public(r) {
			h.ServeHTTP(w, r)
			return
		}
		if c, err := r.Cookie(cookieName); err == nil && g.valid(c.Value) {
			// Renew at most once a day so a phone in regular use stays signed in.
			if exp, _, _ := strings.Cut(c.Value, "."); exp != "" {
				if e, err := strconv.ParseInt(exp, 10, 64); err == nil && time.Unix(e, 0).Sub(g.now()) < g.ttl()-24*time.Hour {
					g.setCookie(w, r)
				}
			}
			h.ServeHTTP(w, r)
			return
		}
		if strings.HasPrefix(r.URL.Path, "/api/") {
			w.Header().Set("Content-Type", "application/json; charset=utf-8")
			w.WriteHeader(http.StatusUnauthorized)
			w.Write([]byte(`{"error":"Prijava je istekla. Osvežite stranicu i prijavite se ponovo."}`))
			return
		}
		http.Redirect(w, r, "/login", http.StatusSeeOther)
	})
}

func (g *Guard) login(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	w.Header().Set("X-Frame-Options", "DENY")
	switch r.Method {
	case http.MethodGet:
		page(w, "", http.StatusOK)
	case http.MethodPost:
		ip := clientIP(r)
		if g.locked(ip) {
			page(w, "Previše pogrešnih pokušaja. Pokušajte ponovo za 15 minuta.", http.StatusTooManyRequests)
			return
		}
		if !g.check(r.PostFormValue("user"), r.PostFormValue("password")) {
			g.fail(ip)
			time.Sleep(time.Second) // slows down guessing
			page(w, "Pogrešno korisničko ime ili lozinka.", http.StatusUnauthorized)
			return
		}
		g.succeed(ip)
		g.setCookie(w, r)
		http.Redirect(w, r, "/", http.StatusSeeOther)
	default:
		w.WriteHeader(http.StatusMethodNotAllowed)
	}
}

var loginPage = template.Must(template.New("login").Parse(`<!doctype html>
<html lang="sr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Vinograd: prijava</title>
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#f4f1ea;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;color:#2b2b2b}
form{background:#fff;padding:28px 24px;border-radius:14px;box-shadow:0 2px 12px rgba(0,0,0,.08);width:100%;max-width:340px;margin:16px}
h1{font-size:22px;margin:0 0 18px;color:#4a6b2f}
label{display:block;font-size:14px;margin:12px 0 4px}
input{width:100%;box-sizing:border-box;font-size:17px;padding:10px 12px;border:1px solid #ccc;border-radius:8px}
button{margin-top:20px;width:100%;font-size:17px;padding:12px;border:0;border-radius:8px;background:#4a6b2f;color:#fff}
.err{color:#a32020;font-size:14px;margin:0 0 8px}
</style></head><body>
<form method="post" action="/login">
<h1>Vinograd</h1>
{{if .}}<p class="err">{{.}}</p>{{end}}
<label for="u">Korisničko ime</label>
<input id="u" name="user" autocomplete="username" autocapitalize="none" required>
<label for="p">Lozinka</label>
<input id="p" name="password" type="password" autocomplete="current-password" required>
<button type="submit">Prijavi se</button>
</form></body></html>`))

func page(w http.ResponseWriter, msg string, status int) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	loginPage.Execute(w, msg)
}
