#!/usr/bin/env bash
# Run only on an isolated Docker host: upstream uses explicit shared network/volume names.
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEST="${EVIDENCE_DIR:-$SCRIPT_DIR/evidence}"
mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"
docker version > "$DEST/docker-version.txt"
docker compose version >> "$DEST/docker-version.txt"
TMP="$(mktemp -d)"
git clone --branch v1.0.0-course-final --single-branch https://github.com/vstu-sii/proekt-planirovschik-pitaniya-dna6.git "$TMP/project" > "$DEST/clone.log" 2>&1
cd "$TMP/project"
EXPECTED=4f087c6ce9eef6665ab20b844cf168c0cdd1391f
ACTUAL="$(git rev-parse HEAD)"
printf '%s\n' "$ACTUAL" > "$DEST/commit.txt"
test "$ACTUAL" = "$EXPECTED"
cp .env.example .env
cleanup() {
  status=$?
  trap - EXIT
  docker compose -f compose.dev.yml ps -a > "$DEST/compose-ps.txt" 2>&1 || true
  docker compose -f compose.dev.yml logs --no-color --tail 100 backend migrate > "$DEST/service.log" 2>&1 || true
  docker compose -f compose.dev.yml down > "$DEST/down.log" 2>&1 || true
  printf '%s\n' "$status" > "$DEST/exit-code.txt"
  exit "$status"
}
trap cleanup EXIT
docker compose -f compose.dev.yml config --quiet > "$DEST/config.log" 2>&1
START="$(date +%s)"
docker compose -f compose.dev.yml up -d --build --wait 2>&1 | tee "$DEST/build.log"
UP_END="$(date +%s)"
python3 "$SCRIPT_DIR/smoke.py" "$DEST" "$ACTUAL" "$START" "$UP_END"
