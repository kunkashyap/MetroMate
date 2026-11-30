-- Enable PostGIS and UUID extensions on startup
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE metromate TO metromate;
