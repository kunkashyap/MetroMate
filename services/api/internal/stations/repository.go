package stations

import (
	"context"
	"fmt"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/models"
)

// Repository defines the data access interface for station operations.
type Repository interface {
	ListStations(ctx context.Context, limit, offset int) ([]models.Station, int, error)
	SearchStations(ctx context.Context, query string) ([]models.Station, error)
	FindNearbyStations(ctx context.Context, lat, lng, radiusMeters float64) ([]models.Station, error)
	GetStationByID(ctx context.Context, id string) (*models.Station, error)
	GetStationLines(ctx context.Context, stationID string) ([]models.MetroLine, error)
	GetStationExits(ctx context.Context, stationID string) ([]models.StationExit, error)
	GetStationFacilities(ctx context.Context, stationID string) ([]models.StationFacility, error)
	ListLines(ctx context.Context) ([]models.MetroLine, error)
}

// PgRepository is the PostgreSQL implementation of the station Repository.
type PgRepository struct {
	pool *pgxpool.Pool
}

// NewPgRepository creates a new stations PgRepository.
func NewPgRepository(pool *pgxpool.Pool) *PgRepository {
	return &PgRepository{pool: pool}
}

// ListStations returns a paginated list of stations and total count.
func (r *PgRepository) ListStations(ctx context.Context, limit, offset int) ([]models.Station, int, error) {
	const countQ = `SELECT COUNT(*) FROM stations`
	var total int
	if err := r.pool.QueryRow(ctx, countQ).Scan(&total); err != nil {
		return nil, 0, fmt.Errorf("counting stations: %w", err)
	}

	const q = `
		SELECT id, official_name, display_name, aliases, latitude, longitude, zone,
		       COALESCE(description, ''), verification_status
		FROM stations
		ORDER BY official_name
		LIMIT $1 OFFSET $2`

	rows, err := r.pool.Query(ctx, q, limit, offset)
	if err != nil {
		return nil, 0, fmt.Errorf("listing stations: %w", err)
	}
	defer rows.Close()

	stations, err := scanStations(rows)
	if err != nil {
		return nil, 0, err
	}
	return stations, total, nil
}

// SearchStations performs a full-text + alias search.
func (r *PgRepository) SearchStations(ctx context.Context, query string) ([]models.Station, error) {
	term := "%" + strings.ToLower(query) + "%"
	const q = `
		SELECT id, official_name, display_name, aliases, latitude, longitude, zone,
		       COALESCE(description, ''), verification_status
		FROM stations
		WHERE LOWER(official_name) LIKE $1
		   OR LOWER(display_name) LIKE $1
		   OR EXISTS (
		       SELECT 1 FROM unnest(aliases) AS alias
		       WHERE LOWER(alias) LIKE $1
		   )
		ORDER BY official_name
		LIMIT 20`

	rows, err := r.pool.Query(ctx, q, term)
	if err != nil {
		return nil, fmt.Errorf("searching stations: %w", err)
	}
	defer rows.Close()
	return scanStations(rows)
}

// FindNearbyStations finds stations within radiusMeters using spherical distance calculation.
func (r *PgRepository) FindNearbyStations(ctx context.Context, lat, lng, radiusMeters float64) ([]models.Station, error) {
	const q = `
		SELECT id, official_name, display_name, aliases, latitude, longitude, zone,
		       COALESCE(description, ''), verification_status,
		       (6371000 * acos(
		           least(1.0, greatest(-1.0,
		               cos(radians($1)) * cos(radians(latitude)) * cos(radians(longitude) - radians($2)) +
		               sin(radians($1)) * sin(radians(latitude))
		           ))
		       )) AS distance_m
		FROM stations
		WHERE (6371000 * acos(
		           least(1.0, greatest(-1.0,
		               cos(radians($1)) * cos(radians(latitude)) * cos(radians(longitude) - radians($2)) +
		               sin(radians($1)) * sin(radians(latitude))
		           ))
		       )) <= $3
		ORDER BY distance_m
		LIMIT 20`

	rows, err := r.pool.Query(ctx, q, lat, lng, radiusMeters)
	if err != nil {
		return nil, fmt.Errorf("finding nearby stations: %w", err)
	}
	defer rows.Close()

	var stations []models.Station
	for rows.Next() {
		var s models.Station
		var distance float64
		if err := rows.Scan(
			&s.ID, &s.OfficialName, &s.DisplayName, &s.Aliases,
			&s.Latitude, &s.Longitude, &s.Zone, &s.Description, &s.VerificationStatus,
			&distance,
		); err != nil {
			return nil, fmt.Errorf("scanning nearby station: %w", err)
		}
		stations = append(stations, s)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterating nearby stations: %w", err)
	}
	return stations, nil
}

// ListLines returns all metro lines ordered by line_code.
func (r *PgRepository) ListLines(ctx context.Context) ([]models.MetroLine, error) {
	const q = `
		SELECT id, line_name, line_code, official_color, status
		FROM metro_lines
		ORDER BY line_code`
	rows, err := r.pool.Query(ctx, q)
	if err != nil {
		return nil, fmt.Errorf("listing metro lines: %w", err)
	}
	defer rows.Close()

	var lines []models.MetroLine
	for rows.Next() {
		var l models.MetroLine
		if err := rows.Scan(&l.ID, &l.LineName, &l.LineCode, &l.OfficialColor, &l.Status); err != nil {
			return nil, fmt.Errorf("scanning metro line: %w", err)
		}
		lines = append(lines, l)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterating metro lines: %w", err)
	}
	return lines, nil
}

