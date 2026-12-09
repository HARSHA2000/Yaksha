// Package config reads runtime configuration from environment variables.
// No secrets live in the repo: locally they come from backend/.env (git-ignored),
// on Cloud Run from Secret Manager.
package config

import (
	"fmt"
	"os"
)

type Config struct {
	Env               string // dev | prod
	Port              string
	DatabaseURL       string
	FirebaseProjectID string
}

func Load() (Config, error) {
	c := Config{
		Env:               getenv("APP_ENV", "dev"),
		Port:              getenv("PORT", "8080"),
		DatabaseURL:       os.Getenv("DATABASE_URL"),
		FirebaseProjectID: os.Getenv("FIREBASE_PROJECT_ID"),
	}
	if c.DatabaseURL == "" {
		return c, fmt.Errorf("DATABASE_URL is required")
	}
	if c.FirebaseProjectID == "" {
		return c, fmt.Errorf("FIREBASE_PROJECT_ID is required")
	}
	if c.Env != "dev" && c.Env != "prod" {
		return c, fmt.Errorf("APP_ENV must be dev or prod, got %q", c.Env)
	}
	return c, nil
}

func getenv(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}
