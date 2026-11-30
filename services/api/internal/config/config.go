package config

import (
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"
)

// Config holds all application configuration loaded from environment variables.
type Config struct {
	Port            string
	DatabaseURL     string
	JWTSecret       string
	JWTAccessTTL    time.Duration
	JWTRefreshTTL   time.Duration
	AIServiceURL    string
	AIAPIKey        string
	AIProvider      string
	AppEnv          string
	AllowedOrigins  []string
}

// Load reads configuration from environment variables and returns a Config.
func Load() (*Config, error) {
	cfg := &Config{}

	cfg.Port = getEnv("PORT", "8080")
	cfg.DatabaseURL = os.Getenv("DATABASE_URL")
	if cfg.DatabaseURL == "" {
		return nil, fmt.Errorf("DATABASE_URL is required")
	}

	cfg.JWTSecret = os.Getenv("JWT_SECRET")
	if cfg.JWTSecret == "" {
		return nil, fmt.Errorf("JWT_SECRET is required")
	}

	accessTTLSecs, err := strconv.Atoi(getEnv("JWT_ACCESS_TTL_SECONDS", "900")) // 15 minutes
	if err != nil {
		return nil, fmt.Errorf("JWT_ACCESS_TTL_SECONDS must be an integer: %w", err)
	}
	cfg.JWTAccessTTL = time.Duration(accessTTLSecs) * time.Second

	refreshTTLSecs, err := strconv.Atoi(getEnv("JWT_REFRESH_TTL_SECONDS", "604800")) // 7 days
	if err != nil {
		return nil, fmt.Errorf("JWT_REFRESH_TTL_SECONDS must be an integer: %w", err)
	}
	cfg.JWTRefreshTTL = time.Duration(refreshTTLSecs) * time.Second

	cfg.AIServiceURL = getEnv("AI_SERVICE_URL", "")
	cfg.AIAPIKey = getEnv("AI_API_KEY", "")
	cfg.AIProvider = getEnv("AI_PROVIDER", "gemini")

	cfg.AppEnv = getEnv("APP_ENV", "development")

	originsStr := getEnv("ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:5173")
	cfg.AllowedOrigins = splitAndTrim(originsStr, ",")

	return cfg, nil
}

func getEnv(key, fallback string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return fallback
}

// ServerAddress returns the address string for the HTTP server.
func (c *Config) ServerAddress() string {
	return ":" + c.Port
}

func splitAndTrim(s, sep string) []string {
	parts := strings.Split(s, sep)
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		if t := strings.TrimSpace(p); t != "" {
			out = append(out, t)
		}
	}
	return out
}
