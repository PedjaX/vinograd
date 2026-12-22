// Package push sends notifications to phones and browsers through Web Push:
// the browser's own service (Google, Apple, Mozilla, Microsoft) delivers them,
// encrypted for the device, so no account or extra app is needed.
package push

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"

	webpush "github.com/SherClockHolmes/webpush-go"

	"vinograd/backend/internal/store"
)

// ErrGone means the device no longer accepts notifications (uninstalled, or
// the permission was withdrawn); its subscription should be removed.
var ErrGone = errors.New("push: the subscription is no longer valid")

// Message is what the service worker (app/web/push-sw.js) shows.
type Message struct {
	Title string `json:"title"`
	Body  string `json:"body"`
	Tag   string `json:"tag"` // a newer notification with the same tag replaces the older one
}

// TTL is how long the service keeps a message for a phone that is off.
const TTL = 12 * time.Hour

// Sender sends messages with the server's key pair.
type Sender struct {
	Private, Public string
	Contact         string       // https address that identifies the sender to the push services
	HTTP            *http.Client // default: 20 s timeout, no redirects
}

// GenerateKeys makes a key pair.
func GenerateKeys() (private, public string, err error) { return webpush.GenerateVAPIDKeys() }

// PublicKey is what the browser needs to subscribe.
func (s *Sender) PublicKey() string { return s.Public }

// The push services of the browsers; the server sends nowhere else.
var hosts = []string{"fcm.googleapis.com", ".push.apple.com", ".push.services.mozilla.com", ".notify.windows.com"}

// Check refuses a subscription that is not from a known push service.
func Check(p store.PushSubscription) error {
	u, err := url.Parse(p.Endpoint)
	if err != nil || u.Scheme != "https" || u.User != nil || u.Port() != "" || len(p.Endpoint) > 2000 {
		return errors.New("push: invalid endpoint")
	}
	known := false
	for _, h := range hosts {
		if u.Host == h || strings.HasPrefix(h, ".") && strings.HasSuffix(u.Host, h) {
			known = true
		}
	}
	if !known {
		return errors.New("push: unknown push service")
	}
	size := func(s string) int {
		b, err := base64.RawURLEncoding.DecodeString(strings.TrimRight(s, "="))
		if err != nil {
			return -1
		}
		return len(b)
	}
	if size(p.P256dh) != 65 || size(p.Auth) != 16 {
		return errors.New("push: invalid keys")
	}
	return nil
}

// Send delivers one message to one device.
func (s *Sender) Send(ctx context.Context, to store.PushSubscription, m Message) error {
	b, err := json.Marshal(m)
	if err != nil {
		return err
	}
	hc := s.HTTP
	if hc == nil {
		hc = &http.Client{Timeout: 20 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	}
	resp, err := webpush.SendNotificationWithContext(ctx, b,
		&webpush.Subscription{Endpoint: to.Endpoint, Keys: webpush.Keys{Auth: to.Auth, P256dh: to.P256dh}},
		&webpush.Options{HTTPClient: hc, Subscriber: s.Contact, TTL: int(TTL.Seconds()), Urgency: webpush.UrgencyHigh,
			VAPIDPublicKey: s.Public, VAPIDPrivateKey: s.Private})
	if err != nil {
		return fmt.Errorf("push: %w", err)
	}
	defer resp.Body.Close()
	switch {
	case resp.StatusCode == http.StatusNotFound || resp.StatusCode == http.StatusGone:
		return ErrGone
	case resp.StatusCode >= 300:
		msg, _ := io.ReadAll(io.LimitReader(resp.Body, 300))
		return fmt.Errorf("push: %s answered %d: %s", host(to.Endpoint), resp.StatusCode, strings.TrimSpace(string(msg)))
	}
	return nil
}

// host names the service without the secret part of the address.
func host(endpoint string) string {
	if u, err := url.Parse(endpoint); err == nil {
		return u.Host
	}
	return "?"
}
