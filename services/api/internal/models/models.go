package models

import (
	"time"
)

// User represents an application user.
type User struct {
	ID           string    `json:"id"`
	Name         string    `json:"name"`
	Email        string    `json:"email"`
	Role         string    `json:"role"`
	PasswordHash string    `json:"-"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

// RefreshToken represents a stored refresh token.
type RefreshToken struct {
	ID        string    `json:"id"`
	UserID    string    `json:"user_id"`
	Token     string    `json:"token"`
	ExpiresAt time.Time `json:"expires_at"`
	CreatedAt time.Time `json:"created_at"`
}

// MetroLine represents a Delhi Metro line.
type MetroLine struct {
	ID            string `json:"id"`
	LineName      string `json:"line_name"`
	LineCode      string `json:"line_code"`
	OfficialColor string `json:"official_color"`
	Status        string `json:"status"`
}

// Station represents a metro station.
type Station struct {
	ID                 string    `json:"id"`
	OfficialName       string    `json:"official_name"`
	DisplayName        string    `json:"display_name"`
	Aliases            []string  `json:"aliases"`
	Latitude           float64   `json:"latitude"`
	Longitude          float64   `json:"longitude"`
	Zone               int       `json:"zone"`
	Description        string    `json:"description"`
	VerificationStatus string    `json:"verification_status"`
	Lines              []MetroLine `json:"lines,omitempty"`
}

// StationLineNode is an occurrence of a station on a specific line (a node in the graph).
type StationLineNode struct {
	ID            string `json:"id"`
	StationID     string `json:"station_id"`
	LineID        string `json:"line_id"`
	SequenceIndex int    `json:"sequence_index"`
	PlatformInfo  string `json:"platform_info"`
}

// RailConnection is an edge between two adjacent StationLineNodes on the same line.
type RailConnection struct {
	ID               string  `json:"id"`
	FromNodeID       string  `json:"from_node_id"`
	ToNodeID         string  `json:"to_node_id"`
	EstimatedMinutes float64 `json:"estimated_minutes"`
	DistanceMeters   float64 `json:"distance_meters"`
	Direction        string  `json:"direction"`
}

// TransferConnection is an edge between two nodes at an interchange station (different lines).
type TransferConnection struct {
	ID                   string  `json:"id"`
	FromNodeID           string  `json:"from_node_id"`
	ToNodeID             string  `json:"to_node_id"`
	TransferMinutes      float64 `json:"transfer_minutes"`
	WalkingDistance      float64 `json:"walking_distance"`
	AccessibilityStatus  string  `json:"accessibility_status"`
}

// StationExit represents an exit/entry point at a station.
type StationExit struct {
	ID                 string  `json:"id"`
	StationID          string  `json:"station_id"`
	ExitIdentifier     string  `json:"exit_identifier"`
	Latitude           float64 `json:"latitude"`
	Longitude          float64 `json:"longitude"`
	NearbyLandmark     string  `json:"nearby_landmark"`
	WalkingNotes       string  `json:"walking_notes"`
	AccessibilityStatus string `json:"accessibility_status"`
	VerificationStatus string  `json:"verification_status"`
}

// StationFacility represents a facility at a station (lift, toilet, etc.).
type StationFacility struct {
	ID                 string  `json:"id"`
	StationID          string  `json:"station_id"`
	FacilityType       string  `json:"facility_type"`
	Latitude           float64 `json:"latitude"`
	Longitude          float64 `json:"longitude"`
	Description        string  `json:"description"`
	OperatingStatus    string  `json:"operating_status"`
	VerificationStatus string  `json:"verification_status"`
}

// CommunityReport is a user-submitted real-time report about a station.
type CommunityReport struct {
	ID                 string    `json:"id"`
	UserID             string    `json:"user_id"`
	StationID          string    `json:"station_id"`
	Category           string    `json:"category"`
	Description        string    `json:"description"`
	Status             string    `json:"status"`
	ConfirmationCount  int       `json:"confirmation_count"`
	CreatedAt          time.Time `json:"created_at"`
	ExpiresAt          time.Time `json:"expires_at"`
}

// ReportConfirmation records a user confirming a community report.
type ReportConfirmation struct {
	ID        string    `json:"id"`
	ReportID  string    `json:"report_id"`
	UserID    string    `json:"user_id"`
	CreatedAt time.Time `json:"created_at"`
}

// CrowdReport is a user-submitted crowd level at a station node.
type CrowdReport struct {
	ID         string    `json:"id"`
	UserID     string    `json:"user_id"`
	StationID  string    `json:"station_id"`
	NodeID     string    `json:"node_id"`
	CrowdLevel string    `json:"crowd_level"` // "low", "moderate", "high", "very_high"
	CreatedAt  time.Time `json:"created_at"`
	ExpiresAt  time.Time `json:"expires_at"`
}

// SavedJourney is a user's bookmarked route.
type SavedJourney struct {
	ID                   string    `json:"id"`
	UserID               string    `json:"user_id"`
	SourceStationID      string    `json:"source_station_id"`
	DestinationStationID string    `json:"destination_station_id"`
	Label                string    `json:"label"`
	CreatedAt            time.Time `json:"created_at"`
	SourceStation        *Station  `json:"source_station,omitempty"`
	DestinationStation   *Station  `json:"destination_station,omitempty"`
}

// RouteStep is a single step in a planned route.
type RouteStep struct {
	Type            string  `json:"type"` // "board", "ride", "transfer", "exit"
	FromStationID   string  `json:"from_station_id"`
	FromStationName string  `json:"from_station_name"`
	ToStationID     string  `json:"to_station_id"`
	ToStationName   string  `json:"to_station_name"`
	LineID          string  `json:"line_id,omitempty"`
	LineName        string  `json:"line_name,omitempty"`
	LineColor       string  `json:"line_color,omitempty"`
	Direction       string  `json:"direction,omitempty"`
	DurationMinutes float64 `json:"duration_minutes"`
	StopsCount      int     `json:"stops_count,omitempty"`
	IsTransfer      bool    `json:"is_transfer"`
}

// RouteResult is the full output of a journey plan.
type RouteResult struct {
	SourceStationID      string      `json:"source_station_id"`
	DestinationStationID string      `json:"destination_station_id"`
	TotalMinutes         float64     `json:"total_minutes"`
	TotalStops           int         `json:"total_stops"`
	TotalTransfers       int         `json:"total_transfers"`
	FareINR              int         `json:"fare_inr"`
	Steps                []RouteStep `json:"steps"`
	Preference           string      `json:"preference"`
}

// CrowdAggregate is the aggregated crowd level for a station.
type CrowdAggregate struct {
	StationID      string    `json:"station_id"`
	Status         string    `json:"status"` // "ok" or "insufficient_data"
	MostCommonLevel string   `json:"most_common_level,omitempty"`
	Count          int       `json:"count"`
	LastReportedAt *time.Time `json:"last_reported_at,omitempty"`
}

// CrowdHistory is an hourly aggregate crowd data point.
type CrowdHistory struct {
	Hour            time.Time `json:"hour"`
	MostCommonLevel string    `json:"most_common_level"`
	Count           int       `json:"count"`
}
