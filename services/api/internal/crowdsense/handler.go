package crowdsense

import (
	"encoding/json"
	"net/http"
	"strings"

	"github.com/go-chi/chi/v5"
	"github.com/metromate/api/internal/middleware"
	"github.com/metromate/api/internal/realtime"
)

type Handler struct {
	svc Service
}

func NewHandler(svc Service) *Handler {
	return &Handler{svc: svc}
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

type submitCrowdRequest struct {
	StationID string `json:"station_id"`
	NodeID    string `json:"node_id,omitempty"`
	Level     string `json:"crowd_level"` // "low", "moderate", "high", "very_high"
}

var validLevels = map[string]bool{
	"low":       true,
	"moderate":  true,
	"high":      true,
	"very_high": true,
}

// Submit handles POST /crowd/reports
func (h *Handler) Submit(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	var req submitCrowdRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	req.Level = strings.ToLower(strings.TrimSpace(req.Level))
	if req.StationID == "" {
		respondError(w, http.StatusBadRequest, "station_id is required")
		return
	}
	if !validLevels[req.Level] {
		respondError(w, http.StatusBadRequest, "crowd_level must be one of: low, moderate, high, very_high")
		return
	}

	rep, err := h.svc.SubmitCrowdReport(r.Context(), userID, req.StationID, req.NodeID, req.Level)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to submit crowd report")
		return
	}

	realtime.GetHub().Broadcast("crowd_updated", rep.StationID, rep)

	respondJSON(w, http.StatusCreated, rep)
}

// GetStationCrowd handles GET /crowd/stations/{stationId} or /stations/{id}/crowd
func (h *Handler) GetStationCrowd(w http.ResponseWriter, r *http.Request) {
	stationID := chi.URLParam(r, "stationId")
	if stationID == "" {
		stationID = chi.URLParam(r, "id")
	}
	if stationID == "" {
		respondError(w, http.StatusBadRequest, "stationId is required")
		return
	}

	agg, err := h.svc.GetStationCrowd(r.Context(), stationID)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to fetch crowd information")
		return
	}

	respondJSON(w, http.StatusOK, agg)
}

// GetHistory handles GET /crowd/history/{stationId}
func (h *Handler) GetHistory(w http.ResponseWriter, r *http.Request) {
	stationID := chi.URLParam(r, "stationId")
	if stationID == "" {
		respondError(w, http.StatusBadRequest, "stationId is required")
		return
	}

	history, err := h.svc.GetCrowdHistory(r.Context(), stationID)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to fetch crowd history")
		return
	}

	if history == nil {
		history = []modelsCrowdHistoryHelper{}
	}

	respondJSON(w, http.StatusOK, history)
}

type modelsCrowdHistoryHelper = interface{}
