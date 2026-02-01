# MLflow + PostgreSQL Compatibility Tests

Quick test suite to verify MLflow works with different PostgreSQL versions.

## What This Tests

- Server startup
- Database table creation (Alembic migrations)
- Metadata logging (params/metrics via Python client)
- Data persistence (verifies entries in Postgres)

## Versions Tested

- MLflow: 2.20.2, 3.0.0, 3.9.0
- PostgreSQL: 16, 17, 18

## How to Run

```bash
chmod +x run_tests.sh
./run_tests.sh
```

Results are saved to `results.md`.

## MLflow 3.x Fix

MLflow 3.x has a security feature that blocks internal Docker connections by default. You'll see a `403 Forbidden - Invalid Host header` error without this fix.

**Solution:** Add this to your MLflow service in `docker-compose.yml`:

```yaml
environment:
  MLFLOW_SERVER_ALLOWED_HOSTS: "*"
```

This tells MLflow to accept requests from Docker's internal network.

## Quick Manual Test

```bash
# Start services (latest versions)
MLFLOW_VERSION=v3.9.0 POSTGRES_VERSION=18 docker compose up -d

# Check if it worked
docker exec pg_test psql -U mlflow -d mlflow -c "SELECT * FROM experiments;"

# Cleanup
docker compose down -v
```
