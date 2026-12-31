#!/usr/bin/env bash
# Run Muse on this computer, without Docker.
#   bash scripts/run.sh           the real app: website and API on http://127.0.0.1:8000
#   bash scripts/run.sh --demo    the website alone, with sample data and no backend
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -x backend/.venv/bin/python ] || [ ! -d frontend/node_modules ]; then
  echo "Run this first:  bash scripts/setup.sh" >&2
  exit 1
fi

if [ "${1:-}" = "--demo" ]; then
  echo "Muse with sample data:  http://localhost:5173/app/   (Ctrl+C stops it)"
  cd frontend
  exec npm run dev:demo
fi

PORT="${PORT:-8000}"
if ! backend/.venv/bin/python - "$PORT" <<'PY'
import socket, sys
with socket.socket() as s:
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        s.bind(("127.0.0.1", int(sys.argv[1])))
    except OSError:
        sys.exit(1)
PY
then
  echo "Port $PORT is in use. Stop the other app, or run:  PORT=8001 bash scripts/run.sh" >&2
  echo "(Spotify login only works on the port in SPOTIFY_REDIRECT_URI.)" >&2
  exit 1
fi

echo "Building the website..."
(cd frontend && npm run build >/dev/null)

echo "Muse:      http://127.0.0.1:$PORT/app/"
echo "API docs:  http://127.0.0.1:$PORT/docs"
echo "Ctrl+C stops it."
cd backend
# The built website is served by the backend; after a Spotify login, land on it
export FRONTEND_DIST="../frontend/dist" POST_LOGIN_REDIRECT="/app/"
exec .venv/bin/python -m uvicorn app.main:app --host 127.0.0.1 --port "$PORT"
