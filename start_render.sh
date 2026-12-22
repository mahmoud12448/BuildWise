#!/usr/bin/env bash
set -e

echo "Starting BuildWise agents..."

bash buildwise_agents_split/agents_split/run_all.sh &

echo "Waiting for agents..."
sleep 20

echo "Starting Backend..."

exec python -m uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}