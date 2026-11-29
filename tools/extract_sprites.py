#!/usr/bin/env python3
"""Cuts the giraffe poses out of art/source/giraffe-sheet.jpeg into art/giraffe/*.png.

The sheet is a JPEG with the transparency checkerboard baked in, so the
background is removed by flood-filling from the crop edges through light,
unsaturated pixels (enclosed light areas like the typing speech bubble survive).
Writes art/giraffe/frames.json with each frame's foot anchor and facing.

    python3 tools/extract_sprites.py
"""
import json
from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/giraffe-sheet.jpeg"
OUT = ROOT / "art/giraffe"

# name: (crop box in the sheet, facing: -1 left / 1 right, keep effects like hearts and Zzz?)
# Frames without effects keep only the giraffe: their marks (breath puffs, the typing
# pose's speech bubble and keyboard) don't survive the background removal cleanly.
FRAMES = {
    "idle":   ((840, 115, 970, 270), -1, False),
    "sway":   ((1015, 115, 1145, 270), -1, True),
    "blink":  ((1205, 115, 1320, 270), -1, False),
    "walk1":  ((835, 320, 965, 480), 1, False),
    "walk2":  ((1015, 320, 1145, 480), 1, False),
    "walk3":  ((1190, 320, 1315, 480), 1, False),
    "wave":   ((310, 525, 435, 700), 1, False),
    "happy":  ((535, 505, 705, 700), 1, True),
    "typing": ((755, 530, 872, 700), 1, False),
    "sleep":  ((990, 555, 1125, 700), -1, True),
}

# Leftovers glued to the giraffe, cleared after cutting: name -> boxes in crop coordinates.
ERASE = {
    "typing": [(104, 99, 117, 104)],  # the edge of the keyboard by its hoof
}

MIN_COMPONENT = 30  # opaque specks smaller than this are JPEG noise


def is_background(p):
    r, g, b = p
    return max(r, g, b) - min(r, g, b) < 34 and min(r, g, b) > 105


def neighbours(x, y, w, h):
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h:
            yield nx, ny


def cut(img, effects):
    w, h = img.size
    px = img.load()
    bg = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:
        x, y = q.popleft()
        if bg[y][x] or not is_background(px[x, y]):
            continue
        bg[y][x] = True
        q.extend(n for n in neighbours(x, y, w, h) if not bg[n[1]][n[0]])

    # Connected opaque components; drop specks, remember the biggest (the giraffe).
    seen = [[False] * w for _ in range(h)]
    keep = [[False] * w for _ in range(h)]
    biggest = []
    for sy in range(h):
        for sx in range(w):
            if bg[sy][sx] or seen[sy][sx]:
                continue
            comp, q = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in neighbours(x, y, w, h):
                    if not bg[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if effects and len(comp) >= MIN_COMPONENT:
                for x, y in comp:
                    keep[y][x] = True
            if len(comp) > len(biggest):
                biggest = comp
    for x, y in biggest:
        keep[y][x] = True

    out = Image.new("RGBA", (w, h))
    o = out.load()
    for y in range(h):
        for x in range(w):
            if keep[y][x]:
                r, g, b = px[x, y]
                # Soften the fringe where the outline met the checkerboard.
                edge = any(bg[ny][nx] for nx, ny in neighbours(x, y, w, h))
                o[x, y] = (r, g, b, 170 if edge and is_background((r, g, b)) else 255)
    xs = [p[0] for p in biggest]
    ys = [p[1] for p in biggest]
    return out, (min(xs) + max(xs)) / 2, max(ys)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC).convert("RGB")
    meta = {}
    for name, (box, facing, effects) in FRAMES.items():
        img, foot_x, foot_y = cut(sheet.crop(box), effects)
        for e in ERASE.get(name, []):
            img.paste((0, 0, 0, 0), e)
        bbox = img.getbbox()
        img = img.crop(bbox)
        img.save(OUT / f"{name}.png")
        meta[name] = {
            "anchor": [round(foot_x - bbox[0], 1), foot_y - bbox[1] + 1],
            "facing": facing,
            "size": list(img.size),
        }
        print(f"{name:7s} {img.size}")
    (OUT / "frames.json").write_text(json.dumps(meta, indent=1) + "\n")


if __name__ == "__main__":
    main()
