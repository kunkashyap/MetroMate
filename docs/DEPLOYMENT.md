# MetroMate — Production Deployment Guide

This guide covers deploying the MetroMate backend on Render, the PostgreSQL database on Supabase/Neon, and building the Android release APK/bundle.

---

## 1. Database Deployment (Supabase / Managed PostgreSQL)

1. Create a PostgreSQL 15+ database instance.
2. In the SQL Editor, enable PostGIS and UUID extensions:
   ```sql
   CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
   CREATE EXTENSION IF NOT EXISTS "postgis";
   ```
3. Copy the database connection URL (e.g. `postgres://user:password@host:5432/postgres?sslmode=require`).
4. Apply the goose migrations:
   ```bash
   cd services/api
   go install github.com/pressly/goose/v3/cmd/goose@latest
   goose -dir migrations postgres "$DATABASE_URL" up
   ```

---

## 2. Golang Backend Deployment on Render

1. Create a new **Web Service** on Render connected to this repository.
2. Configure settings:
   - **Root Directory:** `services/api`
   - **Runtime:** `Go` (or `Docker` using `services/api/Dockerfile`)
   - **Build Command:** `go build -o server ./cmd/server`
   - **Start Command:** `./server`
3. Add Environment Variables:
   - `APP_ENV`: `production`
   - `API_PORT`: `8080`
   - `DATABASE_URL`: `postgres://...` (your Supabase URL)
   - `JWT_SECRET`: Random 32+ character secret
   - `JWT_ACCESS_TTL`: `15m`
   - `JWT_REFRESH_TTL`: `168h`
   - `ALLOWED_ORIGINS`: `*` (or your app domain)
   - `AI_SERVICE_URL`: URL of your deployed AI service (optional)
4. Health Check Path: `/health`

---

## 3. Python AI Assistant Deployment

1. Create a new **Web Service** on Render or Railway.
2. Configure settings:
   - **Root Directory:** `services/ai`
   - **Runtime:** `Python 3.11+` or `Docker`
   - **Build Command:** `pip install -r requirements.txt`
   - **Start Command:** `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
3. Environment Variables:
   - `AI_API_KEY`: Gemini API key
   - `AI_BACKEND_URL`: URL of the deployed Go API (e.g. `https://metromate-api.onrender.com`)
   - `AI_PROVIDER`: `gemini`
   - `AI_MODEL`: `gemini-2.0-flash-exp`

---

## 4. Mobile Application: Android Build

### Development / Staging Build
```bash
cd apps/mobile
flutter build apk --debug --dart-define=BASE_URL=https://your-api.onrender.com/api/v1
```

### Production Release APK
```bash
cd apps/mobile
flutter build apk --release --dart-define=BASE_URL=https://your-api.onrender.com/api/v1
```
Output: `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`

### Production Android App Bundle (Google Play Store)
```bash
cd apps/mobile
flutter build appbundle --release --dart-define=BASE_URL=https://your-api.onrender.com/api/v1
```
Output: `apps/mobile/build/app/outputs/bundle/release/app-release.aab`
