// Command migrate applies database migrations.
//
//	migrate up        apply all pending migrations
//	migrate version   print the current version
//	migrate down 1    roll back N migrations (dev only; refuses when APP_ENV=prod)
package main

import (
	"errors"
	"fmt"
	"os"
	"strconv"

	"github.com/golang-migrate/migrate/v4"

	"github.com/HARSHA2000/Yaksha/backend/internal/db"
)

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "migrate:", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		return errors.New("DATABASE_URL is required")
	}
	if len(args) == 0 {
		args = []string{"up"}
	}
	m, err := db.Migrator(url)
	if err != nil {
		return err
	}
	defer m.Close()

	switch args[0] {
	case "up":
		if err := m.Up(); err != nil && !errors.Is(err, migrate.ErrNoChange) {
			return err
		}
	case "down":
		if os.Getenv("APP_ENV") == "prod" {
			return errors.New("down migrations are disabled in prod")
		}
		n := 1
		if len(args) > 1 {
			if n, err = strconv.Atoi(args[1]); err != nil || n < 1 {
				return fmt.Errorf("down needs a positive number, got %q", args[1])
			}
		}
		if err := m.Steps(-n); err != nil {
			return err
		}
	case "version":
	default:
		return fmt.Errorf("unknown command %q (use up, down N, version)", args[0])
	}

	v, dirty, err := m.Version()
	if errors.Is(err, migrate.ErrNilVersion) {
		fmt.Println("version: none")
		return nil
	} else if err != nil {
		return err
	}
	fmt.Printf("version: %d dirty: %v\n", v, dirty)
	return nil
}
