package api

import (
	"encoding/json"
	"errors"
	"io/fs"
	"os"
	"time"

	"vinograd/backend/internal/i18n"
)

// BackupJSON is a problem with the nightly database backup, shown on the Today screen.
type BackupJSON struct {
	Title MessageJSON `json:"title"`
	Text  MessageJSON `json:"text"`
}

// backupState is the file the backup service writes after each run (backup/kopija).
type backupState struct {
	Attempt    *time.Time `json:"attempt"`
	OK         *time.Time `json:"ok"`    // last database dump that worked
	Error      string     `json:"error"` // why the last dump failed, "" if it worked
	Drive      string     `json:"drive"` // off, ok, error
	DriveOK    *time.Time `json:"drive_ok"`
	DriveError string     `json:"drive_error"`
}

// backupMaxAge: a nightly backup older than this means the backups stopped.
const backupMaxAge = 48 * time.Hour

// backupProblem reads the backup state; nil when the backup is fine or not set up.
func (s *Server) backupProblem(lang string) *BackupJSON {
	if s.BackupStatus == "" {
		return nil
	}
	m := checkBackup(s.BackupStatus, s.now())
	if m == nil {
		return nil
	}
	T := func(m i18n.Message) MessageJSON { return MessageJSON{Key: m.Key, Text: s.Catalog.T(lang, m)} }
	return &BackupJSON{Title: T(i18n.M("backup.title")), Text: T(*m)}
}

func checkBackup(path string, now time.Time) *i18n.Message {
	msg := func(key string, kv ...any) *i18n.Message { m := i18n.M(key, kv...); return &m }
	b, err := os.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		return msg("backup.missing")
	}
	var st backupState
	if err != nil || json.Unmarshal(b, &st) != nil {
		return msg("backup.unreadable")
	}
	days := func(t *time.Time) int { return int(now.Sub(*t).Hours() / 24) }
	switch {
	case st.Error != "":
		return msg("backup.failed", "error", st.Error)
	case st.OK == nil:
		return msg("backup.missing")
	case now.Sub(*st.OK) > backupMaxAge:
		return msg("backup.old", "days", days(st.OK))
	case st.Drive == "error":
		return msg("backup.drive_failed", "error", st.DriveError)
	case st.Drive == "ok" && st.DriveOK != nil && now.Sub(*st.DriveOK) > backupMaxAge:
		return msg("backup.drive_old", "days", days(st.DriveOK))
	}
	return nil
}
