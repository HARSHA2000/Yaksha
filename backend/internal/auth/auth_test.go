package auth

import (
	"context"
	"errors"
	"testing"
)

// The real verifier must build without service-account credentials and reject junk tokens.
func TestFirebaseVerifierRejectsJunk(t *testing.T) {
	v, err := NewFirebaseVerifier(context.Background(), "yaksha-dev")
	if err != nil {
		t.Fatalf("NewFirebaseVerifier: %v", err)
	}
	if _, err := v.Verify(context.Background(), "not-a-jwt"); !errors.Is(err, ErrInvalidToken) {
		t.Fatalf("want ErrInvalidToken, got %v", err)
	}
}
