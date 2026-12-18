#!/usr/bin/env python3
"""Regenerates every README and manual screenshot from real runs of Desktop Pet.

    python3 tools/screenshots.py            # all of them
    python3 tools/screenshots.py moods drop # just some

Each shot opens a real (unfocusable) Desktop Pet window with debug flags, saves what it
draws, and quits. The app's window is transparent, so shots are composited onto a soft
"desktop" background, and sequences use one crop for every frame so motion lines up.
Needs Pillow and the Godot binary ($GODOT, default ~/Downloads/Godot_v4.7.2-...).
Set OLLAMA_HOST to the Ollama you want listed in the menu shot.
"""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "images"
GODOT = os.environ.get("GODOT", str(Path.home() / "Downloads/Godot_v4.7.2-stable_linux.x86_64"))
FONT = "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
TOP, BOTTOM = (236, 239, 247), (214, 220, 238)  # desktop gradient
INK = (46, 23, 39)
MUTED = (96, 98, 122)


def shot(*args: str, wait: float = 1.2) -> Image.Image:
    """Runs Desktop Pet with `args`, returns the window as RGBA."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "shot.png"
        # Fixed sizes, colour and name, so your own saved settings don't change the pictures.
        fixed = ("--pet-size=1", "--text-size=1", "--color=mint", "--name=Mochi")
        sizes = [a for a in fixed if not any(x.split("=")[0] == a.split("=")[0] for x in args)]
        cmd = [GODOT, "--path", str(ROOT), "--", *args, *sizes, "--no-wander", f"--shot={path}", f"--wait={wait}"]
        subprocess.run(cmd, capture_output=True, timeout=wait + 60, check=False)
        if not path.exists():
            sys.exit(f"no screenshot from: {' '.join(args)}")
        return Image.open(path).convert("RGBA")


def desktop(w: int, h: int) -> Image.Image:
    bg = Image.new("RGBA", (w, h))
    px = ImageDraw.Draw(bg)
    for y in range(h):
        t = y / max(1, h - 1)
        px.line([(0, y), (w, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    return bg


def on_desktop(img: Image.Image, pad: int = 40) -> Image.Image:
    bg = desktop(img.width + pad * 2, img.height + pad)
    bg.alpha_composite(img, (pad, pad))
    return bg


def union_box(frames: list[Image.Image], margin: int = 16) -> tuple[int, int, int, int]:
    """The smallest box holding everything drawn in any frame (frames share a size)."""
    boxes = [f.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox() for f in frames]
    boxes = [b for b in boxes if b]
    w, h = frames[0].size
    l, t = min(b[0] for b in boxes), min(b[1] for b in boxes)
    r, b = max(b[2] for b in boxes), max(b[3] for b in boxes)
    return max(0, l - margin), max(0, t - margin), min(w, r + margin), min(h, b + margin)


def strip(frames: list[Image.Image], captions: list[str], cols: int | None = None, scale: float = 1.0) -> Image.Image:
    """Frames side by side (or in a grid) on one desktop, each with a caption underneath."""
    box = union_box(frames)
    cells = [f.crop(box) for f in frames]
    if scale != 1.0:
        cells = [c.resize((int(c.width * scale), int(c.height * scale)), Image.LANCZOS) for c in cells]
    cols = cols or len(cells)
    rows = (len(cells) + cols - 1) // cols
    cw, ch = cells[0].size
    cap_h, gap, pad = 44, 18, 28
    out = desktop(pad * 2 + cols * cw + (cols - 1) * gap, pad * 2 + rows * (ch + cap_h) + (rows - 1) * gap)
    draw = ImageDraw.Draw(out)
    font = ImageFont.truetype(FONT, 22)
    for i, (cell, cap) in enumerate(zip(cells, captions)):
        x = pad + (i % cols) * (cw + gap)
        y = pad + (i // cols) * (ch + cap_h + gap)
        out.alpha_composite(cell, (x, y))
        tw = draw.textlength(cap, font=font)
        draw.text((x + (cw - tw) / 2, y + ch + 8), cap, font=font, fill=MUTED)
    return out


def save(img: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT / f"{name}.png", optimize=True)
    print(f"docs/images/{name}.png  {img.width}×{img.height}")


def timeline(args: list[str], times: list[float], start: float = 0.5, cols: int | None = None) -> Image.Image:
    """Frames of something that starts `start` s after launch, at each time (s) after it."""
    frames = [shot(*args, wait=start + t) for t in times]
    caps = ["before" if t < 0 else f"{t:.2f} s" for t in times]
    return strip(frames, caps, cols or (4 if len(frames) > 6 else None))


# --- the shots ---------------------------------------------------------------

def hero() -> None:
    """Mochi chatting in the corner of a wide, empty desktop."""
    img = shot("--demo", wait=1.6)
    img = img.crop(union_box([img]))
    bg = desktop(1200, img.height + 60)
    bg.alpha_composite(img, (bg.width - img.width - 120, 60))
    save(bg, "hero")


def basics() -> None:
    for name, args in [("hello", []), ("chat", ["--demo"]), ("sleep", ["--mood=sleep"])]:
        img = shot(*args, wait=1.6)
        save(on_desktop(img.crop(union_box([img]))), name)


def moods() -> None:
    names = ["idle", "walk", "listen", "think", "talk", "wave", "happy", "held", "fall", "sleep"]
    frames = [shot(f"--mood={m}", *(["--facing=left"] if m == "walk" else []), wait=1.3) for m in names]
    save(strip(frames, names, cols=5), "moods")


def drop() -> None:
    save(timeline(["--mood=idle", "--drop=520"], [0.0, 0.2, 0.35, 0.5, 0.56, 0.68, 0.85, 1.3]), "drop")


def squish() -> None:
    save(timeline(["--mood=idle", "--squish"], [-0.2, 0.03, 0.12, 0.3, 0.42, 0.55, 0.75, 1.2]), "squish")


def press() -> None:
    save(timeline(["--mood=idle", "--press=0.7"], [-0.2, 0.15, 0.6, 0.78, 0.9, 1.4]), "press")


def drag() -> None:
    moves = [("0,0", "held still"), ("0,-500", "up, slowly"), ("0,-2500", "up, fast"),
             ("0,1500", "down"), ("-2500,0", "left, fast"), ("2200,-1200", "up and right")]
    frames = [shot("--mood=idle", f"--drag={v}", wait=0.85) for v, _ in moves]
    save(strip(frames, [c for _, c in moves], cols=6), "drag")
    save(timeline(["--mood=idle", "--drag=2200,0"], [0.3, 0.42, 0.5, 0.6, 0.72, 1.1]), "drag-wobble")


def sizes() -> None:
    # Each size has its own window size, so crop each one, then line their feet up.
    frames = [shot("--mood=idle", f"--pet-size={i}", wait=1.0) for i in range(3)]
    crops = [f.crop(union_box([f])) for f in frames]
    w, h = max(c.width for c in crops), max(c.height for c in crops)
    cells = []
    for c in crops:
        cell = Image.new("RGBA", (w, h))
        cell.alpha_composite(c, ((w - c.width) // 2, h - c.height))
        cells.append(cell)
    save(strip(cells, ["Small", "Medium", "Large"]), "sizes")


def menu() -> None:
    img = shot("--mood=idle", "--menu=Personality", wait=1.8)
    save(on_desktop(img.crop(union_box([img]))), "menu")


def memories() -> None:
    facts = "The user's name is Sam|The user is learning to play the cello|The user has a cat named Biscuit|The user lives in Brisbane"
    img = shot("--mood=idle", "--menu=Memories", f"--memories={facts}", wait=1.8)
    save(on_desktop(img.crop(union_box([img]))), "memories")


def petting() -> None:
    frames = [shot("--mood=idle", wait=1.0), shot("--mood=idle", "--stroke=slow", wait=2.4),
              shot("--mood=idle", "--stroke=fast", wait=2.4)]
    save(strip(frames, ["leave it be", "stroke it slowly", "rub it fast"]), "petting")
    save(timeline(["--mood=idle", "--bounce"], [-0.2, 0.08, 0.2, 0.3, 0.4, 0.5, 0.65, 1.1]), "bounce")


def daytime() -> None:
    hours = [(8, "8 am"), (14, "2 pm"), (19, "7 pm"), (23, "11 pm")]
    frames = [shot(f"--hour={h}", wait=1.6) for h, _ in hours]
    save(strip(frames, [c for _, c in hours], cols=2), "daytime")
    frames = [shot("--mood=yawn", wait=w) for w in (0.75, 1.3, 1.9)]
    save(strip(frames, ["", "a big yawn", ""]), "yawn")


ERROR = """Traceback (most recent call last):
  File "app.py", line 3, in <module>
    total = price * qty
