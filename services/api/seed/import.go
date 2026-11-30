package main

import (
	"context"
	"encoding/csv"
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/joho/godotenv"
)

// StationRecord maps to station CSV data
type StationRecord struct {
	OfficialName       string
	DisplayName        string
	Latitude           float64
	Longitude          float64
	Zone               int
	VerificationStatus string
}

func main() {
	_ = godotenv.Load()

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		log.Fatal("DATABASE_URL environment variable is required")
	}

	csvPath := "data/metro/pilot_stations.csv"
	if len(os.Args) > 1 {
		csvPath = os.Args[1]
	}

	file, err := os.Open(csvPath)
	if err != nil {
		log.Fatalf("failed to open CSV file %s: %v", csvPath, err)
	}
	defer file.Close()

	reader := csv.NewReader(file)
	records, err := reader.ReadAll()
	if err != nil {
		log.Fatalf("failed to read CSV content: %v", err)
	}

	ctx := context.Background()
	pool, err := pgxpool.New(ctx, dbURL)
	if err != nil {
		log.Fatalf("database connection failed: %v", err)
	}
	defer pool.Close()

	fmt.Printf("Starting import of %d station records...\n", len(records)-1)

	imported := 0
	skipped := 0

	for i, row := range records {
		if i == 0 {
			continue // skip header
		}

		if len(row) < 5 {
			fmt.Printf("Row %d: skipped (insufficient columns)\n", i)
			skipped++
			continue
		}

		officialName := strings.TrimSpace(row[1])
		displayName := strings.TrimSpace(row[2])
		lat, errLat := strconv.ParseFloat(strings.TrimSpace(row[3]), 64)
		lng, errLng := strconv.ParseFloat(strings.TrimSpace(row[4]), 64)
		zone := 1
		if len(row) > 5 {
			if z, errZ := strconv.Atoi(strings.TrimSpace(row[5])); errZ == nil {
				zone = z
			}
		}

		status := "demo"
		if len(row) > 6 {
			status = strings.TrimSpace(row[6])
		}

		if errLat != nil || errLng != nil || lat < -90 || lat > 90 || lng < -180 || lng > 180 {
			fmt.Printf("Row %d (%s): invalid coordinates (%f, %f)\n", i, officialName, lat, lng)
			skipped++
			continue
		}

		const insertQ = `
			INSERT INTO stations (official_name, display_name, latitude, longitude, zone, verification_status)
			VALUES ($1, $2, $3, $4, $5, $6)
			ON CONFLICT (official_name) DO UPDATE
			SET display_name = EXCLUDED.display_name,
			    latitude = EXCLUDED.latitude,
			    longitude = EXCLUDED.longitude,
			    zone = EXCLUDED.zone`

		_, err = pool.Exec(ctx, insertQ, officialName, displayName, lat, lng, zone, status)
		if err != nil {
			fmt.Printf("Row %d (%s): database insert failed: %v\n", i, officialName, err)
			skipped++
			continue
		}

		imported++
	}

	fmt.Printf("Import completed: %d imported, %d skipped.\n", imported, skipped)
}
