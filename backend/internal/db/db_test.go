package db

import (
	"context"
	"os"
	"testing"
)

// Runs only when TEST_DATABASE_URL points at a throwaway Postgres (CI service container,
// or `docker compose up db` locally). It migrates up, down and up again.
func TestMigrationsUpDownUp(t *testing.T) {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	if err := MigrateUp(url); err != nil {
		t.Fatalf("up: %v", err)
	}
	m, err := Migrator(url)
	if err != nil {
		t.Fatal(err)
	}
	if err := m.Down(); err != nil {
		t.Fatalf("down: %v", err)
	}
	m.Close()
	if err := MigrateUp(url); err != nil {
		t.Fatalf("up again: %v", err)
	}

	pool, err := Open(context.Background(), url)
	if err != nil {
		t.Fatal(err)
	}
	defer pool.Close()
	var uuid string
	if err := pool.QueryRow(context.Background(), "SELECT gen_random_uuid()::text").Scan(&uuid); err != nil || len(uuid) != 36 {
		t.Fatalf("pgcrypto not available: %v %q", err, uuid)
	}
}

func TestToPgx5URL(t *testing.T) {
	for in, want := range map[string]string{
		"postgres://u:p@h:5432/d":   "pgx5://u:p@h:5432/d",
		"postgresql://u:p@h:5432/d": "pgx5://u:p@h:5432/d",
		"pgx5://u@h/d":              "pgx5://u@h/d",
	} {
		if got := toPgx5URL(in); got != want {
			t.Errorf("%s: got %s want %s", in, got, want)
		}
	}
}
