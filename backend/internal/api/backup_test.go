package api

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestCheckBackup(t *testing.T) {
	now := time.Date(2026, 12, 3, 12, 0, 0, 0, time.UTC)
	dir := t.TempDir()
	path := filepath.Join(dir, "stanje.json")
	cases := []struct {
		name, file, want string
	}{
		{"missing", "", "backup.missing"},
		{"garbage", "{", "backup.unreadable"},
		{"fine, drive off", `{"ok":"2026-12-03T02:00:00Z","error":"","drive":"off"}`, ""},
		{"fine, drive ok", `{"ok":"2026-12-03T02:00:00Z","error":"","drive":"ok","drive_ok":"2026-12-03T02:00:00Z"}`, ""},
		{"dump failed", `{"ok":"2026-12-02T02:00:00Z","error":"connection refused","drive":"ok"}`, "backup.failed"},
		{"stopped", `{"ok":"2026-11-29T02:00:00Z","error":"","drive":"ok","drive_ok":"2026-11-29T02:00:00Z"}`, "backup.old"},
		{"drive failed", `{"ok":"2026-12-03T02:00:00Z","error":"","drive":"error","drive_error":"invalid_grant"}`, "backup.drive_failed"},
		{"drive stale", `{"ok":"2026-12-03T02:00:00Z","error":"","drive":"ok","drive_ok":"2026-11-28T02:00:00Z"}`, "backup.drive_old"},
	}
	for _, c := range cases {
		os.Remove(path)
		if c.file != "" {
			if err := os.WriteFile(path, []byte(c.file), 0o644); err != nil {
				t.Fatal(err)
			}
		}
		got := ""
		if m := checkBackup(path, now); m != nil {
			got = m.Key
		}
		if got != c.want {
			t.Errorf("%s: got %q, want %q", c.name, got, c.want)
		}
	}
	if m := checkBackup(path, now); m == nil || m.Params["days"] != 5 {
		t.Errorf("drive stale: days = %v", m)
	}
}
