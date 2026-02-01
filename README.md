# MLflow + PostgreSQL Compatibility Tests

Quick test suite to verify MLflow works with different PostgreSQL versions.

## What This Tests

For each MLflow + Postgres version combination, the test verifies three critical aspects:

1. **Server Boot**: Does the MLflow tracking server start successfully?
   - Checks for "Listening at..." or "Application startup complete" in logs

2. **DB Setup (Tables)**: Does MLflow create its database schema?
   - Verifies Alembic migrations run successfully
   - Confirms all required tables are created in Postgres

3. **Metadata Log**: Are metadata (params/metrics) actually stored in Postgres?
   - Spawns a container that logs parameters and metrics via MLflow API
   - This is the actual connection test - proves end-to-end functionality
   - Queries Postgres directly to verify data was persisted in the database

If all three checks pass, the combination is fully compatible.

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
