package journey

import (
	"context"
	"fmt"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/models"
)

// Repository provides database access for graph construction and saved journeys.
type Repository interface {
	LoadNetworkGraph(ctx context.Context) (*Graph, error)
	SaveJourney(ctx context.Context, userID, sourceID, destID, label string) (*models.SavedJourney, error)
	ListSavedJourneys(ctx context.Context, userID string) ([]models.SavedJourney, error)
	DeleteSavedJourney(ctx context.Context, userID, journeyID string) error
}

type PgRepository struct {
	pool *pgxpool.Pool
}

func NewPgRepository(pool *pgxpool.Pool) *PgRepository {
	return &PgRepository{pool: pool}
}

// LoadNetworkGraph fetches nodes and edges from PostgreSQL to build the in-memory routing graph.
func (r *PgRepository) LoadNetworkGraph(ctx context.Context) (*Graph, error) {
	g := NewGraph()

	// 1. Fetch all station line nodes
	const nodesQ = `
		SELECT sln.id, sln.station_id, sln.line_id, sln.sequence_index,
		       s.display_name, ml.line_name, ml.official_color
		FROM station_line_nodes sln
		JOIN stations s ON s.id = sln.station_id
		JOIN metro_lines ml ON ml.id = sln.line_id
		ORDER BY sln.sequence_index`

	nodeRows, err := r.pool.Query(ctx, nodesQ)
	if err != nil {
		return nil, fmt.Errorf("loading graph nodes: %w", err)
	}
	defer nodeRows.Close()

	for nodeRows.Next() {
		var n Node
		if err := nodeRows.Scan(&n.ID, &n.StationID, &n.LineID, &n.SequenceIdx, &n.StationName, &n.LineName, &n.LineColor); err != nil {
			return nil, fmt.Errorf("scanning graph node: %w", err)
		}
		g.AddNode(&n)
	}
	if err := nodeRows.Err(); err != nil {
		return nil, err
	}

	// 2. Fetch rail connections
	const railQ = `
		SELECT from_node_id, to_node_id, estimated_minutes, COALESCE(distance_meters, 0), COALESCE(direction, '')
		FROM rail_connections`

	railRows, err := r.pool.Query(ctx, railQ)
	if err != nil {
		return nil, fmt.Errorf("loading rail connections: %w", err)
	}
	defer railRows.Close()

	for railRows.Next() {
		var fromID, toID, direction string
		var mins, dist float64
		if err := railRows.Scan(&fromID, &toID, &mins, &dist, &direction); err != nil {
			return nil, fmt.Errorf("scanning rail edge: %w", err)
		}
		g.AddEdge(fromID, &Edge{
			ToNodeID:            toID,
			WeightMinutes:       mins,
			DistanceMeters:      dist,
			EdgeType:            "rail",
			AccessibilityStatus: "accessible",
			Direction:           direction,
		})
	}

	// 3. Fetch transfer connections
	const transferQ = `
		SELECT from_node_id, to_node_id, transfer_minutes, COALESCE(walking_distance, 0), accessibility_status
		FROM transfer_connections`

	transferRows, err := r.pool.Query(ctx, transferQ)
	if err != nil {
		return nil, fmt.Errorf("loading transfer connections: %w", err)
	}
	defer transferRows.Close()

	for transferRows.Next() {
		var fromID, toID, access string
		var mins, dist float64
		if err := transferRows.Scan(&fromID, &toID, &mins, &dist, &access); err != nil {
			return nil, fmt.Errorf("scanning transfer edge: %w", err)
		}
		g.AddEdge(fromID, &Edge{
			ToNodeID:            toID,
			WeightMinutes:       mins,
			DistanceMeters:      dist,
			EdgeType:            "transfer",
			AccessibilityStatus: access,
		})
	}

	return g, nil
}

func (r *PgRepository) SaveJourney(ctx context.Context, userID, sourceID, destID, label string) (*models.SavedJourney, error) {
	const q = `
		INSERT INTO saved_journeys (user_id, source_station_id, destination_station_id, label)
		VALUES ($1, $2, $3, $4)
		RETURNING id, user_id, source_station_id, destination_station_id, label, created_at`

	j := &models.SavedJourney{}
	err := r.pool.QueryRow(ctx, q, userID, sourceID, destID, label).Scan(
		&j.ID, &j.UserID, &j.SourceStationID, &j.DestinationStationID, &j.Label, &j.CreatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("saving journey: %w", err)
	}
	return j, nil
}

func (r *PgRepository) ListSavedJourneys(ctx context.Context, userID string) ([]models.SavedJourney, error) {
	const q = `
		SELECT sj.id, sj.user_id, sj.source_station_id, sj.destination_station_id, sj.label, sj.created_at,
		       s1.display_name, s2.display_name
		FROM saved_journeys sj
		JOIN stations s1 ON s1.id = sj.source_station_id
		JOIN stations s2 ON s2.id = sj.destination_station_id
		WHERE sj.user_id = $1
		ORDER BY sj.created_at DESC`

	rows, err := r.pool.Query(ctx, q, userID)
	if err != nil {
		return nil, fmt.Errorf("listing saved journeys: %w", err)
	}
	defer rows.Close()

	var journeys []models.SavedJourney
	for rows.Next() {
		var j models.SavedJourney
		var srcName, dstName string
		if err := rows.Scan(&j.ID, &j.UserID, &j.SourceStationID, &j.DestinationStationID, &j.Label, &j.CreatedAt, &srcName, &dstName); err != nil {
			return nil, fmt.Errorf("scanning saved journey: %w", err)
		}
		j.SourceStation = &models.Station{ID: j.SourceStationID, DisplayName: srcName}
		j.DestinationStation = &models.Station{ID: j.DestinationStationID, DisplayName: dstName}
		journeys = append(journeys, j)
	}
	return journeys, rows.Err()
}

func (r *PgRepository) DeleteSavedJourney(ctx context.Context, userID, journeyID string) error {
	const q = `DELETE FROM saved_journeys WHERE id = $1 AND user_id = $2`
	cmdTag, err := r.pool.Exec(ctx, q, journeyID, userID)
	if err != nil {
		return fmt.Errorf("deleting saved journey: %w", err)
	}
	if cmdTag.RowsAffected() == 0 {
		return fmt.Errorf("saved journey not found")
	}
	return nil
}
