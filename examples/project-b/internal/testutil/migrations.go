package testutil

import (
	"path/filepath"
	"runtime"
	"sort"
	"testing"
)

// migrationFiles returns the *.up.sql files in the repo's migrations/ folder,
// in order, so the test database has the same schema as production.
func migrationFiles(t *testing.T) []string {
	t.Helper()
	_, here, _, _ := runtime.Caller(0)
	dir := filepath.Join(filepath.Dir(here), "..", "..", "migrations")
	files, err := filepath.Glob(filepath.Join(dir, "*.up.sql"))
	if err != nil {
		t.Fatalf("find migrations: %v", err)
	}
	sort.Strings(files)
	return files
}