TypeError: can't multiply sequence by non-int of type 'str'"""


def reading() -> None:
    """Needs a live Ollama (OLLAMA_HOST) with qwen2.5:3b: these wait for real answers."""
    img = shot(f"--drop-file={ROOT / 'docs/samples/standup-notes.txt'}", "--no-wander", wait=40)
    save(on_desktop(img.crop(union_box([img]))), "drop-file")
    img = shot(f"--clipboard={ERROR}", wait=35)
    save(on_desktop(img.crop(union_box([img]))), "clipboard")


def reminder() -> None:
    frames = [shot("--remind=Time to stretch! 🏃", "--remind-in=1", wait=w) for w in (1.75, 1.95, 2.2)]
    save(strip(frames, ["", "a reminder goes off", ""]), "reminder")
    img = shot("--mood=idle", "--menu=Reminders", "--remind=Stretch your legs", "--remind-in=1200", wait=1.8)
    save(on_desktop(img.crop(union_box([img]))), "reminders-menu")


def voice() -> None:
    img = shot("--listen-demo", wait=1.6)
    save(on_desktop(img.crop(union_box([img]))), "voice")
    img = shot("--mood=idle", "--menu=Voice", wait=1.8)
    save(on_desktop(img.crop(union_box([img]))), "voice-menu")


