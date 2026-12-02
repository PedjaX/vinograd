package forecast

import (
	"context"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestElevationBatches(t *testing.T) {
	calls := 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls++
		n := len(strings.Split(r.URL.Query().Get("latitude"), ","))
		vals := make([]string, n)
		for i := range vals {
			vals[i] = fmt.Sprint(100 + i)
		}
		fmt.Fprintf(w, `{"elevation":[%s]}`, strings.Join(vals, ","))
	}))
	defer srv.Close()
	pts := make([][2]float64, 150)
	got, err := (&Elevation{BaseURL: srv.URL}).Lookup(context.Background(), pts)
	if err != nil || len(got) != 150 || calls != 2 || got[0] != 100 || got[100] != 100 || got[149] != 149 {
		t.Fatalf("got %d values, %d calls, err %v", len(got), calls, err)
	}
}
