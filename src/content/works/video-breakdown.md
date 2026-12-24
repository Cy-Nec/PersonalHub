---
title: "Title Sequence — Edit & Grade Breakdown"
tags: ["Editing", "Code"]
date: 2026-10-18
summary: "A 45-second title sequence: hand-cut in the editor, then batch-graded and muxed through a small ffmpeg pipeline."
video: "https://player.vimeo.com/external/329213430.hd.mp4?s=placeholder&profile_id=174"
---

## Breakdown

1. **Assembly** — selects trimmed to a 45s rough cut; music beat-mapped to shot changes.
2. **Grading** — a shared LUT applied via a Python/ffmpeg batch script so every export
   stays consistent across deliverables (16:9, 9:16, 1:1).
3. **Delivery** — single `ffmpeg` pass per aspect ratio, H.264 + AAC, faststart.

## The pipeline in one command

```bash
python tools/batch_cut.py --input cuts/ --lut grading/title.cube --out delivery/
```

> The embed above is a placeholder — replace `video:` in the frontmatter with your
> real hostable URL (Vimeo/YouTube/S3) and it renders automatically.
