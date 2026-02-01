#!/bin/bash
# MLflow + PostgreSQL Compatibility Test Runner
# Tests multiple versions and reports granular status

set -e

RESULTS_FILE="results.md"
LOG_FILE="/tmp/test_output.log"

# Header for results
cat > "$RESULTS_FILE" << 'EOF'
# MLflow + PostgreSQL Compatibility Results

| MLflow | Postgres | Server Boot | DB Setup (Tables) | Metadata Log | Result |
|--------|----------|-------------|-------------------|--------------|--------|
EOF

test_combo() {
    local mlflow=$1
    local pg=$2
    local needs_fix=$3  # "yes" or "no"
    
    docker compose down -v 2>/dev/null || true
    
    if [ "$needs_fix" == "yes" ]; then
        echo "(Applying MLFLOW_SERVER_ALLOWED_HOSTS fix for 3.x)"
        export MLFLOW_SERVER_ALLOWED_HOSTS="*"
        export MLFLOW_ALLOWED_HOSTS="*"
    else
        unset MLFLOW_SERVER_ALLOWED_HOSTS
        unset MLFLOW_ALLOWED_HOSTS
    fi
    echo "============================================"
    
    # Run Test
    # valid output should have "SUCCESS" from metadata_pusher
    MLFLOW_VERSION=$mlflow POSTGRES_VERSION=$pg docker compose up --abort-on-container-exit > "$LOG_FILE" 2>&1 || true
    
    
    # Analyze Logs
    local server_status="❌"
    local db_status="❌"
    local meta_status="❌"
    local final_result="❌ FAIL"
    
    # 1. Check Server Start (Support Gunicorn and FastAPI logs)
    if grep -q "Listening at" "$LOG_FILE" || grep -q "Starting gunicorn" "$LOG_FILE" || grep -q "Application startup complete" "$LOG_FILE"; then
        server_status="✅"
    fi
    
    # 2. Check DB Migration
    if grep -q "Running upgrade" "$LOG_FILE"; then
        db_status="✅"
    fi
    
    # 3. Check Metadata Verification (Python script)
    if grep -q "SUCCESS" "$LOG_FILE"; then
        meta_status="✅"
        final_result="✅ PASS"
    fi
    
    # Special case: If 3.x and we applied fix, mark as Config Required
    if [ "$needs_fix" == "yes" ] && [ "$final_result" == "✅ PASS" ]; then
        final_result="✅ PASS (w/ Fix)"
    fi
    
    # Write result to table
    echo "| $mlflow | $pg | $server_status | $db_status | $meta_status | $final_result |" >> "$RESULTS_FILE"
    echo "Result: $final_result"
    
    # Cleanup
    docker compose down -v 2>/dev/null || true
    sleep 2
}

# --- TEST MATRIX ---

# 1. Professor's Version (Safe)
test_combo "v2.20.2" "16" "no"
test_combo "v2.20.2" "17" "no"
test_combo "v2.20.2" "18" "no"

# 2. MLflow 3.0.0 (Major Release) - Needs Fix
test_combo "v3.0.0" "16" "yes"
test_combo "v3.0.0" "17" "yes"
test_combo "v3.0.0" "18" "yes"

# 3. Latest Version (3.9.0) - Needs Fix
test_combo "v3.9.0" "16" "yes"
test_combo "v3.9.0" "17" "yes"
test_combo "v3.9.0" "18" "yes"

echo ""
echo "============================================"
echo "ALL TESTS COMPLETE"
echo "============================================"
cat "$RESULTS_FILE"
