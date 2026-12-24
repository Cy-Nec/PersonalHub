#!/bin/sh
# quartz-builder: builds an existing Obsidian vault (read-only mount) into /out
# and rebuilds on change with near-zero idle CPU.
#
# If the vault is NOT configured (missing/empty mount), it writes a friendly
# setup page to the shared output so /vault/ shows instructions instead of 404,
# then keeps watching until a vault appears — and builds it automatically.

set -eu

VAULT="${OBSIDIAN_VAULT_PATH:-/vault}"
OUT="/out"
WORK="/build"
STAMP="/tmp/.quartz-lastbuild"
SETUP_PAGE="$OUT/site/vault-setup.html"
PLACEHOLDER="$OUT/site/index.html"

# Dirs never copied into the build working copy (editor state + trash).
EXCLUDES="--exclude=.obsidian --exclude=.trash --exclude=Templates --exclude=Trash --exclude=.git --exclude=node_modules"

echo "[quartz-builder] vault=$VAULT out=$OUT"

# A vault counts as "present" only if the mount exists and has at least one file.
vault_present() {
    [ -d "$VAULT" ] || return 1
    find "$VAULT" -type f -print -quit 2>/dev/null | grep -q . || return 1
    return 0
}

# Friendly "vault not configured" page (matches the site's dark theme).
# Always written (Caddy try_files fallback for missing vault files);
# also used as index.html while no vault is configured.
write_setup_page() {
    mkdir -p "$OUT/site"
    cat > "$SETUP_PAGE" <<'EOF'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Vault — not configured</title>
<style>
  body { background:#121417; color:#8b949e; font-family:ui-monospace,monospace;
         display:flex; align-items:center; justify-content:center; min-height:100vh; }
  .card { border:1px solid #2a2f3a; background:#1b1e24; border-radius:12px;
          padding:2rem; max-width:34rem; }
  h1 { color:#f3f4f6; font-size:1.1rem; }
  code { color:#38bdf8; }
  .accent { color:#3b82f6; }
</style>
</head>
<body>
<div class="card">
  <h1 class="accent">$ vault --status</h1>
  <h1>No Obsidian vault is configured yet.</h1>
  <p>To enable it, on the server:</p>
  <p>
    1. Set <code>OBSIDIAN_VAULT_PATH=/path/to/your/vault</code> in <code>.env</code><br>
    2. Make sure that folder exists and contains your notes<br>
    3. Run <code>docker compose up -d</code><br>
    4. This page will be replaced by your built vault automatically.
  </p>
  <p>The vault mount is <b>read-only</b> — your notes are never modified.</p>
</div>
</body>
</html>
EOF
    echo "[quartz-builder] wrote vault setup page -> $SETUP_PAGE"
}

# Quartz needs a writable working copy; the source mount stays read-only.
# Excludes (.obsidian, Templates, Trash, .trash) are applied at copy time so
# they never reach the build even if the vault config doesn't list them.
prepare() {
    rm -rf "$WORK"
    mkdir -p "$WORK"
    # shellcheck disable=SC2086
    tar cf - $EXCLUDES -C "$VAULT" . | tar xf - -C "$WORK"
}

build() {
    prepare
    cd "$WORK"
    if [ ! -f quartz.config.yaml ] && [ ! -f quartz.config.ts ] && [ ! -f quartz.config.json ]; then
        echo "[quartz-builder] no quartz config — generating defaults (assets + ignorePatterns)"
        cat > quartz.config.yaml <<'EOF'
assets:
  enableCopy: true
ignorePatterns:
  - .obsidian
  - .trash
  - Templates
  - Trash
  - .git
  - node_modules
EOF
    fi
    npx --yes quartz@4 build --output "$OUT/site" || {
        echo "[quartz-builder] build FAILED — will retry on next change"; return 0;
    }
    touch "$STAMP"
    echo "[quartz-builder] build OK $(date -u +%FT%TZ)"
}

# --- Startup ---
write_setup_page               # always present: Caddy's try_files fallback target
if vault_present; then
    build                      # real vault: build immediately (overwrites index.html)
else
    cp "$SETUP_PAGE" "$PLACEHOLDER"   # unconfigured: /vault/ shows setup page
fi

# --- Watch loop: cheap background rebuild check every 15 minutes ---
while true; do
    sleep 900
    if vault_present; then
        if [ ! -f "$STAMP" ] || find "$VAULT" -newer "$STAMP" -type f \
            ! -path '*/.obsidian/*' ! -path '*/.trash/*' ! -path '*/Templates/*' ! -path '*/Trash/*' \
            2>/dev/null | grep -q .; then
            echo "[quartz-builder] vault changed — rebuilding"
            build
        fi
    fi
done
