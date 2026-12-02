package forecast

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// Elevation looks up terrain height from Open-Meteo's elevation API
// (Copernicus DEM GLO-90, free, no key). A phone's GPS height is often 10 to
// 15 m off, so row elevations come from the terrain model instead.
type Elevation struct {
	BaseURL string // default https://api.open-meteo.com/v1/elevation
	HTTP    *http.Client
}

// maxPerRequest is Open-Meteo's limit of coordinates in one request.
const maxPerRequest = 100

// Lookup returns the elevation in metres for each [lat, lon] point, in order.
func (e *Elevation) Lookup(ctx context.Context, pts [][2]float64) ([]float64, error) {
	base := e.BaseURL
	if base == "" {
		base = "https://api.open-meteo.com/v1/elevation"
	}
	hc := e.HTTP
	if hc == nil {
		hc = &http.Client{Timeout: 15 * time.Second}
	}
	out := make([]float64, 0, len(pts))
	for start := 0; start < len(pts); start += maxPerRequest {
		end := min(start+maxPerRequest, len(pts))
		lats, lons := make([]string, 0, end-start), make([]string, 0, end-start)
		for _, p := range pts[start:end] {
			lats = append(lats, strconv.FormatFloat(p[0], 'f', 6, 64))
			lons = append(lons, strconv.FormatFloat(p[1], 'f', 6, 64))
		}
		q := url.Values{}
		q.Set("latitude", strings.Join(lats, ","))
		q.Set("longitude", strings.Join(lons, ","))
		req, err := http.NewRequestWithContext(ctx, http.MethodGet, base+"?"+q.Encode(), nil)
		if err != nil {
			return nil, err
		}
		resp, err := hc.Do(req)
		if err != nil {
			return nil, err
		}
		var body struct {
			Elevation []float64 `json:"elevation"`
		}
		err = json.NewDecoder(resp.Body).Decode(&body)
		resp.Body.Close()
		if resp.StatusCode != http.StatusOK {
			return nil, fmt.Errorf("elevation: HTTP %d", resp.StatusCode)
		}
		if err != nil {
			return nil, err
		}
		if len(body.Elevation) != end-start {
			return nil, fmt.Errorf("elevation: got %d values for %d points", len(body.Elevation), end-start)
		}
		out = append(out, body.Elevation...)
	}
	return out, nil
}
