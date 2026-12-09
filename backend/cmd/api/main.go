// Command api runs the Yaksha HTTP API.
package main

import (
	"context"
	"log/slog"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/HARSHA2000/Yaksha/backend/internal/auth"
	"github.com/HARSHA2000/Yaksha/backend/internal/config"
	"github.com/HARSHA2000/Yaksha/backend/internal/db"
	"github.com/HARSHA2000/Yaksha/backend/internal/server"
)

func main() {
	log := slog.New(slog.NewJSONHandler(os.Stdout, nil)) // JSON logs: Cloud Logging parses them
	if err := run(log); err != nil {
		log.Error("api stopped", "err", err)
		os.Exit(1)
	}
}

func run(log *slog.Logger) error {
	cfg, err := config.Load()
	if err != nil {
		return err
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	pool, err := db.Open(ctx, cfg.DatabaseURL)
	if err != nil {
		return err
	}
	defer pool.Close()

	verifier, err := auth.NewFirebaseVerifier(ctx, cfg.FirebaseProjectID)
	if err != nil {
		return err
	}

	app := server.New(server.Deps{Env: cfg.Env, DB: pool, Verifier: verifier, Log: log})

	errCh := make(chan error, 1)
	go func() { errCh <- app.Listen(":" + cfg.Port) }()
	log.Info("api listening", "port", cfg.Port, "env", cfg.Env, "firebase_project", cfg.FirebaseProjectID)

	select {
	case err := <-errCh:
		return err
	case <-ctx.Done():
		log.Info("shutting down")
		return app.ShutdownWithTimeout(10 * time.Second)
	}
}
