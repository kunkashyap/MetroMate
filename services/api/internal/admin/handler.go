package admin

import (
	"encoding/json"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/middleware"
	"github.com/metromate/api/internal/reports"
)

type Handler struct {
	pool        *pgxpool.Pool
	reportsRepo reports.Repository
}

func NewHandler(pool *pgxpool.Pool, reportsRepo reports.Repository) *Handler {
	return &Handler{pool: pool, reportsRepo: reportsRepo}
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

// GetPendingReports handles GET /admin/reports/pending
func (h *Handler) GetPendingReports(w http.ResponseWriter, r *http.Request) {
	limitStr := r.URL.Query().Get("limit")
	offsetStr := r.URL.Query().Get("offset")

	limit := 20
	offset := 0
	if l, err := strconv.Atoi(limitStr); err == nil && l > 0 {
		limit = l
	}
	if o, err := strconv.Atoi(offsetStr); err == nil && o >= 0 {
		offset = o
	}

	reps, total, err := h.reportsRepo.ListPendingReports(r.Context(), limit, offset)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to list pending reports")
		return
	}

	respondJSON(w, http.StatusOK, map[string]interface{}{
		"reports": reps,
		"total":   total,
		"limit":   limit,
		"offset":  offset,
	})
}

type updateStatusRequest struct {
	Status string `json:"status"` // "verified", "rejected"
}

// UpdateReportStatus handles PATCH /admin/reports/{id}/status
func (h *Handler) UpdateReportStatus(w http.ResponseWriter, r *http.Request) {
	adminID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	id := chi.URLParam(r, "id")
	var req updateStatusRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if req.Status != "verified" && req.Status != "rejected" {
		respondError(w, http.StatusBadRequest, "status must be 'verified' or 'rejected'")
		return
	}

	if err := h.reportsRepo.UpdateReportStatus(r.Context(), id, req.Status, adminID); err != nil {
		respondError(w, http.StatusInternalServerError, "failed to update report status")
		return
	}

	respondJSON(w, http.StatusOK, map[string]string{
		"message": "report status updated",
		"status":  req.Status,
	})
}

// Dashboard handles GET /admin/dashboard
func (h *Handler) Dashboard(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()

	var totalUsers, totalStations, pendingReports, activeCrowdReports int

	_ = h.pool.QueryRow(ctx, "SELECT COUNT(*) FROM users").Scan(&totalUsers)
	_ = h.pool.QueryRow(ctx, "SELECT COUNT(*) FROM stations").Scan(&totalStations)
	_ = h.pool.QueryRow(ctx, "SELECT COUNT(*) FROM community_reports WHERE status = 'pending'").Scan(&pendingReports)
	_ = h.pool.QueryRow(ctx, "SELECT COUNT(*) FROM crowd_reports WHERE created_at > now() - INTERVAL '2 hours'").Scan(&activeCrowdReports)

	respondJSON(w, http.StatusOK, map[string]interface{}{
		"total_users":           totalUsers,
		"total_stations":        totalStations,
		"pending_reports":       pendingReports,
		"active_crowd_reports":  activeCrowdReports,
	})
}
