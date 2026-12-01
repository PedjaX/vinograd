// Package fieldclimate is a minimal client for the Pessl FieldClimate API v2.
//
// Authentication follows the HMAC scheme from https://api.fieldclimate.com/v2/docs/:
// signature = hex(HMAC-SHA256(privateKey, method + path + date + publicKey)),
// sent as "Authorization: hmac {publicKey}:{signature}" with a "Date" header in RFC 2616 format.
package fieldclimate

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"
)

// DefaultBaseURL is the FieldClimate API v2 endpoint.
const DefaultBaseURL = "https://api.fieldclimate.com/v2"

// Client talks to FieldClimate with one user's HMAC key pair.
// Keys must stay on the server; never ship them in a client app.
type Client struct {
	BaseURL    string
	PublicKey  string
	PrivateKey string
	HTTP       *http.Client
	// Now is overridable in tests.
	Now func() time.Time
}

// New returns a client with sane defaults.
func New(publicKey, privateKey string) *Client {
	return &Client{
		BaseURL:    DefaultBaseURL,
		PublicKey:  publicKey,
		PrivateKey: privateKey,
		HTTP:       &http.Client{Timeout: 30 * time.Second},
		Now:        time.Now,
	}
}

// Sign returns the hex HMAC-SHA256 signature for one request.
func Sign(privateKey, method, path, date, publicKey string) string {
	mac := hmac.New(sha256.New, []byte(privateKey))
	mac.Write([]byte(method + path + date + publicKey))
	return hex.EncodeToString(mac.Sum(nil))
}

// FormatDate returns t in the RFC 2616 form FieldClimate expects, e.g. "Wed, 25 Nov 2014 12:45:26 GMT".
func FormatDate(t time.Time) string {
	return t.UTC().Format(http.TimeFormat)
}

// APIError is returned for non-2xx responses.
type APIError struct {
	Status int
	Body   string
}

func (e *APIError) Error() string {
	return fmt.Sprintf("fieldclimate: HTTP %d: %s", e.Status, e.Body)
}

// Do performs a signed request and returns the raw response body.
// path must start with "/" and is relative to BaseURL (e.g. "/user/stations").
func (c *Client) Do(ctx context.Context, method, path string, body any) ([]byte, error) {
	var rdr io.Reader
	if body != nil {
		b, err := json.Marshal(body)
		if err != nil {
			return nil, err
		}
		rdr = strings.NewReader(string(b))
	}
	req, err := http.NewRequestWithContext(ctx, method, strings.TrimRight(c.BaseURL, "/")+path, rdr)
	if err != nil {
		return nil, err
	}
	date := FormatDate(c.Now())
	req.Header.Set("Accept", "application/json")
	req.Header.Set("Date", date)
	req.Header.Set("Authorization", "hmac "+c.PublicKey+":"+Sign(c.PrivateKey, method, path, date, c.PublicKey))
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, err
	}
	if resp.StatusCode < 200 || resp.StatusCode > 299 {
		return raw, &APIError{Status: resp.StatusCode, Body: string(raw)}
	}
	return raw, nil
}

// Station is the subset of station fields the app needs.
type Station struct {
	Name struct {
		Original string `json:"original"`
		Custom   string `json:"custom"`
	} `json:"name"`
	Position struct {
		Geo struct {
			// GeoJSON order: [longitude, latitude]
			Coordinates []float64 `json:"coordinates"`
		} `json:"geo"`
		Altitude float64 `json:"altitude"`
	} `json:"position"`
	Dates struct {
		MinDate string `json:"min_date"`
		MaxDate string `json:"max_date"`
	} `json:"dates"`
}

// ID returns the station's serial (original name).
func (s Station) ID() string { return s.Name.Original }

// UserStations lists the stations on the account (GET /user/stations). The raw body is returned for archiving.
func (c *Client) UserStations(ctx context.Context) ([]Station, []byte, error) {
	raw, err := c.Do(ctx, http.MethodGet, "/user/stations", nil)
	if err != nil {
		return nil, raw, err
	}
	var out []Station
	if err := json.Unmarshal(raw, &out); err != nil {
		return nil, raw, fmt.Errorf("fieldclimate: decode stations: %w", err)
	}
	return out, raw, nil
}

// Group is a FieldClimate data aggregation.
type Group string

const (
	Raw    Group = "raw"
	Hourly Group = "hourly"
	Daily  Group = "daily"
)

// DataLast fetches the last n records (GET /data/{station}/{group}/last/{n}).
func (c *Client) DataLast(ctx context.Context, station string, g Group, n int) ([]byte, error) {
	return c.Do(ctx, http.MethodGet, fmt.Sprintf("/data/%s/%s/last/%d", station, g, n), nil)
}

// DataRange fetches records between two times (GET /data/{station}/{group}/from/{unix}/to/{unix}).
// TODO: confirm this route shape against the official Postman collection; the text docs only show "last".
func (c *Client) DataRange(ctx context.Context, station string, g Group, from, to time.Time) ([]byte, error) {
	return c.Do(ctx, http.MethodGet, fmt.Sprintf("/data/%s/%s/from/%d/to/%d", station, g, from.Unix(), to.Unix()), nil)
}
