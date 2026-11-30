package journey

import (
	"encoding/json"
	"fmt"
	"net/http"
	"sync"

	"github.com/go-chi/chi/v5"
	"github.com/metromate/api/internal/middleware"
)

// Handler handles route planning and saved journeys.
type Handler struct {
	repo  Repository
	mu    sync.RWMutex
	graph *Graph
}

// NewHandler creates a new journey HTTP handler.
func NewHandler(repo Repository) *Handler {
	return &Handler{
		repo: repo,
	}
}

// InitGraph loads or reloads the in-memory graph.
func (h *Handler) InitGraph() error {
	h.mu.Lock()
	defer h.mu.Unlock()

	g, err := h.repo.LoadNetworkGraph(nil) // loaded with background context or on first query
	if err != nil {
		return err
	}
	h.graph = g
	return nil
}

func (h *Handler) getGraph(r *http.Request) (*Graph, error) {
	h.mu.RLock()
	if h.graph != nil {
		defer h.mu.RUnlock()
		return h.graph, nil
	}
	h.mu.RUnlock()

	// Load graph if not loaded yet
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.graph != nil {
		return h.graph, nil
	}

	g, err := h.repo.LoadNetworkGraph(r.Context())
	if err != nil {
		return nil, err
	}
	h.graph = g
	return h.graph, nil
}

type planRequest struct {
	FromStationID string `json:"from_station_id"`
	ToStationID   string `json:"to_station_id"`
	Preference    string `json:"preference"` // "fastest", "fewest_interchanges", "least_walking", "accessible"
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

// Plan handles POST /journeys/plan and GET /journeys/plan
func (h *Handler) Plan(w http.ResponseWriter, r *http.Request) {
	var req planRequest

	if r.Method == http.MethodGet {
		req.FromStationID = r.URL.Query().Get("from")
		if req.FromStationID == "" {
			req.FromStationID = r.URL.Query().Get("from_station_id")
		}
		req.ToStationID = r.URL.Query().Get("to")
		if req.ToStationID == "" {
			req.ToStationID = r.URL.Query().Get("to_station_id")
		}
		req.Preference = r.URL.Query().Get("preference")
	} else {
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			respondError(w, http.StatusBadRequest, "invalid request body")
			return
		}
	}

	if req.FromStationID == "" || req.ToStationID == "" {
		respondError(w, http.StatusBadRequest, "from_station_id and to_station_id are required")
		return
	}

	g, err := h.getGraph(r)
	if err != nil {
		respondError(w, http.StatusInternalServerError, fmt.Sprintf("failed to load network graph: %v", err))
		return
	}

	pref := DefaultPreferences(req.Preference)
	result, err := g.PlanRoute(req.FromStationID, req.ToStationID, pref)
	if err != nil {
		respondError(w, http.StatusUnprocessableEntity, err.Error())
		return
	}

	respondJSON(w, http.StatusOK, result)
}

// ListSaved handles GET /journeys/saved
func (h *Handler) ListSaved(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	journeys, err := h.repo.ListSavedJourneys(r.Context(), userID)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to list saved journeys")
		return
	}

	if journeys == nil {
		journeys = []modelsSavedJourneyHelper{}
	}

	respondJSON(w, http.StatusOK, journeys)
}

type modelsSavedJourneyHelper = interface{}

type saveJourneyRequest struct {
	SourceStationID      string `json:"source_station_id"`
	DestinationStationID string `json:"destination_station_id"`
	Label                string `json:"label"`
}

// Save handles POST /journeys/saved
func (h *Handler) Save(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	var req saveJourneyRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		respondError(w, http.StatusBadRequest, "invalid request payload")
		return
	}

	if req.SourceStationID == "" || req.DestinationStationID == "" {
		respondError(w, http.StatusBadRequest, "source_station_id and destination_station_id are required")
		return
	}

	saved, err := h.repo.SaveJourney(r.Context(), userID, req.SourceStationID, req.DestinationStationID, req.Label)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to save journey")
		return
	}

	respondJSON(w, http.StatusCreated, saved)
}

// DeleteSaved handles DELETE /journeys/saved/{id}
func (h *Handler) DeleteSaved(w http.ResponseWriter, r *http.Request) {
	userID, ok := middleware.UserIDFromContext(r.Context())
	if !ok {
		respondError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}

	journeyID := chi.URLParam(r, "id")
	if journeyID == "" {
		respondError(w, http.StatusBadRequest, "journey id is required")
		return
	}

	if err := h.repo.DeleteSavedJourney(r.Context(), userID, journeyID); err != nil {
		respondError(w, http.StatusNotFound, "journey not found or unauthorized")
		return
	}

	respondJSON(w, http.StatusOK, map[string]string{"message": "journey deleted"})
}
