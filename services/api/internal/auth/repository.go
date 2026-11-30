package auth

import (
	"context"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/metromate/api/internal/models"
)

// Repository defines the data access interface for auth operations.
type Repository interface {
	CreateUser(ctx context.Context, name, email, passwordHash string) (*models.User, error)
	GetUserByEmail(ctx context.Context, email string) (*models.User, error)
	GetUserByID(ctx context.Context, id string) (*models.User, error)
	UpdateUser(ctx context.Context, id, name string) (*models.User, error)
	SaveRefreshToken(ctx context.Context, userID, token string, expiresAt time.Time) error
	InvalidateRefreshToken(ctx context.Context, token string) error
	GetRefreshToken(ctx context.Context, token string) (*models.RefreshToken, error)
}

// PgRepository is the PostgreSQL implementation of Repository.
type PgRepository struct {
	pool *pgxpool.Pool
}

// NewPgRepository creates a new PgRepository.
func NewPgRepository(pool *pgxpool.Pool) *PgRepository {
	return &PgRepository{pool: pool}
}

// CreateUser inserts a new user and returns the created record.
func (r *PgRepository) CreateUser(ctx context.Context, name, email, passwordHash string) (*models.User, error) {
	id := uuid.New().String()
	now := time.Now().UTC()
	const q = `
		INSERT INTO users (id, name, email, password_hash, role, created_at, updated_at)
		VALUES ($1, $2, $3, $4, 'user', $5, $6)
		RETURNING id, name, email, role, created_at, updated_at`

	u := &models.User{}
	err := r.pool.QueryRow(ctx, q, id, name, email, passwordHash, now, now).
		Scan(&u.ID, &u.Name, &u.Email, &u.Role, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		return nil, fmt.Errorf("creating user: %w", err)
	}
	return u, nil
}

// GetUserByEmail fetches a user by email including password hash.
func (r *PgRepository) GetUserByEmail(ctx context.Context, email string) (*models.User, error) {
	const q = `
		SELECT id, name, email, password_hash, role, created_at, updated_at
		FROM users WHERE email = $1`

	u := &models.User{}
	err := r.pool.QueryRow(ctx, q, email).
		Scan(&u.ID, &u.Name, &u.Email, &u.PasswordHash, &u.Role, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("user not found")
		}
		return nil, fmt.Errorf("getting user by email: %w", err)
	}
	return u, nil
}

// GetUserByID fetches a user by their UUID.
func (r *PgRepository) GetUserByID(ctx context.Context, id string) (*models.User, error) {
	const q = `
		SELECT id, name, email, role, created_at, updated_at
		FROM users WHERE id = $1`

	u := &models.User{}
	err := r.pool.QueryRow(ctx, q, id).
		Scan(&u.ID, &u.Name, &u.Email, &u.Role, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("user not found")
		}
		return nil, fmt.Errorf("getting user by id: %w", err)
	}
	return u, nil
}

// UpdateUser updates the user's display name.
func (r *PgRepository) UpdateUser(ctx context.Context, id, name string) (*models.User, error) {
	const q = `
		UPDATE users SET name = $2, updated_at = now()
		WHERE id = $1
		RETURNING id, name, email, role, created_at, updated_at`

	u := &models.User{}
	err := r.pool.QueryRow(ctx, q, id, name).
		Scan(&u.ID, &u.Name, &u.Email, &u.Role, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("user not found")
		}
		return nil, fmt.Errorf("updating user: %w", err)
	}
	return u, nil
}

// SaveRefreshToken stores a refresh token for a user.
func (r *PgRepository) SaveRefreshToken(ctx context.Context, userID, token string, expiresAt time.Time) error {
	id := uuid.New().String()
	const q = `
		INSERT INTO refresh_tokens (id, user_id, token, expires_at, created_at)
		VALUES ($1, $2, $3, $4, now())`
	_, err := r.pool.Exec(ctx, q, id, userID, token, expiresAt)
	if err != nil {
		return fmt.Errorf("saving refresh token: %w", err)
	}
	return nil
}

// InvalidateRefreshToken deletes a refresh token from the store.
func (r *PgRepository) InvalidateRefreshToken(ctx context.Context, token string) error {
	const q = `DELETE FROM refresh_tokens WHERE token = $1`
	_, err := r.pool.Exec(ctx, q, token)
	if err != nil {
		return fmt.Errorf("invalidating refresh token: %w", err)
	}
	return nil
}

// GetRefreshToken retrieves a refresh token record by token string.
func (r *PgRepository) GetRefreshToken(ctx context.Context, token string) (*models.RefreshToken, error) {
	const q = `
		SELECT id, user_id, token, expires_at, created_at
		FROM refresh_tokens WHERE token = $1`

	rt := &models.RefreshToken{}
	err := r.pool.QueryRow(ctx, q, token).
		Scan(&rt.ID, &rt.UserID, &rt.Token, &rt.ExpiresAt, &rt.CreatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, fmt.Errorf("refresh token not found")
		}
		return nil, fmt.Errorf("getting refresh token: %w", err)
	}
	return rt, nil
}
