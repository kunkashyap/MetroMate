package reports

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/models"
)

// Repository manages database operations for community reports.
type Repository interface {
	CreateReport(ctx context.Context, userID, stationID, category, description string) (*models.CommunityReport, error)
	GetRecentSimilarReport(ctx context.Context, stationID, category string, within time.Duration) (*models.CommunityReport, error)
	ListActiveReports(ctx context.Context, stationID string) ([]models.CommunityReport, error)
	GetReportByID(ctx context.Context, id string) (*models.CommunityReport, error)
	ConfirmReport(ctx context.Context, reportID, userID string) error
	UpdateReportStatus(ctx context.Context, reportID, status, adminID string) error
	ListPendingReports(ctx context.Context, limit, offset int) ([]models.CommunityReport, int, error)
}

type PgRepository struct {
	pool *pgxpool.Pool
}

func NewPgRepository(pool *pgxpool.Pool) *PgRepository {
	return &PgRepository{pool: pool}
}

func (r *PgRepository) CreateReport(ctx context.Context, userID, stationID, category, description string) (*models.CommunityReport, error) {
	const q = `
		INSERT INTO community_reports (user_id, station_id, category, description, status, created_at, expires_at)
		VALUES ($1, $2, $3, $4, 'pending', now(), now() + INTERVAL '24 hours')
		RETURNING id, user_id, station_id, category, COALESCE(description, ''), status, created_at, expires_at`

	rep := &models.CommunityReport{}
	err := r.pool.QueryRow(ctx, q, userID, stationID, category, description).Scan(
		&rep.ID, &rep.UserID, &rep.StationID, &rep.Category, &rep.Description, &rep.Status,
		&rep.CreatedAt, &rep.ExpiresAt,
	)
	if err != nil {
		return nil, fmt.Errorf("creating community report: %w", err)
	}
	return rep, nil
}

func (r *PgRepository) GetRecentSimilarReport(ctx context.Context, stationID, category string, within time.Duration) (*models.CommunityReport, error) {
	const q = `
		SELECT id, user_id, station_id, category, COALESCE(description, ''), status, created_at, expires_at
		FROM community_reports
		WHERE station_id = $1 AND category = $2 AND created_at > (now() - $3::interval)
		LIMIT 1`

	rep := &models.CommunityReport{}
	intervalStr := fmt.Sprintf("%d seconds", int(within.Seconds()))
	err := r.pool.QueryRow(ctx, q, stationID, category, intervalStr).Scan(
		&rep.ID, &rep.UserID, &rep.StationID, &rep.Category, &rep.Description, &rep.Status,
		&rep.CreatedAt, &rep.ExpiresAt,
	)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return rep, nil
}

func (r *PgRepository) ListActiveReports(ctx context.Context, stationID string) ([]models.CommunityReport, error) {
	baseQ := `
		SELECT cr.id, cr.user_id, cr.station_id, cr.category, COALESCE(cr.description, ''),
		       cr.status, cr.created_at, cr.expires_at,
		       (SELECT COUNT(*) FROM report_confirmations rc WHERE rc.report_id = cr.id) AS confirmation_count
		FROM community_reports cr
		WHERE cr.expires_at > now() AND cr.status != 'rejected'`

	var rows pgx.Rows
	var err error

	if stationID != "" {
		baseQ += ` AND cr.station_id = $1 ORDER BY cr.created_at DESC LIMIT 50`
		rows, err = r.pool.Query(ctx, baseQ, stationID)
	} else {
		baseQ += ` ORDER BY cr.created_at DESC LIMIT 50`
		rows, err = r.pool.Query(ctx, baseQ)
	}

	if err != nil {
		return nil, fmt.Errorf("listing active reports: %w", err)
	}
	defer rows.Close()

	var reports []models.CommunityReport
	for rows.Next() {
		var rep models.CommunityReport
		if err := rows.Scan(
			&rep.ID, &rep.UserID, &rep.StationID, &rep.Category, &rep.Description,
			&rep.Status, &rep.CreatedAt, &rep.ExpiresAt, &rep.ConfirmationCount,
		); err != nil {
			return nil, fmt.Errorf("scanning community report: %w", err)
		}
		reports = append(reports, rep)
	}
	return reports, rows.Err()
}

