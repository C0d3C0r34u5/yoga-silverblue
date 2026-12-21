#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="${IMAGE:-localhost/yoga-silverblue:dev}"
PYTHON="${PYTHON:-python3}"

"$PYTHON" "$ROOT/scripts/render_containerfile.py" \
  --overlay "$ROOT/overlay.yaml" \
  --output "$ROOT/build/Containerfile"

exec podman build -t "$IMAGE" -f "$ROOT/build/Containerfile" "$ROOT" "$@"
