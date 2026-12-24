#!/bin/sh
# bootstrap.sh — one-shot VPS bootstrap (curl | bash entrypoint).
#
# Usage on a fresh VPS (as root):
#   REPO_URL=https://github.com/<owner>/<repo>.git \
#     sh -c "$(curl -fsSL https://raw.githubusercontent.com/<owner>/<repo>/main/deploy/bootstrap.sh)"
#
# Installs git + curl, clones the repo to /opt/my-hub, hands off to setup.sh.

set -eu

REPO_URL="${REPO_URL:-}"
DEST="/opt/my-hub"

if [ -z "$REPO_URL" ]; then
    echo "[bootstrap] REPO_URL is not set — export it first:" >&2
    echo "  REPO_URL=https://github.com/<owner>/<repo>.git" >&2
    exit 1
fi

echo "[bootstrap] installing prerequisites (git, curl)"
if ! command -v git >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git curl
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y git curl
    elif command -v yum >/dev/null 2>&1; then
        yum install -y git curl
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache git curl
    else
        echo "[bootstrap] no known package manager — install git + curl manually" >&2
        exit 1
    fi
fi

echo "[bootstrap] cloning repo -> $DEST"
mkdir -p /opt
if [ -d "$DEST/.git" ]; then
    git -C "$DEST" pull --ff-only
else
    rm -rf "$DEST"
    git clone "$REPO_URL" "$DEST"
fi

echo "[bootstrap] handing off to setup.sh"
exec sh "$DEST/deploy/setup.sh"
