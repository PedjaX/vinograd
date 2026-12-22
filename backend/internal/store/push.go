package store

import (
	"context"
	"time"
)

// PushSubscription is a device that receives notifications.
type PushSubscription struct {
	Endpoint string
	P256dh   string
	Auth     string
	Lang     string
}

// PushAlert is what was last sent about one subject (frost or a disease).
type PushAlert struct {
	Key       string
	Level     int
	Stage     int
	Date      time.Time // calendar day, UTC midnight
	ActBy     time.Time // calendar day, UTC midnight
	SentAt    time.Time
	GoneAt    *time.Time
	LastSpray *time.Time // calendar day, UTC midnight
}

// PushKeys returns the server's key pair for web push. The first call stores
// the pair made by generate.
func (s *Store) PushKeys(ctx context.Context, generate func() (private, public string, err error)) (private, public string, err error) {
	const get = `SELECT private_key, public_key FROM push_keys`
	if err := s.DB.QueryRow(ctx, get).Scan(&private, &public); err == nil {
		return private, public, nil
	}
	if private, public, err = generate(); err != nil {
		return "", "", err
	}
	if _, err := s.DB.Exec(ctx, `INSERT INTO push_keys (private_key, public_key) VALUES ($1, $2) ON CONFLICT DO NOTHING`, private, public); err != nil {
		return "", "", err
	}
	err = s.DB.QueryRow(ctx, get).Scan(&private, &public)
	return private, public, err
}

// PushSubscriptions lists the vineyard's devices.
func (s *Store) PushSubscriptions(ctx context.Context, vineyardID int64) ([]PushSubscription, error) {
	rows, err := s.DB.Query(ctx, `SELECT endpoint, p256dh, auth, lang FROM push_subscriptions WHERE vineyard_id = $1 ORDER BY created_at, endpoint`, vineyardID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []PushSubscription
	for rows.Next() {
		var p PushSubscription
		if err := rows.Scan(&p.Endpoint, &p.P256dh, &p.Auth, &p.Lang); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// SavePushSubscription adds a device or refreshes its keys.
func (s *Store) SavePushSubscription(ctx context.Context, vineyardID int64, p PushSubscription) error {
	_, err := s.DB.Exec(ctx, `INSERT INTO push_subscriptions (endpoint, vineyard_id, p256dh, auth, lang) VALUES ($1, $2, $3, $4, $5)
ON CONFLICT (endpoint) DO UPDATE SET vineyard_id = EXCLUDED.vineyard_id, p256dh = EXCLUDED.p256dh, auth = EXCLUDED.auth, lang = EXCLUDED.lang`,
		p.Endpoint, vineyardID, p.P256dh, p.Auth, p.Lang)
	return err
}

// DeletePushSubscription removes a device; an unknown one is not an error.
func (s *Store) DeletePushSubscription(ctx context.Context, endpoint string) error {
	_, err := s.DB.Exec(ctx, `DELETE FROM push_subscriptions WHERE endpoint = $1`, endpoint)
	return err
}

// PushAlerts returns what was already sent, by key.
func (s *Store) PushAlerts(ctx context.Context, vineyardID int64) (map[string]PushAlert, error) {
	rows, err := s.DB.Query(ctx, `SELECT key, level, stage, date, act_by, sent_at, gone_at, last_spray FROM push_alerts WHERE vineyard_id = $1`, vineyardID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[string]PushAlert{}
	for rows.Next() {
		var a PushAlert
		if err := rows.Scan(&a.Key, &a.Level, &a.Stage, &a.Date, &a.ActBy, &a.SentAt, &a.GoneAt, &a.LastSpray); err != nil {
			return nil, err
		}
		out[a.Key] = a
	}
	return out, rows.Err()
}

// SavePushAlert stores the state of one alert.
func (s *Store) SavePushAlert(ctx context.Context, vineyardID int64, a PushAlert) error {
	_, err := s.DB.Exec(ctx, `INSERT INTO push_alerts (vineyard_id, key, level, stage, date, act_by, sent_at, gone_at, last_spray)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
ON CONFLICT (vineyard_id, key) DO UPDATE SET level = EXCLUDED.level, stage = EXCLUDED.stage, date = EXCLUDED.date, act_by = EXCLUDED.act_by,
  sent_at = EXCLUDED.sent_at, gone_at = EXCLUDED.gone_at, last_spray = EXCLUDED.last_spray`,
		vineyardID, a.Key, a.Level, a.Stage, a.Date, a.ActBy, a.SentAt, a.GoneAt, a.LastSpray)
	return err
}
