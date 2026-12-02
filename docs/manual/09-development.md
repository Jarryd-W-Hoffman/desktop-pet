# Development

How to run the tests, look at any part of Desktop Pet on demand with debug flags, regenerate the screenshots, and find your way around the code.

![Mochi's wireframe: outline points, shading triangles and the light centre.](../images/wireframe.png)

## How it works

```mermaid
flowchart LR
    subgraph Pure["scripts/core: no window, fully tested"]
        Ndjson["Ndjson<br/>stream → objects"]
        Models["Models<br/>which model"]
        Passthrough["Passthrough<br/>click shapes"]
        Conversation["Conversation<br/>prompt, trim, body, host"]
    end
    subgraph Scene["the scene"]
        Main["main.gd"]
        Pet["pet.gd → slime.gd"]
        Panel["chat_panel.gd"]
        Client["ollama.gd"]
    end
    Main --> Pet
    Main --> Panel
    Main --> Client
    Main --> Models
    Main --> Passthrough
    Client --> Ndjson
    Client --> Conversation
    Tests["tests/run_tests.gd"] --> Pure
    Tests --> Pet
```

Logic that doesn't need a window lives in small static classes in `scripts/core/`, so the tests can run headless and fast.

## The code

| File | Lines | What's in it |
| --- | --- | --- |
| [`scripts/main.gd`](../../scripts/main.gd) | ~680 | the window, walking, dragging, falling, sleeping, the menu, the chat flow, debug flags |
| [`scripts/slime.gd`](../../scripts/slime.gd) | ~390 | Mochi: outline, poses, jelly, shading, face |
| [`scripts/pet.gd`](../../scripts/pet.gd) | ~260 | what every pet shares: moods, springs, hearts, z's, shadow |
| [`scripts/chat_panel.gd`](../../scripts/chat_panel.gd) | ~230 | the speech bubble |
| [`scripts/ollama.gd`](../../scripts/ollama.gd) | ~140 | the streaming client |
| [`scripts/core/`](../../scripts/core) | ~160 | `Ndjson`, `Models`, `Passthrough`, `Conversation`, `PetName` |

## Tests

```bash
godot --headless --path . -s tests/run_tests.gd
```

```text
255 checks, 0 failed
```

| Test | Checks |
| --- | --- |
| `test_scripts_compile` | every script loads and compiles |
| `test_pets` | every pet builds, has a name, poses in bounds in every mood, size and direction, drags, squishes and settles (see [Making a pet](08-making-a-pet.md#tests)) |
| `test_customise` | every colour of every pet is its own palette, shades light to deep, and is named in the description; an unknown colour falls back; a renamed pet introduces itself by its new name |
| `test_pet_name` | names are trimmed, squashed, cut to 24 characters, and blank means the default |
| `test_ndjson` | whole lines, lines split across chunks, a multibyte character split in two, broken lines and non-objects skipped, the last line without a newline |
| `test_models` | embedding models left out, saved model kept, smallest local chosen, cloud as a last resort |
| `test_conversation` | trimming never starts on an answer, the request body, `OLLAMA_HOST` forms, the system prompt names the pet |
| `test_passthrough` | the octagon and the bubble-plus-body shapes |

The runner exits with a non-zero code if anything fails.

### Live smoke test

Asks a real model who it is, using Mochi's system prompt:

```bash
OLLAMA_HOST=127.0.0.1:11436 godot --headless --path . -s tests/live_chat.gd
```

```text
model: qwen2.5:3b
I am Mochi, a cheerful mint-green jelly slime…
[done, … tokens]
```

It picks a model the same way Desktop Pet does, asks *"What are you, and what's your name?"*, and exits non-zero if nothing comes back.

## Debug flags

Pass them after `--`:

```bash
godot --path . -- --mood=fall --pet-size=2
```

| Flag | What it does |
| --- | --- |
| `--mood=<name>` | shows one mood: idle, walk, listen, think, talk, wave, happy, held, fall, sleep |
| `--demo` | opens the chat with a sample question and answer |
| `--drop[=px]` | lifts Mochi `px` (default 700) and drops it |
| `--squish` | a full-strength squish |
| `--press[=s]` | presses and holds for `s` seconds (default 0.6), then lets go |
| `--drag=vx,vy` | grabs Mochi by the top and moves it at (vx, vy) px/s for 0.4 s, then holds still |
| `--wireframe` | draws the outline points and shading triangles |
| `--show-hitbox` | draws the window edge, the click box, the passthrough shape and the feet |
| `--menu` | opens the right-click menu |
| `--rename` | opens the rename box |
| `--color=<name>` · `--name=<name>` | a colour or name for this run only |
| `--facing=left` | faces left |
| `--no-wander` | stays put |
| `--pet=<name>` · `--pet-size=0..2` · `--text-size=0..2` | for this run only |
| `--shot=<file.png> --wait=<s>` | saves what's drawn after `s` seconds, then quits |

## Screenshots

```bash
OLLAMA_HOST=127.0.0.1:11436 python3 tools/screenshots.py          # every image in docs/images
python3 tools/screenshots.py squish drag                          # just these
```

Needs Python with Pillow, and Godot at `~/Downloads/Godot_v4.7.2-stable_linux.x86_64` (or set `$GODOT`).

```text
for each shot:
  write override.cfg: window/size/no_focus=true   # can't steal your typing
  run Desktop Pet with the debug flags + --pet-size=1 --text-size=1 --no-wander --shot --wait
  load the PNG (transparent)

sequences (squish, drop, drag…):
  take one frame per time, each from its own run
  crop every frame to the same box: the union of what's drawn in all of them
  lay them out in a grid with captions, on a desktop-coloured gradient

finally: delete override.cfg
```

Using the same crop for every frame keeps the floor in the same place, so you can see the motion. Fixed sizes mean your own saved settings don't change the pictures.

| Shot | Image |
| --- | --- |
| `hero` | `hero.png` |
| `basics` | `hello.png`, `chat.png`, `sleep.png` |
| `moods` | `moods.png` |
| `drop`, `squish`, `press` | timelines |
| `drag` | `drag.png`, `drag-wobble.png` |
| `sizes`, `colours`, `rename`, `menu`, `wireframe`, `hitbox` | one each |

## Conventions

- **Typed GDScript** everywhere: `var x := 1.0`, typed function signatures, `for m: Dictionary in …`.
- **Pure logic in `scripts/core/`**, as static functions, with tests.
- **A subclass `_init` must call `super()`.** GDScript doesn't run the parent's `_init` for you.
- **New `class_name`?** Run `godot --headless --path . --import` once so the class is registered.
- **Printing from a piped Godot** is buffered; use `printerr()` when you need output straight away.
- **Commits** are small and signed off (`git commit -s`); each PR keeps the tests passing.

## Tips

- **Tuning motion?** Combine flags: `--drag=0,-2500 --wireframe --pet-size=2`.
- **Checking a fix to the window?** `xwininfo -root -tree | grep "Desktop Pet"` shows its real size and position.

## See also

- [Making a pet](08-making-a-pet.md) · [How Mochi is drawn](04-how-mochi-is-drawn.md) · [The window](07-the-window.md)
