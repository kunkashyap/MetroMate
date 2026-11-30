package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"
	chimiddleware "github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/joho/godotenv"

	"github.com/metromate/api/internal/admin"
	"github.com/metromate/api/internal/assistant"
	"github.com/metromate/api/internal/auth"
	"github.com/metromate/api/internal/config"
	"github.com/metromate/api/internal/crowdsense"
	"github.com/metromate/api/internal/database"
	"github.com/metromate/api/internal/journey"
	"github.com/metromate/api/internal/middleware"
	"github.com/metromate/api/internal/realtime"
	"github.com/metromate/api/internal/reports"
	"github.com/metromate/api/internal/stations"
)

func main() {
	// Initialize structured logger
	logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: slog.LevelInfo}))
	slog.SetDefault(logger)

	// Load .env file if present
	if err := godotenv.Load(); err != nil {
		slog.Info("No .env file found; reading from environment")
	}

	// Load configuration
	cfg, err := config.Load()
	if err != nil {
		slog.Error("Failed to load configuration", "error", err)
		os.Exit(1)
	}

	slog.Info("Starting MetroMate API", "env", cfg.AppEnv, "port", cfg.Port)

	// Connect to PostgreSQL
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	pool, err := database.NewPool(ctx, cfg.DatabaseURL)
	if err != nil {
		slog.Error("Failed to connect to database", "error", err)
		os.Exit(1)
	}
	defer pool.Close()
	slog.Info("Connected to PostgreSQL successfully")

	// Initialize database migrations
	if err := database.RunMigrations(cfg.DatabaseURL); err != nil {
		slog.Warn("Goose migrations notice", "msg", err)
	}

	// Repositories & Services
	authRepo := auth.NewPgRepository(pool)
	tokenSvc := auth.NewJWTService(cfg.JWTSecret, cfg.JWTAccessTTL, cfg.JWTRefreshTTL)
	authHandler := auth.NewHandler(authRepo, tokenSvc, cfg.JWTRefreshTTL)

	stationsRepo := stations.NewPgRepository(pool)
	stationsHandler := stations.NewHandler(stationsRepo)

	journeyRepo := journey.NewPgRepository(pool)
	journeyHandler := journey.NewHandler(journeyRepo)
	// Preload routing graph
	_ = journeyHandler.InitGraph()

	reportsRepo := reports.NewPgRepository(pool)
	reportsHandler := reports.NewHandler(reportsRepo)

	crowdService := crowdsense.NewCrowdService(pool)
	crowdHandler := crowdsense.NewHandler(crowdService)

	assistantHandler := assistant.NewHandler(cfg.AIServiceURL, cfg.AIAPIKey, stationsRepo, journeyRepo)

	adminHandler := admin.NewHandler(pool, reportsRepo)

	// Setup Chi router
	r := chi.NewRouter()

	// Global middleware
	r.Use(chimiddleware.RequestID)
	r.Use(chimiddleware.RealIP)
	r.Use(middleware.RequestLogger())
	r.Use(chimiddleware.Recoverer)
	r.Use(chimiddleware.Timeout(30 * time.Second))

	// CORS configuration
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   cfg.AllowedOrigins,
		AllowedMethods:   []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type", "X-CSRF-Token"},
		ExposedHeaders:   []string{"Link"},
		AllowCredentials: true,
		MaxAge:           300,
	}))

	// Health and readiness probes
	r.Get("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte(`{"status":"healthy","service":"metromate-api"}`))
	})
	r.Get("/ready", func(w http.ResponseWriter, r *http.Request) {
		if err := pool.Ping(r.Context()); err != nil {
			w.WriteHeader(http.StatusServiceUnavailable)
			_, _ = w.Write([]byte(`{"status":"unready","error":"database unreachable"}`))
			return
		}
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte(`{"status":"ready"}`))
	})

	// API v1 routes
	r.Route("/api/v1", func(v1 chi.Router) {
		// Public Auth
		v1.Post("/auth/register", authHandler.Register)
		v1.Post("/auth/login", authHandler.Login)
		v1.Post("/auth/refresh", authHandler.Refresh)
		v1.Post("/auth/logout", authHandler.Logout)

		// Stations (Public read)
		v1.Get("/lines", stationsHandler.ListLines)
		v1.Get("/stations", stationsHandler.List)
		v1.Get("/stations/search", stationsHandler.Search)
		v1.Get("/stations/nearby", stationsHandler.Nearby)
		v1.Get("/stations/{id}", stationsHandler.GetByID)
		v1.Get("/stations/{id}/lines", stationsHandler.GetLines)
		v1.Get("/stations/{id}/exits", stationsHandler.GetExits)
		v1.Get("/stations/{id}/facilities", stationsHandler.GetFacilities)
		v1.Get("/stations/{id}/reports", reportsHandler.List)
		v1.Get("/stations/{id}/crowd", crowdHandler.GetStationCrowd)

		// Journey Planner (Public route calculation)
		v1.Post("/journeys/plan", journeyHandler.Plan)
		v1.Get("/journeys/plan", journeyHandler.Plan)
		v1.Get("/journey/plan", journeyHandler.Plan)
		v1.Post("/journey/plan", journeyHandler.Plan)

		// Public Crowd Status Read
		v1.Get("/crowd/stations/{stationId}", crowdHandler.GetStationCrowd)
		v1.Get("/crowd/history/{stationId}", crowdHandler.GetHistory)

		// Public Reports Read
		v1.Get("/reports", reportsHandler.List)
		v1.Get("/reports/{id}", reportsHandler.GetByID)

		// AI Assistant
		v1.Post("/assistant/chat", assistantHandler.Chat)

		// Realtime WebSockets for Community Reports and Crowd Updates
		v1.Get("/ws", realtime.ServeWS)

		// Authenticated Routes
		v1.Group(func(authGroup chi.Router) {
			authGroup.Use(middleware.Auth(tokenSvc))

			// User Profile
			authGroup.Get("/users/me", authHandler.Me)
			authGroup.Patch("/users/me", authHandler.UpdateMe)

			// Saved Journeys
			authGroup.Get("/journeys/saved", journeyHandler.ListSaved)
			authGroup.Post("/journeys/saved", journeyHandler.Save)
			authGroup.Delete("/journeys/saved/{id}", journeyHandler.DeleteSaved)

			// Reports Mutation
			authGroup.Post("/reports", reportsHandler.Create)
			authGroup.Post("/reports/{id}/confirm", reportsHandler.Confirm)
			authGroup.Post("/reports/{id}/flag", reportsHandler.Flag)

			// Crowd Reporting
			authGroup.Post("/crowd/reports", crowdHandler.Submit)
		})

		// Admin Moderation Routes
		v1.Group(func(adminGroup chi.Router) {
			adminGroup.Use(middleware.Auth(tokenSvc))
			adminGroup.Use(middleware.RequireRole("admin"))

			adminGroup.Get("/admin/reports/pending", adminHandler.GetPendingReports)
			adminGroup.Patch("/admin/reports/{id}/status", adminHandler.UpdateReportStatus)
			adminGroup.Get("/admin/dashboard", adminHandler.Dashboard)
		})
	})

	// HTTP Server configuration
	srv := &http.Server{
		Addr:         cfg.ServerAddress(),
		Handler:      r,
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 15 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	// Server run in background goroutine
	serverErr := make(chan error, 1)
	go func() {
		slog.Info("Server listening on " + srv.Addr)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			serverErr <- err
		}
	}()

	// Graceful shutdown on SIGINT / SIGTERM
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	select {
	case err := <-serverErr:
		slog.Error("Server encountered fatal error", "error", err)
	case sig := <-quit:
		slog.Info("Shutdown signal received", "signal", sig.String())
		shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer shutdownCancel()

		if err := srv.Shutdown(shutdownCtx); err != nil {
			slog.Error("Server forced to shutdown", "error", err)
		} else {
			slog.Info("Server gracefully stopped")
		}
	}
}
