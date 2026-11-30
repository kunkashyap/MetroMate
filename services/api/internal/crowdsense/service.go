package crowdsense

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/models"
)

type Service interface {
	SubmitCrowdReport(ctx context.Context, userID, stationID, nodeID, level string) (*models.CrowdReport, error)
	GetStationCrowd(ctx context.Context, stationID string) (*models.CrowdAggregate, error)
	GetCrowdHistory(ctx context.Context, stationID string) ([]models.CrowdHistory, error)
}

type CrowdService struct {
	pool *pgxpool.Pool
}

func NewCrowdService(pool *pgxpool.Pool) *CrowdService {
	return &CrowdService{pool: pool}
}

func (s *CrowdService) SubmitCrowdReport(ctx context.Context, userID, stationID, nodeID, level string) (*models.CrowdReport, error) {
	const q = `
		INSERT INTO crowd_reports (user_id, station_id, node_id, crowd_level, created_at, expires_at)
		VALUES ($1, $2, NULLIF($3, '')::uuid, $4, now(), now() + INTERVAL '2 hours')
		RETURNING id, user_id, station_id, COALESCE(node_id::text, ''), crowd_level, created_at, expires_at`

	cr := &models.CrowdReport{}
	err := s.pool.QueryRow(ctx, q, userID, stationID, nodeID, level).Scan(
		&cr.ID, &cr.UserID, &cr.StationID, &cr.NodeID, &cr.CrowdLevel, &cr.CreatedAt, &cr.ExpiresAt,
	)
	if err != nil {
		return nil, fmt.Errorf("submitting crowd report: %w", err)
	}
	return cr, nil
}

func (s *CrowdService) GetStationCrowd(ctx context.Context, stationID string) (*models.CrowdAggregate, error) {
	// Aggregate active crowd reports for this station in the last 2 hours
	const q = `
		SELECT crowd_level, COUNT(*) as cnt, MAX(created_at) as latest
		FROM crowd_reports
		WHERE station_id = $1 AND created_at > (now() - INTERVAL '2 hours')
		GROUP BY crowd_level
		ORDER BY cnt DESC`

	rows, err := s.pool.Query(ctx, q, stationID)
	if err != nil {
		return nil, fmt.Errorf("querying crowd aggregates: %w", err)
	}
	defer rows.Close()

	totalCount := 0
	topLevel := ""
	maxCnt := 0
	var lastReported *time.Time

	for rows.Next() {
		var level string
		var cnt int
		var latest time.Time
		if err := rows.Scan(&level, &cnt, &latest); err != nil {
			return nil, err
		}
		totalCount += cnt
		if cnt > maxCnt {
			maxCnt = cnt
			topLevel = level
		}
		if lastReported == nil || latest.After(*lastReported) {
			lastReported = &latest
		}
	}

	agg := &models.CrowdAggregate{
		StationID:      stationID,
		Count:          totalCount,
		LastReportedAt: lastReported,
	}

	// Threshold: At least 3 independent reports required to compute a community crowd indicator
	if totalCount < 3 {
		agg.Status = "insufficient_data"
		agg.MostCommonLevel = "insufficient_information"
	} else {
		agg.Status = "ok"
		agg.MostCommonLevel = topLevel
	}

	return agg, nil
}

func (s *CrowdService) GetCrowdHistory(ctx context.Context, stationID string) ([]models.CrowdHistory, error) {
	const q = `
		SELECT date_trunc('hour', created_at) as hr,
		       crowd_level,
		       COUNT(*) as cnt
		FROM crowd_reports
		WHERE station_id = $1 AND created_at > (now() - INTERVAL '24 hours')
		GROUP BY hr, crowd_level
		ORDER BY hr ASC`

	rows, err := s.pool.Query(ctx, q, stationID)
	if err != nil {
		return nil, fmt.Errorf("querying crowd history: %w", err)
	}
	defer rows.Close()

	hourMap := make(map[time.Time]map[string]int)
	for rows.Next() {
		var hr time.Time
		var lvl string
		var count int
		if err := rows.Scan(&hr, &lvl, &count); err != nil {
			return nil, err
		}
		if _, ok := hourMap[hr]; !ok {
			hourMap[hr] = make(map[string]int)
		}
		hourMap[hr][lvl] += count
	}

	var history []models.CrowdHistory
	for hr, counts := range hourMap {
		bestLvl := "low"
		topCnt := 0
		sumCnt := 0
		for lvl, c := range counts {
			sumCnt += c
			if c > topCnt {
				topCnt = c
				bestLvl = lvl
			}
		}
		history = append(history, models.CrowdHistory{
			Hour:            hr,
			MostCommonLevel: bestLvl,
			Count:           sumCnt,
		})
	}

	return history, nil
}
