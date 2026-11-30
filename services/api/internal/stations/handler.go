package stations

import (
	"encoding/json"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
)

// Handler handles HTTP requests for stations.
type Handler struct {
	repo Repository
}

// NewHandler creates a new stations HTTP handler.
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

// List handles GET /stations
func (h *Handler) List(w http.ResponseWriter, r *http.Request) {
	if q := r.URL.Query().Get("q"); q != "" {
		h.Search(w, r)
		return
	}

	limitStr := r.URL.Query().Get("limit")
	offsetStr := r.URL.Query().Get("offset")

	limit := 50
	offset := 0

	if l, err := strconv.Atoi(limitStr); err == nil && l > 0 && l <= 100 {
		limit = l
	}
	if o, err := strconv.Atoi(offsetStr); err == nil && o >= 0 {
		offset = o
	}

	stations, total, err := h.repo.ListStations(r.Context(), limit, offset)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to list stations")
		return
	}

	respondJSON(w, http.StatusOK, map[string]interface{}{
		"stations": stations,
		"total":    total,
		"limit":    limit,
		"offset":   offset,
	})
}

// Search handles GET /stations/search?q=
func (h *Handler) Search(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query().Get("q")
	if q == "" {
		respondError(w, http.StatusBadRequest, "query parameter 'q' is required")
		return
	}

	stations, err := h.repo.SearchStations(r.Context(), q)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to search stations")
		return
	}

	if stations == nil {
		stations = []modelsStationHelper{}
	}

	respondJSON(w, http.StatusOK, stations)
}

type modelsStationHelper = interface{}

// Nearby handles GET /stations/nearby?lat=&lng=&radius=
func (h *Handler) Nearby(w http.ResponseWriter, r *http.Request) {
	latStr := r.URL.Query().Get("lat")
	lngStr := r.URL.Query().Get("lng")
	radiusStr := r.URL.Query().Get("radius")

	lat, err := strconv.ParseFloat(latStr, 64)
	if err != nil {
		respondError(w, http.StatusBadRequest, "invalid 'lat' parameter")
		return
	}

	lng, err := strconv.ParseFloat(lngStr, 64)
	if err != nil {
		respondError(w, http.StatusBadRequest, "invalid 'lng' parameter")
		return
	}

	radiusMeters := 5000.0 // default 5km
	if radiusStr != "" {
		if rVal, err := strconv.ParseFloat(radiusStr, 64); err == nil && rVal > 0 {
			radiusMeters = rVal
		}
	}

	stations, err := h.repo.FindNearbyStations(r.Context(), lat, lng, radiusMeters)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to find nearby stations")
		return
	}

	if stations == nil {
		stations = []modelsStationHelper{}
	}

	respondJSON(w, http.StatusOK, stations)
}

// GetByID handles GET /stations/{id}
func (h *Handler) GetByID(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	if id == "" {
		respondError(w, http.StatusBadRequest, "station id is required")
		return
	}

	station, err := h.repo.GetStationByID(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusNotFound, "station not found")
		return
	}

	lines, _ := h.repo.GetStationLines(r.Context(), id)
	station.Lines = lines

	respondJSON(w, http.StatusOK, station)
}

// GetLines handles GET /stations/{id}/lines
func (h *Handler) GetLines(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	lines, err := h.repo.GetStationLines(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to retrieve lines")
		return
	}
	respondJSON(w, http.StatusOK, lines)
}

// GetExits handles GET /stations/{id}/exits
func (h *Handler) GetExits(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	exits, err := h.repo.GetStationExits(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to retrieve exits")
		return
	}
	respondJSON(w, http.StatusOK, exits)
}

// GetFacilities handles GET /stations/{id}/facilities
func (h *Handler) GetFacilities(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	facilities, err := h.repo.GetStationFacilities(r.Context(), id)
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to retrieve facilities")
		return
	}
	respondJSON(w, http.StatusOK, facilities)
}

// ListLines handles GET /lines — returns all metro lines with colors.
func (h *Handler) ListLines(w http.ResponseWriter, r *http.Request) {
	lines, err := h.repo.ListLines(r.Context())
	if err != nil {
		respondError(w, http.StatusInternalServerError, "failed to retrieve metro lines")
		return
	}
	if lines == nil {
		lines = []modelsLineHelper{}
	}
	respondJSON(w, http.StatusOK, lines)
}

type modelsLineHelper = interface{}
