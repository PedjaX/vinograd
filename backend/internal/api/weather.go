package api

import (
	"math"
	"time"

	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/models"
)

// SunnyHourW: an hour counts as sunny above this mean radiation (WMO definition).
const SunnyHourW = 120.0

// DayJSON is one measured day for the weather screen.
type DayJSON struct {
	Date         string   `json:"date"`
	TMin         float64  `json:"t_min"`
	TMax         float64  `json:"t_max"`
	TMean        float64  `json:"t_mean"`
	RainMM       float64  `json:"rain_mm"`
	LeafWetHours float64  `json:"leaf_wet_hours"`
	SunHours     *float64 `json:"sun_hours"`
	RadiationKWh *float64 `json:"radiation_kwh"`
	WindMaxMS    *float64 `json:"wind_max_ms"`
	HumidityMean *float64 `json:"humidity_mean"`
	ET0MM        *float64 `json:"et0_mm"`
	Hours        int      `json:"hours_measured"`
}

// HourJSON is one measured hour.
type HourJSON struct {
	Time       time.Time `json:"time"`
	TempC      *float64  `json:"temp_c"`
	Humidity   *float64  `json:"humidity"`
	DewPointC  *float64  `json:"dew_point_c"`
	RainMM     *float64  `json:"rain_mm"`
	LeafWetMin *float64  `json:"leaf_wet_min"`
	WindMS     *float64  `json:"wind_ms"`
	RadiationW *float64  `json:"radiation_w"`
}

// ForecastJSON is one forecast day.
type ForecastJSON struct {
	Date   string  `json:"date"`
	TMin   float64 `json:"t_min"`
	TMax   float64 `json:"t_max"`
	RainMM float64 `json:"rain_mm"`
	WindMS float64 `json:"wind_ms"`
	Sky    string  `json:"sky"` // clear, partly, cloudy, fog, rain, snow, storm; "" unknown
}

// StationJSON is the health of the station.
type StationJSON struct {
	ID              string   `json:"id"`
	BatteryV        *float64 `json:"battery_v"`
	SolarV          *float64 `json:"solar_v"`
	LastDataMinutes int      `json:"last_data_minutes"`
	Gaps30d         int      `json:"gaps_30d"`
	LongestGapHours float64  `json:"longest_gap_hours"`
}

// WeatherJSON is everything the weather screen needs.
type WeatherJSON struct {
	Now         time.Time      `json:"now"`
	SeasonStart string         `json:"season_start"`
	Days        []DayJSON      `json:"days"`
	Hours       []HourJSON     `json:"hours"`
	Forecast    []ForecastJSON `json:"forecast"`
	Station     StationJSON    `json:"station"`
	// ForecastFit tells how the forecast is compared with the station; null: no forecast.
	ForecastFit *FitJSON `json:"forecast_fit"`
}

func ptr(v float64) *float64 {
	if math.IsNaN(v) || math.IsInf(v, 0) {
		return nil
	}
	v = math.Round(v*100) / 100
	return &v
}

func r2(v float64) float64 { return math.Round(v*100) / 100 }

// SeasonStart is 1 April of the current season (before April: of the previous year).
func SeasonStart(now time.Time, loc *time.Location) time.Time {
	l := now.In(loc)
	y := l.Year()
	if l.Month() < time.April {
		y--
	}
	return time.Date(y, time.April, 1, 0, 0, 0, 0, loc)
}

// volts accepts either volts or millivolts (FieldClimate reports the battery in mV).
func volts(v float64) float64 {
	if v > 100 {
		return v / 1000
	}
	return v
}