// GetStationByID returns a single station by its UUID.
func (r *PgRepository) GetStationByID(ctx context.Context, id string) (*models.Station, error) {
	const q = `
		SELECT id, official_name, display_name, aliases, latitude, longitude, zone,
		       COALESCE(description, ''), verification_status
		FROM stations WHERE id = $1`

	s := &models.Station{}
	err := r.pool.QueryRow(ctx, q, id).Scan(
		&s.ID, &s.OfficialName, &s.DisplayName, &s.Aliases,
		&s.Latitude, &s.Longitude, &s.Zone, &s.Description, &s.VerificationStatus,
	)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("station not found")
		}
		return nil, fmt.Errorf("getting station: %w", err)
	}
	return s, nil
}

// GetStationLines returns all metro lines serving the given station.
func (r *PgRepository) GetStationLines(ctx context.Context, stationID string) ([]models.MetroLine, error) {
	const q = `
		SELECT ml.id, ml.line_name, ml.line_code, ml.official_color, ml.status
		FROM metro_lines ml
		JOIN station_line_nodes sln ON sln.line_id = ml.id
		WHERE sln.station_id = $1
		ORDER BY ml.line_name`

	rows, err := r.pool.Query(ctx, q, stationID)
	if err != nil {
		return nil, fmt.Errorf("getting station lines: %w", err)
	}
	defer rows.Close()

	var lines []models.MetroLine
	for rows.Next() {
		var l models.MetroLine
		if err := rows.Scan(&l.ID, &l.LineName, &l.LineCode, &l.OfficialColor, &l.Status); err != nil {
			return nil, fmt.Errorf("scanning metro line: %w", err)
		}
		lines = append(lines, l)
	}
	return lines, rows.Err()
}

// GetStationExits returns all exits for the given station.
func (r *PgRepository) GetStationExits(ctx context.Context, stationID string) ([]models.StationExit, error) {
	const q = `
		SELECT id, station_id, exit_identifier, latitude, longitude,
		       COALESCE(nearby_landmark,''), COALESCE(walking_notes,''),
		       accessibility_status, verification_status
		FROM station_exits WHERE station_id = $1
		ORDER BY exit_identifier`

	rows, err := r.pool.Query(ctx, q, stationID)
	if err != nil {
		return nil, fmt.Errorf("getting station exits: %w", err)
	}
	defer rows.Close()

	var exits []models.StationExit
	for rows.Next() {
		var e models.StationExit
		if err := rows.Scan(
			&e.ID, &e.StationID, &e.ExitIdentifier, &e.Latitude, &e.Longitude,
			&e.NearbyLandmark, &e.WalkingNotes, &e.AccessibilityStatus, &e.VerificationStatus,
		); err != nil {
			return nil, fmt.Errorf("scanning station exit: %w", err)
		}
		exits = append(exits, e)
	}
	return exits, rows.Err()
}

// GetStationFacilities returns all facilities at the given station.
func (r *PgRepository) GetStationFacilities(ctx context.Context, stationID string) ([]models.StationFacility, error) {
	const q = `
		SELECT id, station_id, facility_type, latitude, longitude,
		       COALESCE(description,''), operating_status, verification_status
		FROM station_facilities WHERE station_id = $1
		ORDER BY facility_type`

	rows, err := r.pool.Query(ctx, q, stationID)
	if err != nil {
		return nil, fmt.Errorf("getting station facilities: %w", err)
	}
	defer rows.Close()

	var facilities []models.StationFacility
	for rows.Next() {
		var f models.StationFacility
		if err := rows.Scan(
			&f.ID, &f.StationID, &f.FacilityType, &f.Latitude, &f.Longitude,
			&f.Description, &f.OperatingStatus, &f.VerificationStatus,
		); err != nil {
			return nil, fmt.Errorf("scanning station facility: %w", err)
		}
		facilities = append(facilities, f)
	}
	return facilities, rows.Err()
}

// scanStations is a helper to scan station rows.
func scanStations(rows pgx.Rows) ([]models.Station, error) {
	var stations []models.Station
	for rows.Next() {
		var s models.Station
		if err := rows.Scan(
			&s.ID, &s.OfficialName, &s.DisplayName, &s.Aliases,
			&s.Latitude, &s.Longitude, &s.Zone, &s.Description, &s.VerificationStatus,
		); err != nil {
			return nil, fmt.Errorf("scanning station: %w", err)
		}
		stations = append(stations, s)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterating stations: %w", err)
	}
	return stations, nil
}

// ListLines returns all metro lines ordered by line_code.
func (r *PgRepository) ListLines(ctx context.Context) ([]models.MetroLine, error) {
	const q = `
		SELECT id, line_name, line_code, official_color, status
		FROM metro_lines
		ORDER BY line_code`
	rows, err := r.pool.Query(ctx, q)
	if err != nil {
		return nil, fmt.Errorf("listing metro lines: %w", err)
	}
	defer rows.Close()

	var lines []models.MetroLine
	for rows.Next() {
		var l models.MetroLine
		if err := rows.Scan(&l.ID, &l.LineName, &l.LineCode, &l.OfficialColor, &l.Status); err != nil {
			return nil, fmt.Errorf("scanning metro line: %w", err)
		}
		lines = append(lines, l)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterating metro lines: %w", err)
	}
	return lines, nil
}
