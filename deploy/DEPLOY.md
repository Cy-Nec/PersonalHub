# DEPLOY.md — Hub + Vault stack on any VPS

One box runs four services via Docker Compose (`deploy/`):

| Service | Image | Role |
| --- | --- | --- |
| `caddy` | `caddy:2-alpine` | reverse proxy: site, `/vault/`, `/dl/`, `/files/`, auth |
| `quartz-builder` | local build | Obsidian vault → static site, rebuild every 15 min |
| `filebrowser` | `filebrowser/filebrowser:v2` | upload API at `/files/` (no auth of its own) |
| `git-sync` | `alpine/git` | pulls `gh-pages` branch → `./site` every 10 min |

## Routes (Caddyfile)

| Path | Served by | Auth |
| --- | --- | --- |
| `/` | Astro static build (`./site`, kept current by git-sync) | public |
| `/vault/*` | Quartz build (named volume `vault-site`) | Basic Auth |
| `/dl/*` | `/opt/my-hub/uploads/public` — HTML browse + JSON via `Accept: application/json` | public |
| `/files/*` | filebrowser API (`FB_BASEURL=/files`) | Basic Auth (same creds as vault) |
| `/auth-check` | `200` probe used by the site's owner panel | Basic Auth (same creds) |

All Basic Auth routes share one `VAULT_USER` / `VAULT_PASSWORD_HASH` pair, so
one browser login covers vault + uploads + owner panel.

## 1. One-shot bootstrap (fresh VPS, as root)

```bash
REPO_URL=https://github.com/<owner>/<repo>.git \
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/<owner>/<repo>/main/deploy/bootstrap.sh)"
```

`bootstrap.sh` installs git + curl, clones the repo to `/opt/my-hub`, then runs
`setup.sh`, which:

1. adds a 1 GB swapfile if the box has none,
2. installs Docker (via `get.docker.com`) if missing,
3. opens 80/443 in `ufw` (if active),
4. creates `/opt/my-hub/uploads/public` + `/opt/my-hub/filebrowser`,
5. seeds `deploy/site` from the `gh-pages` branch (if `REPO_URL` set),
6. interactively writes `deploy/.env` (domain, vault path, user, repo,
   password → stored as a bcrypt hash via `caddy hash-password`),
7. `docker compose up -d --build`.

DNS: point an A/AAAA record for `DOMAIN` at the VPS before step 7, or Caddy
will fail to obtain TLS certs.

## 2. Site updates

Push to `main` → GitHub Actions (`.github/workflows/build.yml`) builds with
Node 20 and publishes `dist/` to `gh-pages` → `git-sync` pulls it into
`./site` within 10 minutes. No manual uploads needed.

Manual alternative (no `REPO_URL`): build locally (`npm ci && npm run build`)
and copy `dist/` into `deploy/site/` on the VPS.

## 3. Obsidian vault

Set `OBSIDIAN_VAULT_PATH` in `.env` to a folder synced to the VPS (syncthing /
rsync / git). The builder mounts it **read-only** and never modifies it.
`.obsidian`, `Templates`, `Trash`, `.trash` are excluded from builds;
non-MD attachments are copied via generated Quartz assets config.
Rebuild check runs every 15 minutes (`sleep 900` loop).

No vault configured → `/vault/` serves a dark-theme "vault not configured"
page (Caddy `try_files` fallback); the moment a vault appears it builds
automatically.

## 4. Owner panel & uploads

On the site, click **🔒 owner** in the header:

- the panel probes `/auth-check`; `200` (browser holds a Basic Auth session,
  e.g. after opening `/vault/` and logging in) unlocks it, else it stays 🔒.
- drag & drop files → raw-body `POST /files/api/resources/public/<name>?override=true`
  (filebrowser API). `.glb` uploads get an instant model-viewer preview and
  appear on the 3D shelf, which lists `/dl/` via Caddy's JSON browse.
- session state lives in `sessionStorage` — cleared when the tab closes.

## 5. Configuration reference (`deploy/.env`)

```
DOMAIN=example.com
OBSIDIAN_VAULT_PATH=/root/notes        # empty/missing = setup page
VAULT_USER=owner
VAULT_PASSWORD_HASH=$$2a$$14$$...      # bcrypt with $ doubled — compose interpolates .env; setup.sh escapes it automatically
REPO_URL=https://github.com/<owner>/<repo>.git   # git-sync source
SYNC_INTERVAL=600                      # git-sync pull loop (seconds)
```

Regenerate the hash:
`docker run --rm caddy:2-alpine caddy hash-password --plaintext 'secret'`

## 6. Troubleshooting

- **401 everywhere** — bad password/hash; regenerate `VAULT_PASSWORD_HASH`.
- **Owner panel stays 🔒** — log in via `/vault/` first, then click 🔒 again.
- **Upload 409** — file exists; the panel always sends `?override=true`, so
  this only happens from manual API calls without the flag.
- **Shelf empty** — no `.glb` in `/opt/my-hub/uploads/public`, or Caddy's
  browse JSON isn't reachable (`docker compose logs caddy`).
- **Setup page instead of vault** — vault path unset/empty; check
  `docker compose logs quartz-builder`.
- **Caddy cert errors** — DNS not pointing at the VPS, or port 80 blocked.
- **`variable is not set` warnings / broken 401** — `.env` hash must have every
  `$` doubled (`$$`); compose interpolates `.env` values. Fixed hashes:
  `HASH=$(docker run --rm caddy:2-alpine caddy hash-password --plaintext 'pw');
  sed -i "s|^VAULT_PASSWORD_HASH=.*|VAULT_PASSWORD_HASH=$(printf '%s' "$HASH" | sed 's/$/$$/g')|" .env`
- **`refers to undefined volume`** — `docker-compose.yml` needs a top-level
  `volumes:` block declaring `vault-site`, `caddy_data`, `caddy_config`.
