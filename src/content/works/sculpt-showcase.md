---
title: "Gondhi — Stylized Bust Sculpt"
tags: ["3D"]
date: 2026-11-02
summary: "High-poly stylized bust sculpted in Blender, retopo-light and exported as a Draco-compressed .glb for the web viewer."
model: "/models/gondhi-bust.glb"
---

## Process

- Base mesh blocked out in Blender with metabonds → converted to a single mesh.
- Sculpted at 4 subdivision levels (up to ~2M polys) using a custom dyntopo-like brush stack.
- Surface details (porcelain cracks, cloth weave) added via procedural texture masks, then baked.
- Exported as `.glb`, compressed with Draco for web delivery.

## Toolchain

```text
Blender 4.x  →  gltf-pipeline (Draco)  →  public/models/gondhi-bust.glb
```

## Notes

Swap `model:` in this file's frontmatter to point at any `.glb` you drop into
`public/models/` — see `public/models/README.md` for the compression recipe.
