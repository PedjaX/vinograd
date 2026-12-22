package api

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"

	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/push"
	"vinograd/backend/internal/store"
)

// Pusher sends notifications to devices.
type Pusher interface {
	PublicKey() string
	Send(ctx context.Context, to store.PushSubscription, m push.Message) error
}

// SubscriptionJSON is the browser's PushSubscription plus the app's language.
type SubscriptionJSON struct {
	Endpoint string `json:"endpoint"`
	Keys     struct {
		P256dh string `json:"p256dh"`
		Auth   string `json:"auth"`
	} `json:"keys"`
	Lang string `json:"lang"`
}

func (s *Server) pushKey(w http.ResponseWriter, _ *http.Request) {
	if s.Push == nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "notifications are off"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"key": s.Push.PublicKey()})
}

func readSubscription(w http.ResponseWriter, r *http.Request) (SubscriptionJSON, bool) {
	var j SubscriptionJSON
	err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<14)).Decode(&j)
	if err == nil && j.Endpoint == "" {
		err = errors.New("endpoint is missing")
	}
	if err != nil {
		badRequest(w, err)
	}
	return j, err == nil
}

// savePush turns notifications on for a device. The app repeats it at every
// start, so a renewed subscription reaches the server too.
func (s *Server) savePush(w http.ResponseWriter, r *http.Request) {
	j, ok := readSubscription(w, r)
	if !ok {
		return
	}
	sub := store.PushSubscription{Endpoint: j.Endpoint, P256dh: j.Keys.P256dh, Auth: j.Keys.Auth, Lang: s.Catalog.Match(j.Lang)}
	if err := push.Check(sub); err != nil {
		badRequest(w, err)
		return
	}
	p, err := s.parcel(r.Context())
	if err == nil {
		err = s.DB.SavePushSubscription(r.Context(), p.VineyardID, sub)
	}
	if err != nil {
		s.fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (s *Server) deletePush(w http.ResponseWriter, r *http.Request) {
	j, ok := readSubscription(w, r)
	if !ok {
		return
	}
	if err := s.DB.DeletePushSubscription(r.Context(), j.Endpoint); err != nil {
		s.fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// testPush sends a trial notification to one saved device.
func (s *Server) testPush(w http.ResponseWriter, r *http.Request) {
	j, ok := readSubscription(w, r)
	if !ok {
		return
	}
	p, err := s.parcel(r.Context())
	if err != nil {
		s.fail(w, err)
		return
	}
	subs, err := s.DB.PushSubscriptions(r.Context(), p.VineyardID)
	if err != nil {
		s.fail(w, err)
		return
	}
	for _, sub := range subs {
		if sub.Endpoint != j.Endpoint || s.Push == nil {
			continue
		}
		T := func(key string) string { return s.Catalog.T(sub.Lang, i18n.M(key)) }
		if err := s.send(r.Context(), sub, push.Message{Title: T("push.test.title"), Body: T("push.test.body"), Tag: "test"}); err != nil {
			s.logf("push test: %v", err)
			writeJSON(w, http.StatusBadGateway, map[string]string{"error": T("push.test.failed")})
			return
		}
		w.WriteHeader(http.StatusNoContent)
		return
	}
	writeJSON(w, http.StatusNotFound, map[string]string{"error": "unknown device"})
}