// buildWeather turns hourly station data into the weather screen payload.
// lat is used for the ET0 estimate (nil: no ET0).
func buildWeather(now time.Time, loc *time.Location, station string, hours []models.Hour, lastData time.Time, lat *float64, fc []forecast.Day) WeatherJSON {
	w := WeatherJSON{Now: now, SeasonStart: SeasonStart(now, loc).Format(time.DateOnly), Days: []DayJSON{}, Hours: []HourJSON{}, Forecast: []ForecastJSON{}}

	// Days with at least one measured hour.
	type extra struct {
		sun, rad, windMax float64
		hasRad, hasWind   bool
	}
	ex := map[string]*extra{}
	for _, h := range hours {
		if !h.Measured() {
			continue
		}
		k := h.TS.In(loc).Format(time.DateOnly)
		e := ex[k]
		if e == nil {
			e = &extra{windMax: math.NaN()}
			ex[k] = e
		}
		if !math.IsNaN(h.SolarW) {
			e.hasRad = true
			e.rad += h.SolarW
			if h.SolarW > SunnyHourW {
				e.sun++
			}
		}
		g := h.WindMaxMS
		if math.IsNaN(g) {
			g = h.WindMS
		}
		if !math.IsNaN(g) {
			e.hasWind = true
			if math.IsNaN(e.windMax) || g > e.windMax {
				e.windMax = g
			}
		}
	}
	var measured []models.Hour
	for _, h := range hours {
		if h.Measured() {
			measured = append(measured, h)
		}
	}
	for _, d := range models.Days(measured, loc) {
		if len(d.HourlyTempC) == 0 {
			continue
		}
		k := d.Date.Format(time.DateOnly)
		e := ex[k]
		dj := DayJSON{
			Date: k, TMin: r2(d.MinTempC), TMax: r2(d.MaxTempC), TMean: r2(d.MeanTempC),
			RainMM: r2(d.RainMM), LeafWetHours: float64(d.WetHours), HumidityMean: ptr(d.MeanRH),
			Hours: len(d.HourlyTempC),
		}
		if e != nil && e.hasRad {
			dj.SunHours = ptr(e.sun)
			dj.RadiationKWh = ptr(e.rad / 1000) // hourly mean W/m² × 1 h = Wh/m²
		}
		if e != nil && e.hasWind {
			dj.WindMaxMS = ptr(e.windMax)
		}
		if lat != nil {
			dj.ET0MM = ptr(Hargreaves(d.MinTempC, d.MaxTempC, d.MeanTempC, *lat, d.Date.YearDay()))
		}
		w.Days = append(w.Days, dj)
	}

	// The last 24 measured hours.
	from := 0
	if len(measured) > 24 {
		from = len(measured) - 24
	}
	for _, h := range measured[from:] {
		w.Hours = append(w.Hours, HourJSON{
			Time: h.TS, TempC: ptr(h.TempC), Humidity: ptr(h.RH), DewPointC: ptr(DewPoint(h.TempC, h.RH)),
			RainMM: ptr(h.RainMM), LeafWetMin: ptr(h.LeafWetMin), WindMS: ptr(h.WindMS), RadiationW: ptr(h.SolarW),
		})
	}

	for _, f := range fc {
		w.Forecast = append(w.Forecast, ForecastJSON{Date: f.Date.Format(time.DateOnly), TMin: f.TMinC, TMax: f.TMaxC, RainMM: f.RainMM, WindMS: f.WindMaxMS, Sky: string(f.Sky)})
	}

	w.Station = stationHealth(now, station, hours, lastData)
	return w
}

// stationHealth reports power and transmission gaps over the last 30 days.
func stationHealth(now time.Time, station string, hours []models.Hour, lastData time.Time) StationJSON {
	st := StationJSON{ID: station, LastDataMinutes: -1}
	if !lastData.IsZero() {
		st.LastDataMinutes = max(0, int(now.Sub(lastData).Minutes())) // never negative
	}
	for i := len(hours) - 1; i >= 0; i-- {
		if st.BatteryV == nil && !math.IsNaN(hours[i].BatteryV) {
			st.BatteryV = ptr(volts(hours[i].BatteryV))
		}
		if st.SolarV == nil && !math.IsNaN(hours[i].SolarPanelV) {
			st.SolarV = ptr(volts(hours[i].SolarPanelV))
		}
	}
	since := now.Add(-30 * 24 * time.Hour)
	seen, run := false, 0
	flush := func() {
		if run > 0 && seen {
			st.Gaps30d++
			st.LongestGapHours = math.Max(st.LongestGapHours, float64(run))
		}
		run = 0
	}
	for _, h := range hours {
		if h.TS.Before(since) || !h.TS.Add(time.Hour).Before(now) { // skip the running hour
			continue
		}
		if h.Measured() {
			flush()
			seen = true
		} else {
			run++
		}
	}
	flush()
	return st
}

// DewPoint uses the Magnus formula (same as the app).
func DewPoint(t, rh float64) float64 {
	if math.IsNaN(t) || math.IsNaN(rh) || rh <= 0 {
		return math.NaN()
	}
	const a, b = 17.62, 243.12
	g := math.Log(rh/100) + a*t/(b+t)
	return b * g / (a - g)
}

// Hargreaves estimates reference evapotranspiration (mm/day) from temperature
// and extraterrestrial radiation (FAO-56, eq. 52). Used until the station's own
// ET0 is wired in.
func Hargreaves(tMin, tMax, tMean, latDeg float64, doy int) float64 {
	if tMax < tMin {
		return 0
	}
	phi := latDeg * math.Pi / 180
	dr := 1 + 0.033*math.Cos(2*math.Pi*float64(doy)/365)
	delta := 0.409 * math.Sin(2*math.Pi*float64(doy)/365-1.39)
	ws := math.Acos(math.Max(-1, math.Min(1, -math.Tan(phi)*math.Tan(delta))))
	ra := 24 * 60 / math.Pi * 0.0820 * dr * (ws*math.Sin(phi)*math.Sin(delta) + math.Cos(phi)*math.Cos(delta)*math.Sin(ws)) // MJ/m²/day
	et := 0.0023 * (tMean + 17.8) * math.Sqrt(tMax-tMin) * ra * 0.408
	return math.Max(0, et)
}
