package reports

import (
	"encoding/json"
	"net/http"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/metromate/api/internal/middleware"
	"github.com/metromate/api/internal/models"
	"github.com/metromate/api/internal/realtime"
)

type Handler struct {
	repo Repository
}

func NewHandler(repo Repository) *Handler {
	return &Handler{repo: repo}
}

func respondJSON(w http.ResponseWriter, status int, data interface{}) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(map[string]interface{}{
		"data":  data,
		"error": nil,
	})
}

func respondError(w http.ResponseWriter, status int, msg string) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(map[string]interface{}{
		"data":  nil,
		"error": msg,
	})
}

type createReportRequest struct {
	StationID   string `json:"station_id"`
	Category    string `json:"category"`
	Description string `json:"description"`
}

var validCategories = map[string]bool{
	"crowded_platform": true,
	"heavy_queue":      true,
	"broken_lift":      true,
	"broken_escalator": true,
	"blocked_entrance": true,
	"cleanliness":      true,
	"facility_issue":   true,
	"other":            true,
}

// Create handles POST /reports
func (h *Handler) Create(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	var req createReportRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	req.Category = strings.ToLower(strings.TrimSpace(req.Category))
	if req.StationID == "" {
		respondError(w, http.StatusBadRequest, "station_id is required")
		return
	}
	if !validCategories[req.Category] {
		respondError(w, http.StatusBadRequest, "invalid category")
		return
	}

	// Check if similar report submitted for same station & category in last 2 hours
	similar, err := h.repo.GetRecentSimilarReport(r.Context(), req.StationID, req.Category, 2*time.Hour)
	if err == nil && similar != nil {
		// Auto-confirm the existing report instead of creating redundant duplicate
		_ = h.repo.ConfirmReport(r.Context(), similar.ID, userID)
		respondJSON(w, http.StatusOK, map[string]interface{}{
			"message": "A recent matching report already exists; your confirmation has been added.",
			"report":  similar,
		})
		return
	}

	rep, err := h.repo.CreateReport(r.Context(), userID, req.StationID, req.Category, req.Description)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to create report")
		return
	}

	// Broadcast report in real-time to active commuters
	realtime.GetHub().Broadcast("report_created", rep.StationID, rep)

	respondJSON(w, http.StatusCreated, rep)
}

// List handles GET /reports?station_id= or GET /stations/{id}/reports
func (h *Handler) List(w http.ResponseWriter, r *http.Request) {
	stationID := r.URL.Query().Get("station_id")
	if stationID == "" {
		stationID = chi.URLParam(r, "id")
	}

	reports, err := h.repo.ListActiveReports(r.Context(), stationID)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to list reports")
		return
	}

	if reports == nil {
		reports = []models.CommunityReport{}
	}

	respondJSON(w, http.StatusOK, reports)
}

// GetByID handles GET /reports/{id}
func (h *Handler) GetByID(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	report, err := h.repo.GetReportByID(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusNotFound, "report not found")
		return
	}
	respondJSON(w, http.StatusOK, report)
}

// Confirm handles POST /reports/{id}/confirm
func (h *Handler) Confirm(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	id := chi.URLParam(r, "id")
	report, err := h.repo.GetReportByID(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusNotFound, "report not found")
		return
	}

	// User cannot confirm their own report
	if report.UserID == userID {
		respondError(w, http.StatusBadRequest, "you cannot confirm your own report")
		return
	}

	if err := h.repo.ConfirmReport(r.Context(), id, userID); err != nil {
		respondError(w, http.StatusBadRequest, err.Error())
		return
	}

	respondJSON(w, http.StatusOK, map[string]string{"message": "report confirmed"})
}

// Flag handles POST /reports/{id}/flag
func (h *Handler) Flag(w http.ResponseWriter, r *http.Request) {
	_, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	id := chi.URLParam(r, "id")
	// Mark report as under_review when flagged
	_ = h.repo.UpdateReportStatus(r.Context(), id, "under_review", "")

	respondJSON(w, http.StatusOK, map[string]string{"message": "report flagged for moderator review"})
}
