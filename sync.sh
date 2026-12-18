#!/usr/bin/env bash
# Pull the latest configs and re-link anything new.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
git -C "$REPO" pull --ff-only
"$REPO/install.sh" --links-only
