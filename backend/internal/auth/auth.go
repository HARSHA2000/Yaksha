// Package auth verifies Firebase ID tokens (phone OTP sign-in) on every API request.
// Firebase is used for sign-in only; users, tenants and access live in Postgres.
package auth

import (
	"context"
	"errors"
	"fmt"
	"strings"

	firebase "firebase.google.com/go/v4"
	fbauth "firebase.google.com/go/v4/auth"
	"github.com/gofiber/fiber/v3"
	"google.golang.org/api/option"
)

// Identity is who the verified token belongs to.
type Identity struct {
	UID   string
	Phone string
}

// Verifier checks an ID token and returns the identity in it.
type Verifier interface {
	Verify(ctx context.Context, idToken string) (Identity, error)
}

var ErrInvalidToken = errors.New("invalid token")

type firebaseVerifier struct{ client *fbauth.Client }

// NewFirebaseVerifier verifies tokens for the given Firebase project. Verification
// only needs Google's public keys, so no service-account credentials are required.
// Set FIREBASE_AUTH_EMULATOR_HOST to verify tokens from the Auth emulator instead.
func NewFirebaseVerifier(ctx context.Context, projectID string) (Verifier, error) {
	app, err := firebase.NewApp(ctx, &firebase.Config{ProjectID: projectID}, option.WithoutAuthentication())
	if err != nil {
		return nil, fmt.Errorf("firebase app: %w", err)
	}
	client, err := app.Auth(ctx)
	if err != nil {
		return nil, fmt.Errorf("firebase auth: %w", err)
	}
	return &firebaseVerifier{client: client}, nil
}

func (v *firebaseVerifier) Verify(ctx context.Context, idToken string) (Identity, error) {
	tok, err := v.client.VerifyIDToken(ctx, idToken)
	if err != nil {
		return Identity{}, fmt.Errorf("%w: %v", ErrInvalidToken, err)
	}
	phone, _ := tok.Claims["phone_number"].(string)
	return Identity{UID: tok.UID, Phone: phone}, nil
}

const identityKey = "identity"

// Middleware rejects requests without a valid "Authorization: Bearer <Firebase ID token>".
func Middleware(v Verifier) fiber.Handler {
	return func(c fiber.Ctx) error {
		h := c.Get(fiber.HeaderAuthorization)
		token, ok := strings.CutPrefix(h, "Bearer ")
		if !ok || strings.TrimSpace(token) == "" {
			return fiber.NewError(fiber.StatusUnauthorized, "missing bearer token")
		}
		id, err := v.Verify(c.Context(), strings.TrimSpace(token))
		if err != nil {
			return fiber.NewError(fiber.StatusUnauthorized, "invalid or expired token")
		}
		c.Locals(identityKey, id)
		return c.Next()
	}
}

// FromCtx returns the identity set by Middleware.
func FromCtx(c fiber.Ctx) Identity {
	id, _ := c.Locals(identityKey).(Identity)
	return id
}
