package auth

import (
	"testing"
	"time"
)

func TestPasswordHashingAndVerification(t *testing.T) {
	svc := NewJWTService("super-secret-key-that-is-at-least-32-chars-long", 15*time.Minute, 24*time.Hour)

	password := "SecretP@ssw0rd123"
	hash, err := svc.HashPassword(password)
	if err != nil {
		t.Fatalf("failed to hash password: %v", err)
	}

	if hash == password {
		t.Fatal("hash should not match plain password")
	}

	if !svc.CheckPassword(hash, password) {
		t.Fatal("password verification should return true for correct password")
	}

	if svc.CheckPassword(hash, "WrongPassword") {
		t.Fatal("password verification should return false for incorrect password")
	}
}

func TestTokenGenerationAndValidation(t *testing.T) {
	secret := "test-secret-key-must-be-at-least-32-bytes-long!!"
	svc := NewJWTService(secret, 5*time.Minute, 1*time.Hour)

	userID := "user-uuid-12345"
	role := "user"

	access, refresh, err := svc.GenerateTokenPair(userID, role)
	if err != nil {
		t.Fatalf("failed to generate token pair: %v", err)
	}

	if access == "" || refresh == "" {
		t.Fatal("access and refresh tokens must not be empty")
	}

	// Validate Access Token
	accessClaims, err := svc.ValidateAccessToken(access)
	if err != nil {
		t.Fatalf("failed to validate access token: %v", err)
	}
	if accessClaims.UserID != userID {
		t.Errorf("expected user ID %s, got %s", userID, accessClaims.UserID)
	}
	if accessClaims.Role != role {
		t.Errorf("expected role %s, got %s", role, accessClaims.Role)
	}

	// Validate Refresh Token
	refreshClaims, err := svc.ValidateRefreshToken(refresh)
	if err != nil {
		t.Fatalf("failed to validate refresh token: %v", err)
	}
	if refreshClaims.UserID != userID {
		t.Errorf("expected user ID %s, got %s", userID, refreshClaims.UserID)
	}

	// Attempting to validate refresh token as access token must fail
	_, err = svc.ValidateAccessToken(refresh)
	if err == nil {
		t.Fatal("expected error when validating refresh token as access token, got nil")
	}
}