def perching() -> None:
    frames = [shot("--mood=idle", "--perch=demo", wait=w) for w in (0.25, 2.5)]
    save(strip(frames, ["spots a window…", "…and hops up to sit on it"], cols=2), "perching")


def ghost() -> None:
    me = ("--pet=ghost", "--color=moonlight", "--name=Wisp")
    moods = [("idle", "floating"), ("happy", "happy"), ("wave", "waving"), ("think", "thinking"), ("sleep", "asleep")]
    frames = [shot(*me, f"--mood={m}", wait=1.4) for m, _ in moods]
    frames.append(shot(*me, "--mood=idle", "--drag=0,-2500", wait=0.85))
    save(strip(frames, [c for _, c in moods] + ["dragged"]), "ghost")
    looks = [("moonlight", ""), ("lavender", "bow"), ("seafoam", "glasses"), ("pumpkin", "top-hat")]
    frames = [shot("--pet=ghost", "--name=Wisp", f"--color={c}", f"--accessory={a}" if a else "--mood=idle", "--mood=idle", wait=1.2) for c, a in looks]
    save(strip(frames, [c.capitalize() for c, _ in looks]), "ghost-colours")


def accessories() -> None:
    wear = [("bow", "Bow"), ("leaf", "Leaf"), ("top-hat", "Top hat"), ("glasses", "Glasses")]
    frames = [shot("--mood=idle", f"--accessory={a}", wait=1.0) for a, _ in wear]
    frames.append(shot("--mood=idle", "--accessory=top-hat", "--squish", wait=0.62))
    frames.append(shot("--mood=idle", "--accessory=leaf", "--drag=0,-2500", wait=0.85))
    save(strip(frames, [c for _, c in wear] + ["squished", "dragged"], cols=6), "accessories")


def reacting() -> None:
    cases = [("music", "music playing"), ("low", "low battery"), ("busy", "CPU busy")]
    frames = [shot("--mood=idle", f"--fake-system={f}", wait=1.6) for f, _ in cases]
    save(strip(frames, [c for _, c in cases], cols=3), "reacting")


def colours() -> None:
    names = ["Mint", "Strawberry", "Blueberry", "Lemon", "Peach", "Grape"]
    frames = [shot("--mood=idle", f"--color={n.lower()}", wait=1.0) for n in names]
    save(strip(frames, names), "colours")
    custom = [("#ff5a36", "#ff5a36"), ("#36d6c3", "#36d6c3"), ("#b0b8c8", "#b0b8c8"), ("#3b3f8f", "#3b3f8f")]
    frames = [shot("--mood=idle", f"--color={c}", wait=1.0) for c, _ in custom]
    save(strip(frames, [c for _, c in custom]), "custom-colours")
    img = shot("--mood=idle", "--color=#36d6c3", "--pick-color", wait=1.6)
    save(on_desktop(img.crop(union_box([img]))), "color-picker")


def rename() -> None:
    img = shot("--mood=idle", "--color=strawberry", "--rename", wait=1.4)
    save(on_desktop(img.crop(union_box([img]))), "rename")


def wireframe() -> None:
    frames = [shot("--mood=idle", "--wireframe", "--pet-size=2", wait=1.0),
              shot("--mood=idle", "--wireframe", "--pet-size=2", "--squish", wait=0.62),
              shot("--mood=idle", "--wireframe", "--pet-size=2", "--drag=0,-2500", wait=0.85)]
    save(strip(frames, ["at rest", "squished", "dragged up fast"]), "wireframe")


def hitbox() -> None:
    frames = [shot("--mood=idle", "--show-hitbox", wait=1.0), shot("--demo", "--show-hitbox", wait=1.6)]
    full = [f.crop((0, 0, f.width, f.height)) for f in frames]
    out = strip(full, ["chat closed", "chat open"], scale=0.5)
    save(out, "hitbox")


SHOTS = {f.__name__: f for f in [hero, basics, moods, drop, squish, press, drag, sizes, petting, daytime, reading, reminder, voice, perching, reacting, ghost, accessories, colours, rename, menu, memories, wireframe, hitbox]}


def main() -> None:
    wanted = sys.argv[1:] or list(SHOTS)
    override = ROOT / "override.cfg"
    # Unfocusable windows, so the shots can't capture keyboard input meant for other apps.
    override.write_text("[display]\nwindow/size/no_focus=true\n")
    try:
        for name in wanted:
            SHOTS[name]()
    finally:
        override.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
