package assistant

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"

	"github.com/metromate/api/internal/journey"
	"github.com/metromate/api/internal/stations"
)

type Handler struct {
	aiServiceURL string
	apiKey       string
	stationRepo  stations.Repository
	journeyRepo  journey.Repository
	httpClient   *http.Client
}

func NewHandler(aiServiceURL, apiKey string, stationRepo stations.Repository, journeyRepo journey.Repository) *Handler {
	return &Handler{
		aiServiceURL: aiServiceURL,
		apiKey:       apiKey,
		stationRepo:  stationRepo,
		journeyRepo:  journeyRepo,
		httpClient:   &http.Client{Timeout: 20 * time.Second},
	}
}

type chatMessage struct {
	Role    string `json:"role"` // "user", "assistant"
	Content string `json:"content"`
}

type chatRequest struct {
	Messages []chatMessage `json:"messages"`
}

type chatResponse struct {
	Message    string `json:"message"`
	SourceMode string `json:"source_mode"` // "ai" or "deterministic_fallback"
}

func respondJSON(w http.ResponseWriter, status int, data interface{}) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(map[string]interface{}{
		"data":  data,
		"error": nil,
	})
}

// Chat handles POST /assistant/chat
func (h *Handler) Chat(w http.ResponseWriter, r *http.Request) {
	var req chatRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || len(req.Messages) == 0 {
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusBadRequest)
		_ = json.NewEncoder(w).Encode(map[string]interface{}{
			"data":  nil,
			"error": "messages array is required",
		})
		return
	}

	lastMsg := req.Messages[len(req.Messages)-1].Content

	// Try calling AI Python microservice if available and configured
	if h.aiServiceURL != "" {
		reply, err := h.callAIService(r.Context(), req.Messages)
		if err == nil && reply != "" {
			respondJSON(w, http.StatusOK, chatResponse{
				Message:    reply,
				SourceMode: "ai",
			})
			return
		}
	}

	// Deterministic Fallback: Parse query against station and routing database
	fallbackReply := h.handleDeterministicFallback(r.Context(), lastMsg)
	respondJSON(w, http.StatusOK, chatResponse{
		Message:    fallbackReply,
		SourceMode: "deterministic_fallback",
	})
}

func (h *Handler) callAIService(ctx context.Context, msgs []chatMessage) (string, error) {
	reqPayload, err := json.Marshal(map[string]interface{}{
		"messages": msgs,
	})
	if err != nil {
		return "", err
	}

	req, err := http.NewRequestWithContext(ctx, "POST", h.aiServiceURL+"/chat", bytes.NewBuffer(reqPayload))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")

	resp, err := h.httpClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("ai service returned status %d", resp.StatusCode)
	}

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", err
	}

	var res struct {
		Reply string `json:"reply"`
	}
	if err := json.Unmarshal(body, &res); err != nil {
		return "", err
	}

	return res.Reply, nil
}

func (h *Handler) handleDeterministicFallback(ctx context.Context, query string) string {
	lower := strings.ToLower(query)

	// Check if user is asking for station search or info
	results, err := h.stationRepo.SearchStations(ctx, query)
	if err == nil && len(results) > 0 {
		st := results[0]
		exits, _ := h.stationRepo.GetStationExits(ctx, st.ID)
		lines, _ := h.stationRepo.GetStationLines(ctx, st.ID)

		var lineNames []string
		for _, l := range lines {
			lineNames = append(lineNames, l.LineName)
		}

		resp := fmt.Sprintf("📍 **%s** (%s)\n", st.DisplayName, st.VerificationStatus)
		if len(lineNames) > 0 {
			resp += fmt.Sprintf("• Connected lines: %s\n", strings.Join(lineNames, ", "))
		}
		if len(exits) > 0 {
			resp += fmt.Sprintf("• Number of exits/gates: %d\n", len(exits))
			for i, ex := range exits {
				if i >= 3 {
					break
				}
				resp += fmt.Sprintf("  - %s: %s (%s)\n", ex.ExitIdentifier, ex.NearbyLandmark, ex.AccessibilityStatus)
			}
		}
		resp += "\n*(Note: Displayed using verified backend database data; LLM assistant in fallback mode)*"
		return resp
	}

	if strings.Contains(lower, "route") || strings.Contains(lower, "from") || strings.Contains(lower, "reach") {
		return "To plan your journey, please use the **Journey Planner** tab. Select your origin and destination station, and MetroMate will compute the optimal path with interchange and accessibility guidance.\n\n*(Verified algorithm result)*"
	}

	return "I am the MetroMate assistant. I can help you find station information, exits, facilities, crowd levels, and optimal journey paths on the Delhi Metro network. What station or journey would you like to check?"
}
