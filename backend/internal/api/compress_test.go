package api

import (
	"bytes"
	"compress/gzip"
	"encoding/json"
	"io"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func gz(t *testing.T, s string) []byte {
	t.Helper()
	var b bytes.Buffer
	w := gzip.NewWriter(&b)
	w.Write([]byte(s))
	w.Close()
	return b.Bytes()
}

func gunzip(t *testing.T, b []byte) string {
	t.Helper()
	r, err := gzip.NewReader(bytes.NewReader(b))
	if err != nil {
		t.Fatal(err)
	}
	out, err := io.ReadAll(r)
	if err != nil {
		t.Fatal(err)
	}
	return string(out)
}

func get(t *testing.T, s *Server, path, encoding string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest("GET", path, nil)
	if encoding != "" {
		req.Header.Set("Accept-Encoding", encoding)
	}
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	return rec
}

func TestWebAppCompressed(t *testing.T) {
	dir := t.TempDir()
	os.WriteFile(filepath.Join(dir, "index.html"), []byte("<html>app</html>"), 0o644)
	os.WriteFile(filepath.Join(dir, "main.dart.js"), []byte("js"), 0o644)
	os.WriteFile(filepath.Join(dir, "main.dart.js.gz"), gz(t, "js"), 0o644)
	s, _ := setup(t)
	s.WebDir = dir

	rec := get(t, s, "/main.dart.js", "gzip, deflate, br")
	if rec.Header().Get("Content-Encoding") != "gzip" || gunzip(t, rec.Body.Bytes()) != "js" {
		t.Fatalf("compressed file: %v %q", rec.Header(), rec.Body)
	}
	if ct := rec.Header().Get("Content-Type"); !strings.Contains(ct, "javascript") {
		t.Fatalf("content type of the compressed file: %q", ct)
	}
	if rec.Header().Get("Cache-Control") != "no-cache" || rec.Header().Get("Vary") != "Accept-Encoding" {
		t.Fatalf("cache headers: %v", rec.Header())
	}
	// A browser without gzip, or a file without a .gz copy, gets the plain file.
	if rec := get(t, s, "/main.dart.js", ""); rec.Header().Get("Content-Encoding") != "" || rec.Body.String() != "js" {
		t.Fatalf("plain file: %v %q", rec.Header(), rec.Body)
	}
	if rec := get(t, s, "/main.dart.js", "gzip;q=0"); rec.Header().Get("Content-Encoding") != "" {
		t.Fatalf("gzip;q=0 must not be compressed: %v", rec.Header())
	}
	if rec := get(t, s, "/vinograd", "gzip"); rec.Body.String() != "<html>app</html>" || rec.Header().Get("Cache-Control") != "no-cache" {
		t.Fatalf("index: %v %q", rec.Header(), rec.Body)
	}
	if rec := get(t, s, "/../../etc/passwd", ""); strings.Contains(rec.Body.String(), "root:") {
		t.Fatalf("path outside the web app: %q", rec.Body)
	}
}

func TestAPICompressed(t *testing.T) {
	s, _ := setup(t)
	plain := get(t, s, "/api/weather", "")
	rec := get(t, s, "/api/weather", "gzip")
	if rec.Code != 200 || rec.Header().Get("Content-Encoding") != "gzip" {
		t.Fatalf("weather: %d %v", rec.Code, rec.Header())
	}
	body := gunzip(t, rec.Body.Bytes())
	var v map[string]any
	if err := json.Unmarshal([]byte(body), &v); err != nil || v["station"] == nil {
		t.Fatalf("decompressed weather is not the JSON: %v", err)
	}
	if body != plain.Body.String() {
		t.Fatal("compressed and plain answers differ")
	}
	if rec.Body.Len()*3 > plain.Body.Len() {
		t.Fatalf("weather compressed only from %d to %d bytes", plain.Body.Len(), rec.Body.Len())
	}

	// No body: nothing to compress.
	req := httptest.NewRequest("DELETE", "/api/journal/1", nil)
	req.Header.Set("Accept-Encoding", "gzip")
	del := httptest.NewRecorder()
	s.Handler().ServeHTTP(del, req)
	if del.Code != 204 || del.Header().Get("Content-Encoding") != "" || del.Body.Len() != 0 {
		t.Fatalf("delete: %d %v %q", del.Code, del.Header(), del.Body)
	}
}
