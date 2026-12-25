#!/bin/sh
# setup.sh — idempotent VPS setup for the Hub stack.
# Run from deploy/ (bootstrap.sh does this automatically).
#
# Steps: 1GB swap if none -> Docker -> ufw 80/443 -> dirs ->
#        seed ./site from gh-pages -> interactive .env -> compose up.

set -eu
cd "$(dirname "$0")"

echo "[setup] workdir: $(pwd)"

# --- 1. swapfile (1G) if the box has none -------------------------------
if ! swapon --show 2>/dev/null | grep -q .; then
    if [ "$(df -m / | awk 'NR==2{print $4}')" -ge 1024 ]; then
        echo "[setup] creating 1G swapfile"
        fallocate -l 1G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=1024
        chmod 600 /swapfile
        mkswap /swapfile
        swapon /swapfile
        grep -q '/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
    else
        echo "[setup] not enough disk for swapfile — skipped"
    fi
else
    echo "[setup] swap already active — skipped"
fi

# --- 2. Docker -----------------------------------------------------------
if ! command -v docker >/dev/null 2>&1; then
    echo "[setup] installing Docker"
    curl -fsSL https://get.docker.com | sh
else
    echo "[setup] Docker present — skipped"
fi

# --- 3. firewall: allow 80/443 ------------------------------------------
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q 'Status: active'; then
    ufw allow 80/tcp
    ufw allow 443/tcp
    echo "[setup] ufw rules applied"
fi

# --- 4. directories ------------------------------------------------------
mkdir -p /opt/my-hub/uploads/public /opt/my-hub/filebrowser
# filebrowser may run unprivileged (or under rootless docker): make sure
# its database dir and the upload root are writable by the container user.
chmod 777 /opt/my-hub/uploads /opt/my-hub/filebrowser 2>/dev/null || true
echo "[setup] /opt/my-hub/{uploads/public,filebrowser} ready"

# --- 5. seed site from gh-pages (git-sync maintains it afterwards) ------
if [ ! -f site/index.html ] && [ -n "${REPO_URL:-}" ]; then
    echo "[setup] seeding ./site from gh-pages"
    rm -rf site
    if ! git clone --depth 1 --branch gh-pages "$REPO_URL" site; then
        echo "[setup] WARN: gh-pages seed failed (network?) — git-sync will retry once .env sets REPO_URL"
    fi
fi

# --- 6. interactive .env -------------------------------------------------
if [ ! -f .env ]; then
    echo "[setup] generating .env"
    printf 'Domain (DNS must point here) [localhost]: '
    read -r DOMAIN
    DOMAIN=${DOMAIN:-localhost}
    printf 'Obsidian vault path on this host (empty = no vault): '
    read -r VAULT_PATH
    printf 'Vault/downloads user [owner]: '
    read -r VUSER
    VUSER=${VUSER:-owner}
    printf 'Repo URL for git-sync (empty = manual site updates): '
    read -r RREPO
    printf 'Strong password for Basic Auth: '
    stty -echo 2>/dev/null || true
    read -r VPASS
    stty echo 2>/dev/null || true
    HASH=$(docker run --rm caddy:2-alpine caddy hash-password --plaintext "$VPASS")
    # Compose interpolates $ in .env values — store the bcrypt hash with
    # every $ doubled ($$) so it survives intact and Caddy gets $2b$12$...
    HASH_ESC=$(printf '%s' "$HASH" | sed 's/$/$$/g')
    cat > .env <<EOF
DOMAIN=$DOMAIN
OBSIDIAN_VAULT_PATH=$VAULT_PATH
VAULT_USER=$VUSER
VAULT_PASSWORD_HASH=$HASH_ESC
REPO_URL=$RREPO
EOF
    chmod 600 .env
    echo "[setup] .env written (password stored as bcrypt hash only)"
else
    echo "[setup] .env exists — kept as-is"
fi

# --- 7. up ---------------------------------------------------------------
docker compose up -d --build
echo "[setup] done:"
echo "  site    -> https://$DOMAIN/          (gh-pages via git-sync)"
echo "  vault   -> https://$DOMAIN/vault/    (Basic Auth)"
echo "  files   -> https://$DOMAIN/files/    (filebrowser, Basic Auth)"
echo "  models  -> https://$DOMAIN/dl/       (public browse + JSON)"
docker compose logs -f --tail=20
