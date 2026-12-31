#!/usr/bin/env bash
# One-time setup for running Muse without Docker (macOS and Linux).
set -euo pipefail
cd "$(dirname "$0")/.."

PYTHON=""
for candidate in python3.12 python3.13 python3.14 python3; do
  if command -v "$candidate" >/dev/null 2>&1 &&
    "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 12))'; then
    PYTHON="$candidate"
    break
  fi
done
if [ -z "$PYTHON" ]; then
  echo "Muse needs Python 3.12 or newer: https://www.python.org/downloads/" >&2
  exit 1
fi
if ! command -v node >/dev/null 2>&1 ||
  ! node -e 'const [a, b] = process.versions.node.split(".").map(Number); process.exit(a > 22 || (a === 22 && b >= 6) ? 0 : 1)'; then
  echo "Muse needs Node.js 22.6 or newer: https://nodejs.org/" >&2
  exit 1
fi

echo "[1/3] Backend packages ($("$PYTHON" --version))"
[ -x backend/.venv/bin/python ] || "$PYTHON" -m venv backend/.venv
backend/.venv/bin/python -m pip install --quiet --disable-pip-version-check -r backend/requirements-dev.txt

echo "[2/3] Website packages"
(cd frontend && npm ci --no-audit --no-fund)

echo "[3/3] Settings"
if [ -f .env ]; then
  echo "Keeping your existing .env"
else
  cp .env.example .env
  echo "Created .env. Muse runs without keys; add Spotify keys there for real playlists."
fi

echo
echo "Done. Start Muse with:  bash scripts/run.sh"
