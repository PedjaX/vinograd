package store

import (
	"context"
	"math"
	"strings"
	"time"

	"vinograd/backend/internal/models"
)

// Quantity is a weather variable the disease models use.
type Quantity int

const (
	QOther Quantity = iota
	QTemp
	QRH
	QRain
	QLeafWet
	QWind
	QWindMax
	QSolar
	QBattery
	QSolarPanel
)

// Classify maps a FieldClimate sensor to a quantity by its name (codes differ
// between station types, names are stable), and says which aggregate to use.
func Classify(name string) (Quantity, []string) {
	n := strings.ToLower(name)
	switch {
	case strings.Contains(n, "leaf wetness"):
		return QLeafWet, []string{"time", "sum", "avg"}
	case strings.Contains(n, "precipitation") || n == "rain":
		return QRain, []string{"sum"}
	case strings.Contains(n, "relative humidity"):
		return QRH, []string{"avg", "last"}
	case strings.Contains(n, "air temperature") && !strings.Contains(n, "dew"):
		return QTemp, []string{"avg", "last"}
	case strings.Contains(n, "wind speed max") || strings.Contains(n, "wind gust"):
		return QWindMax, []string{"max", "avg", "last"}
	case strings.Contains(n, "wind speed"):
		return QWind, []string{"avg", "last"}
	case strings.Contains(n, "solar radiation"):
		return QSolar, []string{"avg", "last"}
	case strings.Contains(n, "solar panel"):
		return QSolarPanel, []string{"last", "avg"}
	case strings.Contains(n, "battery"):
		return QBattery, []string{"last", "avg"}
	}
	return QOther, nil
}

// HourlySeries returns one Hour per clock hour in [from, to) for a station.
// Missing values are NaN. When a station has several sensors of one kind
// (e.g. two temperature probes), their values are averaged (rain: averaged too).
func (s *Store) HourlySeries(ctx context.Context, station string, from, to time.Time) ([]models.Hour, error) {
	rows, err := s.DB.Query(ctx, `
SELECT se.name, m.agg, date_trunc('hour', m.ts) AS h, sum(m.value), count(*), max(m.value)
FROM measurements m JOIN sensors se ON se.station_id = m.station_id AND se.sensor = m.sensor
WHERE m.station_id = $1 AND m.ts >= $2 AND m.ts < $3
GROUP BY se.name, m.sensor, m.agg, h`, station, from.UTC(), to.UTC())
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	type acc struct{ sum, n float64 }
	type key struct {
		h time.Time
		q Quantity
	}
	// For each quantity keep only the most preferred aggregate seen for that sensor name.
	type cell struct {
		rank         int
		sum, cnt, mx float64
	}
	best := map[key]map[string]*cell{} // per hour+quantity, per sensor name
	for rows.Next() {
		var name, agg string
		var h time.Time
		var sum, mx float64
		var cnt int64
		if err := rows.Scan(&name, &agg, &h, &sum, &cnt, &mx); err != nil {
			return nil, err
		}
		q, prefs := Classify(name)
		if q == QWind && agg == "max" { // the wind sensor also reports the hour's gusts
			q, prefs = QWindMax, []string{"max"}
		}
		if q == QOther {
			continue
		}
		rank := -1
		for i, p := range prefs {
			if p == agg {
				rank = i
				break
			}
		}
		if rank < 0 {
			continue
		}
		k := key{h.UTC(), q}
		if best[k] == nil {
			best[k] = map[string]*cell{}
		}
		c := best[k][name]
		if c == nil || rank < c.rank {
			best[k][name] = &cell{rank: rank, sum: sum, cnt: float64(cnt), mx: mx}
		}
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}

	start := from.UTC().Truncate(time.Hour)
	var out []models.Hour
	for h := start; h.Before(to); h = h.Add(time.Hour) {
		hr := models.NaNHour(h)
		for _, q := range []Quantity{QTemp, QRH, QRain, QLeafWet, QWind, QWindMax, QSolar, QBattery, QSolarPanel} {
			cells := best[key{h, q}]
			if len(cells) == 0 {
				continue
			}
			var a acc
			for _, c := range cells {
				switch q {
				case QRain, QLeafWet: // totals over the hour
					a.sum += c.sum
				case QWindMax: // highest value in the hour
					a.sum += c.mx
				default: // means over the hour
					a.sum += c.sum / c.cnt
				}
				a.n++
			}
			v := a.sum / a.n
			switch q {
			case QTemp:
				hr.TempC = v
			case QRH:
				hr.RH = v
			case QRain:
				hr.RainMM = v
			case QLeafWet:
				hr.LeafWetMin = math.Min(60, v)
			case QWind:
				hr.WindMS = v
			case QWindMax:
				hr.WindMaxMS = v
			case QSolar:
				hr.SolarW = v
			case QBattery:
				hr.BatteryV = v
			case QSolarPanel:
				hr.SolarPanelV = v
			}
		}
		out = append(out, hr)
	}
	return out, nil
}
