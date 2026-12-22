package api

import (
	"context"
	"errors"
	"sync"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/store"
)

const (
	// KeepEvery: the weather models behind Open-Meteo are renewed every 3 to 6 h.
	KeepEvery = 3 * time.Hour
	keepCheck = 15 * time.Minute // how often it is checked whether one is due
	fitTTL    = time.Hour        // how long a learned correction is reused
)

// fitCache keeps the last comparison of forecasts with the station.
type fitCache struct {
	mu  sync.Mutex
	key string
	at  time.Time
	fit forecast.Fit
}

// FitJSON tells the app how far the comparison with the station has come.
type FitJSON struct {
	Days     int  `json:"days"` // days compared, of the last forecast.LearnDays
	MinDays  int  `json:"min_days"`
	Temp     bool `json:"temp"`     // the temperature is corrected
	Humidity bool `json:"humidity"` // the humidity is corrected
	// Mean temperature error, °C; null while there are too few days.
	TempErr          *float64 `json:"temp_err"`
	TempErrCorrected *float64 `json:"temp_err_corrected"`
}

func fitJSON(f *forecast.Fit) *FitJSON {
	if f == nil {
		return nil
	}
	j := &FitJSON{Days: f.Days, MinDays: forecast.MinDays, Temp: f.Temp, Humidity: f.RH}
	if f.Days >= forecast.MinDays {
		j.TempErr, j.TempErrCorrected = ptr(f.TempErr), ptr(f.TempErrCorrected)
	}
	return j
}

// rawForecast is the forecast as it arrived.
func (s *Server) rawForecast(ctx context.Context, p store.Parcel) (forecast.Forecast, error) {
	lat, lon := p.Position()
	if s.Forecast == nil || lat == nil || lon == nil {
		return forecast.Forecast{}, nil
	}
	return s.Forecast.Get(ctx, *lat, *lon, s.Loc)
}

// forecast is the forecast corrected by the station once enough days are
// compared. The fit is nil when there is no forecast or it can't be compared.
func (s *Server) forecast(ctx context.Context, p store.Parcel) (forecast.Forecast, *forecast.Fit) {
	fc, err := s.rawForecast(ctx, p)
	if err != nil {
		s.logf("forecast: %v", err)
		return forecast.Forecast{}, nil
	}
	if fc.Source == "" {
		return fc, nil
	}
	fit, err := s.forecastFit(ctx, p.StationID, fc.Source)
	if err != nil { // the uncorrected forecast is still useful
		s.logf("forecast: compare with the station: %v", err)
		return fc, nil
	}
	return fit.Apply(fc), &fit
}

func (s *Server) forecastFit(ctx context.Context, station, source string) (forecast.Fit, error) {
	now, key := s.now(), station+" "+source
	c := &s.fit
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.key == key && now.Sub(c.at) < fitTTL {
		return c.fit, nil
	}
	since := now.AddDate(0, 0, -forecast.LearnDays)
	runs, err := s.DB.Forecasts(ctx, station, source, since.Add(-forecast.MaxLead))
	if err != nil {
		return forecast.Fit{}, err
	}
	hours, err := s.DB.HourlySeries(ctx, station, since, now)
	if err != nil {
		return forecast.Fit{}, err
	}
	c.key, c.at, c.fit = key, now, forecast.Compare(runs, hours, now, s.Loc)
	return c.fit, nil
}

// KeepForecasts stores a forecast every KeepEvery until ctx ends, whether or
// not anybody opens the app. It asks Open-Meteo only, never FieldClimate.
func (s *Server) KeepForecasts(ctx context.Context) {
	t := time.NewTicker(keepCheck)
	defer t.Stop()
	for {
		if err := s.keepForecast(ctx); err != nil && ctx.Err() == nil && !errors.Is(err, errNoStation) {
			s.logf("forecast: not stored: %v", err)
		}
		select {
		case <-ctx.Done():
			return
		case <-t.C:
		}
	}
}

// keepForecast stores the current forecast if one is due.
func (s *Server) keepForecast(ctx context.Context) error {
	p, err := s.parcel(ctx)
	if err != nil {
		return err
	}
	last, err := s.DB.LastForecast(ctx, p.StationID)
	if err != nil || s.now().Sub(last) < KeepEvery {
		return err
	}
	fc, err := s.rawForecast(ctx, p)
	if err != nil || len(fc.Hours) == 0 {
		return err
	}
	return s.DB.SaveForecast(ctx, p.StationID, forecast.Run{IssuedAt: fc.At, Source: fc.Source, Hours: fc.Hours})
}
