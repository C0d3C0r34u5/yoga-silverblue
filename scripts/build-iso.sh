#!/usr/bin/env bash
# Build an interactive Anaconda installer ISO from the published (or given) image.
# Must run as root (rootful podman / bootc-image-builder), e.g.:
#   sudo ./scripts/build-iso.sh
#   IMAGE_REF=ghcr.io/c0d3c0r34u5/yoga-silverblue:45 OUT=build/iso sudo -E ./scripts/build-iso.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_REF="${1:-${IMAGE_REF:-ghcr.io/c0d3c0r34u5/yoga-silverblue:45}}"
OUT="${OUT:-$ROOT/build/iso-interactive}"
CONFIG="$ROOT/files/iso-config.toml"
BUILDER="${BOOTC_IMAGE_BUILDER:-quay.io/centos-bootc/bootc-image-builder:latest}"
CHOWN_SPEC="${CHOWN:-${SUDO_UID:-$(id -u)}:${SUDO_GID:-$(id -g)}}"

if [ "${EUID}" -ne 0 ]; then
  echo "error: rootful podman is required for bootc-image-builder. Run with sudo or pkexec." >&2
  exit 1
fi

if [ ! -f "$CONFIG" ]; then
  echo "error: missing $CONFIG" >&2
  exit 1
fi

mkdir -p "$OUT"
rm -rf "${OUT:?}"/*

echo "Pulling image $IMAGE_REF ..."
podman pull "$IMAGE_REF"

echo "Building interactive anaconda-iso into $OUT ..."
rc=0
podman run --rm --privileged \
  --security-opt label=type:unconfined_t \
  --security-opt seccomp=unconfined \
  --security-opt apparmor=unconfined \
  --network host \
  -v "$CONFIG:/config.toml:ro" \
  -v "$OUT:/output:Z" \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  "$BUILDER" build "$IMAGE_REF" \
    --type anaconda-iso \
    --rootfs btrfs \
    --output /output \
    --chown "$CHOWN_SPEC" || rc=$?

if [ "$rc" -ne 0 ]; then
  if [ -f "$OUT/bootiso/install.iso" ]; then
    echo "warning: podman exited $rc during container cleanup, but install.iso was produced; continuing." >&2
  else
    echo "error: podman run failed with exit code $rc and no ISO was produced." >&2
    exit "$rc"
  fi
fi

chown -R "$CHOWN_SPEC" "$OUT" 2>/dev/null || true
ls -lh "$OUT/bootiso/install.iso"