func (r *PgRepository) GetReportByID(ctx context.Context, id string) (*models.CommunityReport, error) {
	const q = `
		SELECT cr.id, cr.user_id, cr.station_id, cr.category, COALESCE(cr.description, ''),
		       cr.status, cr.created_at, cr.expires_at,
		       (SELECT COUNT(*) FROM report_confirmations rc WHERE rc.report_id = cr.id) AS confirmation_count
		FROM community_reports cr
		WHERE cr.id = $1`

	rep := &models.CommunityReport{}
	err := r.pool.QueryRow(ctx, q, id).Scan(
		&rep.ID, &rep.UserID, &rep.StationID, &rep.Category, &rep.Description,
		&rep.Status, &rep.CreatedAt, &rep.ExpiresAt, &rep.ConfirmationCount,
	)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("report not found")
		}
		return nil, err
	}
	return rep, nil
}

func (r *PgRepository) ConfirmReport(ctx context.Context, reportID, userID string) error {
	const q = `
		INSERT INTO report_confirmations (report_id, user_id)
		VALUES ($1, $2)
		ON CONFLICT (report_id, user_id) DO NOTHING`

	cmdTag, err := r.pool.Exec(ctx, q, reportID, userID)
	if err != nil {
		return fmt.Errorf("confirming report: %w", err)
	}
	if cmdTag.RowsAffected() == 0 {
		return fmt.Errorf("user has already confirmed this report")
	}

	// If report reaches 3 confirmations, elevate status to 'verified' automatically
	const autoVerifyQ = `
		UPDATE community_reports
		SET status = 'verified', verified_at = now()
		WHERE id = $1 AND status = 'pending' AND (
			SELECT COUNT(*) FROM report_confirmations WHERE report_id = $1
		) >= 3`
	_, _ = r.pool.Exec(ctx, autoVerifyQ, reportID)

	return nil
}

func (r *PgRepository) UpdateReportStatus(ctx context.Context, reportID, status, adminID string) error {
	const q = `
		UPDATE community_reports
		SET status = $1, verified_at = now(), verified_by = $2
		WHERE id = $3`

	cmdTag, err := r.pool.Exec(ctx, q, status, adminID, reportID)
	if err != nil {
		return fmt.Errorf("updating report status: %w", err)
	}
	if cmdTag.RowsAffected() == 0 {
		return fmt.Errorf("report not found")
	}
	return nil
}

func (r *PgRepository) ListPendingReports(ctx context.Context, limit, offset int) ([]models.CommunityReport, int, error) {
	const countQ = `SELECT COUNT(*) FROM community_reports WHERE status = 'pending'`
	var total int
	if err := r.pool.QueryRow(ctx, countQ).Scan(&total); err != nil {
		return nil, 0, err
	}

	const q = `
		SELECT id, user_id, station_id, category, COALESCE(description, ''), status, created_at, expires_at,
		       (SELECT COUNT(*) FROM report_confirmations rc WHERE rc.report_id = community_reports.id) AS confirmation_count
		FROM community_reports
		WHERE status = 'pending'
		ORDER BY created_at ASC
		LIMIT $1 OFFSET $2`

	rows, err := r.pool.Query(ctx, q, limit, offset)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	var reports []models.CommunityReport
	for rows.Next() {
		var rep models.CommunityReport
		if err := rows.Scan(
			&rep.ID, &rep.UserID, &rep.StationID, &rep.Category, &rep.Description,
			&rep.Status, &rep.CreatedAt, &rep.ExpiresAt, &rep.ConfirmationCount,
		); err != nil {
			return nil, 0, err
		}
		reports = append(reports, rep)
	}
	return reports, total, rows.Err()
}
