#!/bin/sh
# Install every module in claude-forge. Safe to re-run.
set -e
ROOT="$(cd "$(dirname "$0")" && pwd)"
for m in "$ROOT"/*/install.sh; do
  echo "== $(basename "$(dirname "$m")")"
  sh "$m"
done
