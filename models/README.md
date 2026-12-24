# public/models/

Drop **Draco-compressed `.glb`** files here to power the homepage viewer and
any work detail page.

## How it works

- `src/components/ModelViewer.astro` loads `/models/sample.glb` by default.
- Each work entry can override it via the `model:` frontmatter field, e.g.
  `model: "/models/gondhi-bust.glb"`.

## Adding a model

1. Export/prepare your mesh as `.glb`.
2. Compress with Draco (keeps files web-sized):

   ```bash
   npx gltf-pipeline -i sculpt.glb -o public/models/sculpt.glb -d
   ```

   or in Blender: enable *Compression → Draco* on GLTF export (or post-process
   with the command above).
3. Reference it from a work entry or point `ModelViewer.astro`'s default `src` at it.

## Conventions

- One folder per showcase is fine: `public/models/<project-name>/<mesh>.glb`.
- Keep each file under ~5 MB for smooth mobile loading.
- Files here are served verbatim at `/models/...` — no build step touches them.
