// Command risk prints today's disease risk and advice for the station, computed
// from the measurements in the database, plus a daily overview of the last 30 days.
//
//	docker compose run --rm --entrypoint /app/risk collector
//	docker compose run --rm --entrypoint /app/risk collector -phase cvetanje -at 2026-11-20
//
// The work log is not in the database yet, so the phenophase and budbreak date
// can be given with flags to see how the advice changes.
package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"math"
	"os"
	"strings"
	"time"

	"vinograd/backend/internal/advice"
	"vinograd/backend/internal/i18n"
	"vinograd/backend/internal/journal"
	"vinograd/backend/internal/models"
	"vinograd/backend/internal/store"
)

func main() {
	phase := flag.String("phase", "", "phenophase: pupanje, cvetanje, zametanje, sarak, berba, mirovanje")
	budbreak := flag.String("budbreak", "", "budbreak date YYYY-MM-DD (for heat sum and shoot length)")
	at := flag.String("at", "", "assess as of this date YYYY-MM-DD (default now)")
	lang := flag.String("lang", i18n.Default, "language: sr-Latn, en")
	station := flag.String("station", "", "station id (default: the first one)")
	flag.Parse()

	ctx := context.Background()
	db, err := store.Open(ctx, os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	loc, err := time.LoadLocation(envOr("VINEYARD_TZ", "Europe/Belgrade"))
	if err != nil {
		log.Fatal(err)
	}
	now := time.Now()
	if *at != "" {
		d, err := time.ParseInLocation(time.DateOnly, *at, loc)
		if err != nil {
			log.Fatalf("-at: %v", err)
		}
		now = d.Add(23*time.Hour + 59*time.Minute)
	}
	st := *station
	if st == "" {
		if err := db.DB.QueryRow(ctx, `SELECT id FROM stations ORDER BY id LIMIT 1`).Scan(&st); err != nil {
			log.Fatal("no station in the database yet: start the collector first")
		}
	}
	hours, err := db.HourlySeries(ctx, st, now.Add(-advice.Lookback), now)
	if err != nil {
		log.Fatal(err)
	}
	var j []journal.Entry
	if *budbreak != "" {
		d, err := time.ParseInLocation(time.DateOnly, *budbreak, loc)
		if err != nil {
			log.Fatalf("-budbreak: %v", err)
		}
		j = append(j, journal.Entry{BlockID: "b", Kind: journal.Observation, Start: d, Phenophase: advice.PhaseBudbreak})
	}
	a := advice.Assess(advice.Input{Now: now, Loc: loc, Hours: hours, Journal: j, BlockID: "b", Phase: *phase})

	c := i18n.MustLoad()
	T := func(m i18n.Message) string { return c.T(*lang, m) }
	fmt.Printf("%s\n\n", T(i18n.M("report.header", "station", st, "time", now.In(loc).Format("2006-01-02 15:04"), "phase", T(i18n.M("phase."+a.Phase)))))
	for _, r := range a.Risks {
		fmt.Printf("%-16s %s\n", T(i18n.M("disease."+r.Disease)), strings.ToUpper(T(i18n.M("level."+r.Level))))
		for _, w := range r.Why {
			fmt.Printf("    - %s\n", T(w))
		}
	}
	fmt.Printf("\n%s: %s\n    %s\n", T(i18n.M("report.action")), T(a.Action.Title), T(a.Action.Reason))
	for _, n := range a.Notes {
		fmt.Printf("%s: %s\n", T(i18n.M("report.note")), T(n))
	}
	fmt.Printf("%s\n\n", T(i18n.M("report.leaf_wet_24h", "hours", a.LeafWetHours24)))

	fmt.Println(T(i18n.M("report.table_header")))
	for _, d := range models.Days(hours, loc) {
		fmt.Printf("%s %5s %5s %6.1f %5dh %5.1f %4d/24\n", d.Date.Format(time.DateOnly), num(d.MinTempC, len(d.HourlyTempC)), num(d.MaxTempC, len(d.HourlyTempC)), d.RainMM, d.WetHours, d.GDD(), len(d.HourlyTempC))
	}
	events := 0
	for _, r := range a.Risks {
		for _, e := range r.Events {
			if events == 0 {
				fmt.Println("\n" + T(i18n.M("report.events")))
			}
			events++
			fmt.Printf("  %-8s %-14s %-17s %s..%s  %s %.2f\n", T(i18n.M("level."+e.Level.String())), T(i18n.M("disease."+r.Disease)), T(i18n.M("event."+e.Kind)), e.Start.In(loc).Format("01-02 15:04"), e.End.In(loc).Format("01-02 15:04"), T(i18n.M("report.severity")), e.Severity)
		}
	}
}

func num(v float64, n int) string {
	if n == 0 || math.IsNaN(v) {
		return "-"
	}
	return fmt.Sprintf("%.1f", v)
}

func envOr(k, d string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return d
}
