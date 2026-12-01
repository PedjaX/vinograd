// Package archive keeps every raw FieldClimate response as an independent backup,
// so the data survives even if the Pessl platform or the account goes away.
//
// Layout: {root}/{station}/{yyyy}/{mm}/{yyyy-mm-dd}.ndjson.gz
// Each line is one JSON record: {"fetched_at": ..., "path": ..., "body": <raw response>}.
// Files are only ever appended to; each append is a separate gzip member, which
// standard gzip readers (gunzip, zcat, Go's gzip.Reader) read as one stream.
package archive

import (
	"bufio"
	"compress/gzip"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"sync"
	"time"
)

// Record is one archived API response.
type Record struct {
	FetchedAt time.Time       `json:"fetched_at"`
	Path      string          `json:"path"`
	Body      json.RawMessage `json:"body"`
}

// Store writes records under a root directory.
type Store struct {
	Root string
	mu   sync.Mutex
}

var safeID = regexp.MustCompile(`^[A-Za-z0-9_-]{1,64}$`)

// FileFor returns the archive file for a station and UTC day.
func (s *Store) FileFor(station string, t time.Time) (string, error) {
	if !safeID.MatchString(station) {
		return "", fmt.Errorf("archive: invalid station id %q", station)
	}
	d := t.UTC()
	return filepath.Join(s.Root, station, d.Format("2006"), d.Format("01"), d.Format("2006-01-02")+".ndjson.gz"), nil
}

// Append adds one raw response to the station's file for the day it was fetched.
func (s *Store) Append(station, path string, body []byte, fetchedAt time.Time) error {
	if !json.Valid(body) {
		return fmt.Errorf("archive: body for %s is not valid JSON", path)
	}
	file, err := s.FileFor(station, fetchedAt)
	if err != nil {
		return err
	}
	line, err := json.Marshal(Record{FetchedAt: fetchedAt.UTC(), Path: path, Body: body})
	if err != nil {
		return err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := os.MkdirAll(filepath.Dir(file), 0o750); err != nil {
		return err
	}
	f, err := os.OpenFile(file, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o640)
	if err != nil {
		return err
	}
	zw := gzip.NewWriter(f)
	if _, err := zw.Write(append(line, '\n')); err != nil {
		f.Close()
		return err
	}
	if err := zw.Close(); err != nil {
		f.Close()
		return err
	}
	if err := f.Sync(); err != nil {
		f.Close()
		return err
	}
	return f.Close()
}

// Read returns all records in one archive file, in write order.
func Read(file string) ([]Record, error) {
	f, err := os.Open(file)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	zr, err := gzip.NewReader(f)
	if err != nil {
		return nil, err
	}
	defer zr.Close()
	var out []Record
	sc := bufio.NewScanner(zr)
	sc.Buffer(make([]byte, 0, 1<<20), 64<<20)
	for sc.Scan() {
		var r Record
		if err := json.Unmarshal(sc.Bytes(), &r); err != nil {
			return out, err
		}
		out = append(out, r)
	}
	if err := sc.Err(); err != nil && err != io.EOF {
		return out, err
	}
	return out, nil
}
