#!/usr/bin/env bash
set -euo pipefail

# Optional helper: link prebuilt Mathlib v4.36.0 packages from a local cache directory
# (e.g. MATHLIB_PACKAGES_DIR=/path/to/.lake/packages ./scripts/link-packages.sh).
# On a fresh machine without a local cache, simply run `lake exe cache get && lake build`.
PACKAGES_DIR="${MATHLIB_PACKAGES_DIR:-}"
LEAN_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [ -z "$PACKAGES_DIR" ] || [ ! -d "$PACKAGES_DIR" ]; then
  echo "Usage: MATHLIB_PACKAGES_DIR=/path/to/.lake/packages $0" >&2
  echo "Or run 'lake exe cache get && lake build' directly in $LEAN_DIR." >&2
  exit 1
fi

mkdir -p "$LEAN_DIR/.lake/packages"
for d in "$PACKAGES_DIR"/*; do
  [ -e "$d" ] || continue
  ln -sfn "$d" "$LEAN_DIR/.lake/packages/$(basename "$d")"
done
echo "Linked prebuilt Lean packages from $PACKAGES_DIR into $LEAN_DIR/.lake/packages"
