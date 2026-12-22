package push

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/ecdh"
	"crypto/hkdf"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"vinograd/backend/internal/store"
)

// decrypt reads a message the way the browser does (RFC 8291, RFC 8188).
func decrypt(t *testing.T, key *ecdh.PrivateKey, auth, body []byte) []byte {
	t.Helper()
	salt, idlen := body[:16], int(body[20])
	senderPub, data := body[21:21+idlen], body[21+idlen:]
	pub, err := ecdh.P256().NewPublicKey(senderPub)
	if err != nil {
		t.Fatal(err)
	}
	secret, err := key.ECDH(pub)
	if err != nil {
		t.Fatal(err)
	}
	ikm, _ := hkdf.Key(sha256.New, secret, auth, "WebPush: info\x00"+string(key.PublicKey().Bytes())+string(senderPub), 32)
	cek, _ := hkdf.Key(sha256.New, ikm, salt, "Content-Encoding: aes128gcm\x00", 16)
	nonce, _ := hkdf.Key(sha256.New, ikm, salt, "Content-Encoding: nonce\x00", 12)
	block, _ := aes.NewCipher(cek)
	gcm, _ := cipher.NewGCM(block)
	plain, err := gcm.Open(nil, nonce, data, nil)
	if err != nil {
		t.Fatal(err)
	}
	return []byte(strings.TrimSuffix(strings.TrimRight(string(plain), "\x00"), "\x02"))
}

func TestSend(t *testing.T) {
	status := http.StatusCreated
	var body []byte
	var head http.Header
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		body, _ = io.ReadAll(r.Body)
		head = r.Header
		w.WriteHeader(status)
	}))
	defer srv.Close()
	key, _ := ecdh.P256().GenerateKey(rand.Reader)
	auth := make([]byte, 16)
	rand.Read(auth)
	b64 := base64.RawURLEncoding.EncodeToString
	to := store.PushSubscription{Endpoint: srv.URL + "/abc", P256dh: b64(key.PublicKey().Bytes()), Auth: b64(auth)}

	priv, pub, err := GenerateKeys()
	if err != nil {
		t.Fatal(err)
	}
	s := &Sender{Private: priv, Public: pub, Contact: "https://example.com"}
	want := Message{Title: "Mraz: sutra", Body: "Noću do -1,5°.", Tag: "frost"}
	if err := s.Send(context.Background(), to, want); err != nil {
		t.Fatal(err)
	}
	var got Message
	if err := json.Unmarshal(decrypt(t, key, auth, body), &got); err != nil || got != want {
		t.Fatalf("got %+v %v", got, err)
	}
	if head.Get("TTL") != "43200" || head.Get("Urgency") != "high" || !strings.HasPrefix(head.Get("Authorization"), "vapid t=") {
		t.Fatalf("headers %v", head)
	}
	claims := strings.Split(head.Get("Authorization"), ".")[1]
	if c, _ := base64.RawURLEncoding.DecodeString(claims); !strings.Contains(string(c), `"sub":"https://example.com"`) {
		t.Fatalf("claims %s", c)
	}
	status = http.StatusGone
	if err := s.Send(context.Background(), to, want); !errors.Is(err, ErrGone) {
		t.Fatalf("410: %v", err)
	}
	status = http.StatusInternalServerError
	if err := s.Send(context.Background(), to, want); err == nil || errors.Is(err, ErrGone) || strings.Contains(err.Error(), "/abc") {
		t.Fatalf("500: %v", err)
	}
}

func TestCheck(t *testing.T) {
	k, a := base64.RawURLEncoding.EncodeToString(make([]byte, 65)), base64.RawURLEncoding.EncodeToString(make([]byte, 16))
	for url, ok := range map[string]bool{
		"https://fcm.googleapis.com/fcm/send/x":         true,
		"https://web.push.apple.com/x":                  true,
		"https://updates.push.services.mozilla.com/x":   true,
		"https://wns2-db5p.notify.windows.com/w/?t=x":   true,
		"http://fcm.googleapis.com/x":                   false,
		"https://127.0.0.1/x":                           false,
		"https://evil.example/fcm.googleapis.com":       false,
		"https://fcm.googleapis.com.evil.example/x":     false,
		"https://fcm.googleapis.com:8443/x":             false,
		"https://fcm.googleapis.com@evil.example/hello": false,
	} {
		if err := Check(store.PushSubscription{Endpoint: url, P256dh: k, Auth: a}); (err == nil) != ok {
			t.Errorf("%s: %v", url, err)
		}
	}
	if Check(store.PushSubscription{Endpoint: "https://web.push.apple.com/x", P256dh: "AA", Auth: a}) == nil {
		t.Error("short key accepted")
	}
}
