package archive

import (
	"testing"
	"time"
)

func TestAppendAndRead(t *testing.T) {
	s := &Store{Root: t.TempDir()}
	day := time.Date(2026, 5, 10, 8, 0, 0, 0, time.UTC)
	if err := s.Append("00208E6F", "/data/00208E6F/raw/last/5", []byte(`{"a":1}`), day); err != nil {
		t.Fatal(err)
	}
	if err := s.Append("00208E6F", "/data/00208E6F/raw/last/5", []byte(`{"a":2}`), day.Add(15*time.Minute)); err != nil {
		t.Fatal(err)
	}
	file, _ := s.FileFor("00208E6F", day)
	recs, err := Read(file)
	if err != nil {
		t.Fatal(err)
	}
	if len(recs) != 2 || string(recs[1].Body) != `{"a":2}` {
		t.Fatalf("records = %+v", recs)
	}
}

func TestRejectsBadInput(t *testing.T) {
	s := &Store{Root: t.TempDir()}
	if err := s.Append("../etc", "/x", []byte(`{}`), time.Now()); err == nil {
		t.Fatal("expected error for unsafe station id")
	}
	if err := s.Append("ST1", "/x", []byte(`not json`), time.Now()); err == nil {
		t.Fatal("expected error for invalid JSON")
	}
}
