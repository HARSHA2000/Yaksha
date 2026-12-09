// Package server wires the HTTP routes.
package server

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/recover"

	"github.com/HARSHA2000/Yaksha/backend/internal/auth"
)

// Pinger is the part of the database pool the server needs for readiness checks.
type Pinger interface {
	Ping(ctx context.Context) error
}

type Deps struct {
	Env      string
	DB       Pinger
	Verifier auth.Verifier
	Log      *slog.Logger
}

func New(d Deps) *fiber.App {
	app := fiber.New(fiber.Config{
		AppName:      "yaksha-api",
		ErrorHandler: errorHandler(d.Log),
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 30 * time.Second,
	})
	app.Use(recover.New())

	// Liveness: the process is up.
	app.Get("/health", func(c fiber.Ctx) error {
		return c.JSON(fiber.Map{"ok": true})
	})

	// Readiness: dependencies reachable.
	app.Get("/ready", func(c fiber.Ctx) error {
		ctx, cancel := context.WithTimeout(c.Context(), 2*time.Second)
		defer cancel()
		if err := d.DB.Ping(ctx); err != nil {
			d.Log.Warn("readiness: db ping failed", "err", err)
			return c.Status(fiber.StatusServiceUnavailable).JSON(fiber.Map{"ok": false, "db": "down"})
		}
		return c.JSON(fiber.Map{"ok": true, "db": "up"})
	})

	v1 := app.Group("/v1", auth.Middleware(d.Verifier))

	// GET /v1/me: who the API thinks you are. Phase 0 proves the app -> token -> API chain;
	// Phase 1 adds the Postgres user record and tenant memberships.
	v1.Get("/me", func(c fiber.Ctx) error {
		id := auth.FromCtx(c)
		return c.JSON(fiber.Map{"uid": id.UID, "phone": id.Phone, "env": d.Env})
	})

	return app
}

func errorHandler(log *slog.Logger) fiber.ErrorHandler {
	return func(c fiber.Ctx, err error) error {
		code := fiber.StatusInternalServerError
		msg := "internal error"
		var fe *fiber.Error
		if errors.As(err, &fe) {
			code, msg = fe.Code, fe.Message
		} else {
			log.Error("request failed", "method", c.Method(), "path", c.Path(), "err", err)
		}
		return c.Status(code).JSON(fiber.Map{"error": msg})
	}
}
