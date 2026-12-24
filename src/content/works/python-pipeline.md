---
title: "batch_cut.py — ffmpeg Batch Pipeline"
tags: ["Code"]
date: 2026-09-30
summary: "A ~60-line Python script that walks a cut folder, applies a shared LUT and emits per-platform H.264 exports."
---

## Why

Manual exports drift: different color, different bitrate, missing faststart. This
script makes every deliverable reproducible — one folder in, one folder out.

## The script

```python
"""batch_cut.py — apply a LUT and export H.264 variants for every cut."""
import subprocess
from pathlib import Path

VARIANTS = {
    "landscape": ("1920:1080", "6M"),
    "vertical":  ("1080:1920", "4M"),
    "square":    ("1080:1080", "4M"),
}

def export(cut: Path, lut: Path, out_dir: Path) -> None:
    for name, (size, bitrate) in VARIANTS.items():
        dst = out_dir / f"{cut.stem}_{name}.mp4"
        cmd = [
            "ffmpeg", "-y", "-i", str(cut),
            "-vf", f"lut3d={lut},scale={size}",
            "-c:v", "libx264", "-b:v", bitrate,
            "-c:a", "aac", "-b:a", "192k",
            "-movflags", "+faststart",
            str(dst),
        ]
        subprocess.run(cmd, check=True)

def main() -> None:
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", type=Path, required=True)
    ap.add_argument("--lut", type=Path, required=True)
    ap.add_argument("--out", type=Path, default=Path("delivery"))
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for cut in sorted(args.input.glob("*.mp4")):
        export(cut, args.lut, args.out)
        print(f"ok  {cut.name}")

if __name__ == "__main__":
    main()
```

## Notes

- `lut3d` in the filter graph keeps grading deterministic across exports.
- `+faststart` moves the moov atom to the front — instant playback for web.
- Exit codes propagate (`check=True`), so it drops straight into CI.
