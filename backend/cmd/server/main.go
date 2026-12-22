// Command server serves the app's HTTP API and the web app.
//
// Configuration (environment variables):
//
//	DATABASE_URL   same database as the collector
//	LISTEN         address to listen on (default :8080)
//	WEB_DIR        built Flutter web app (default /app/web; empty = API only)
//	VINEYARD_TZ    time zone of the vineyard (default Europe/Belgrade)
//	STATION        station id (default: the first station in the database)
//	FORECAST       "off" disables the Open-Meteo forecast
//	FORECAST_POINT      "latitude,longitude" to ask the forecast for (default: the station's position)
//	FORECAST_ELEVATION  height of the station in metres (default: Open-Meteo's terrain model)
//	PUSH_CONTACT   https address the push services see as the sender (default https://app.vinovojo.com)
//	APP_USER       login name (default "vinograd")
//	APP_PASSWORD   login password; empty = no login (only for use on one computer)
package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"syscall"
	"time"

	"vinograd/backend/internal/api"
	"vinograd/backend/internal/auth"
	"vinograd/backend/internal/forecast"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/push"
	"vinograd/backend/internal/store"
	"vinograd/backend/internal/version"
)

func env(k, def string) string {
	if v, ok := os.LookupEnv(k); ok {
		return v
	}
	return def
}

// forecastClient reads FORECAST_POINT and FORECAST_ELEVATION. A mistake in them
// is logged and ignored, so that the app still starts.
func forecastClient(logger *log.Logger) *forecast.Client {
	c := &forecast.Client{}
	if v := os.Getenv("FORECAST_POINT"); v != "" {
		if p, err := forecast.ParsePoint(v); err != nil {
			logger.Printf("FORECAST_POINT ignored: %v", err)
		} else {
			c.Point = &p
		}
	}
	if v := os.Getenv("FORECAST_ELEVATION"); v != "" {
		if m, err := strconv.ParseFloat(v, 64); err != nil || !(m >= -500 && m <= 9000) {
			logger.Printf("FORECAST_ELEVATION ignored: %q is not a height in metres", v)
		} else {
			c.ElevationM = &m
		}
	}
	return c
}

func main() {
	logger := log.New(os.Stdout, "", log.LstdFlags)
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		logger.Fatal("set DATABASE_URL")
	}
	db, err := store.Open(ctx, dbURL)
	if err != nil {
		logger.Fatal(err)
	}
	defer db.Close()
	// The collector migrates too; if both start at once, one may lose the race.
	for i := 0; ; i++ {
		if err = db.Migrate(ctx); err == nil || i == 5 {
			break
		}
		time.Sleep(2 * time.Second)
	}
	if err != nil {
		logger.Fatal(err)
	}
	loc, err := time.LoadLocation(env("VINEYARD_TZ", "Europe/Belgrade"))
	if err != nil {
		logger.Fatalf("VINEYARD_TZ: %v", err)
	}

	s := &api.Server{DB: db, Loc: loc, Station: os.Getenv("STATION"), Catalog: i18n.MustLoad(), WebDir: env("WEB_DIR", "/app/web"), Log: logger,
		BackupStatus: os.Getenv("BACKUP_STATUS")}
	if env("FORECAST", "on") != "off" {
		s.Forecast = forecastClient(logger)
		s.Elevation = &forecast.Elevation{}
		go s.KeepForecasts(ctx)
	}
	go s.KeepRisks(ctx)
	if s.WebDir != "" {
		if _, err := os.Stat(s.WebDir); err != nil {
			logger.Printf("web app not found in %s, serving the API only", s.WebDir)
			s.WebDir = ""
		}
	}
	if private, public, err := db.PushKeys(ctx, push.GenerateKeys); err != nil {
		logger.Printf("notifications are off: %v", err)
	} else {
		s.Push = &push.Sender{Private: private, Public: public, Contact: env("PUSH_CONTACT", "https://app.vinovojo.com")}
		go s.RunAlerts(ctx)
	}
	guard := &auth.Guard{User: env("APP_USER", "vinograd"), Password: os.Getenv("APP_PASSWORD")}
	if guard.Password == "" {
		logger.Print("APP_PASSWORD is empty: no login, do not expose this server to the internet")
	}
	srv := &http.Server{Addr: env("LISTEN", ":8080"), Handler: guard.Wrap(s.Handler()), ReadHeaderTimeout: 10 * time.Second}
	go func() {
		<-ctx.Done()
		sctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		srv.Shutdown(sctx)
	}()
	logger.Printf("vinograd %s: server listening on %s", version.Version, srv.Addr)
	if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		logger.Fatal(err)
	}
}
