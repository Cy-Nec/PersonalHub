# Hub — personal site for 3D Sculpting / Video Editing / Development

Astro (SSG) + Tailwind CSS v4. Dark, minimal, terminal-inspired UI.

## Dev

```bash
npm install
npm run dev      # http://localhost:4321
npm run build    # static output in dist/
```

## Structure

- `src/pages/index.astro` — hero, 3D viewer (`@google/model-viewer` via CDN), filterable project grid
- `src/content/works/` — Markdown project entries (Content Collections)
- `src/pages/works/[slug].astro` — detail pages per entry
- `public/models/` — drop Draco-compressed `.glb` files here (see `public/models/README.md`)
- `deploy/` — Caddy + Quartz vault builder stack for any VPS (see `deploy/DEPLOY.md`)

## Vault

The Obsidian vault is served at `/vault/` (Basic Auth) by the deploy stack —
it is **not** part of the Astro build.
