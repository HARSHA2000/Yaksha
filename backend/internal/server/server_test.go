package server

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http/httptest"
	"testing"

	"github.com/HARSHA2000/Yaksha/backend/internal/auth"
)

type fakeDB struct{ err error }

func (f fakeDB) Ping(context.Context) error { return f.err }

type fakeVerifier struct{}

func (fakeVerifier) Verify(_ context.Context, tok string) (auth.Identity, error) {
	if tok == "good" {
		return auth.Identity{UID: "u1", Phone: "+919999900001"}, nil
	}
	return auth.Identity{}, auth.ErrInvalidToken
}

func newTestServer(dbErr error) func(method, path, authz string) (int, map[string]any) {
	app := New(Deps{Env: "dev", DB: fakeDB{dbErr}, Verifier: fakeVerifier{}, Log: slog.New(slog.NewTextHandler(io.Discard, nil))})
	return func(method, path, authz string) (int, map[string]any) {
		req := httptest.NewRequest(method, path, nil)
		if authz != "" {
			req.Header.Set("Authorization", authz)
		}
		res, err := app.Test(req)
		if err != nil {
			panic(err)
		}
		defer res.Body.Close()
		var body map[string]any
		_ = json.NewDecoder(res.Body).Decode(&body)
		return res.StatusCode, body
	}
}

func TestHealth(t *testing.T) {
	do := newTestServer(nil)
	if code, _ := do("GET", "/health", ""); code != 200 {
		t.Fatalf("health: got %d", code)
	}
}

func TestReady(t *testing.T) {
	if code, _ := newTestServer(nil)("GET", "/ready", ""); code != 200 {
		t.Fatalf("ready with db up: got %d", code)
	}
	if code, _ := newTestServer(errors.New("down"))("GET", "/ready", ""); code != 503 {
		t.Fatalf("ready with db down: got %d", code)
	}
}

func TestMeRequiresValidToken(t *testing.T) {
	do := newTestServer(nil)
	for _, authz := range []string{"", "Bearer ", "Basic abc", "Bearer bad"} {
		if code, body := do("GET", "/v1/me", authz); code != 401 || body["error"] == nil {
			t.Errorf("authz %q: got %d %v, want 401 with error", authz, code, body)
		}
	}
	code, body := do("GET", "/v1/me", "Bearer good")
	if code != 200 || body["uid"] != "u1" || body["phone"] != "+919999900001" || body["env"] != "dev" {
		t.Fatalf("me: got %d %v", code, body)
	}
}
