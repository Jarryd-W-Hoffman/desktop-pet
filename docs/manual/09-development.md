# Development

How to run the tests, look at any part of Desktop Pet on demand with debug flags, regenerate the screenshots, build a release, and find your way around the code.

![Mochi's wireframe: outline points, shading triangles and the light centre.](../images/wireframe.png)

## How it works

```mermaid
flowchart LR
    subgraph Pure["scripts/core: no window, fully tested"]
        Chat["Ndjson · Models · Conversation<br/>Markup · ChatStore · Attachment"]
        Life["DayTime · Strokes · Chase<br/>Personality · PetName · Palette"]
        Tools["Reminders · Speech<br/>Screens · XWin · Autostart"]
        Passthrough["Passthrough<br/>click shapes"]
    end
    subgraph Scene["the scene"]
        Main["main.gd"]
        Pet["pet.gd → slime.gd → ghost.gd"]
        Panel["chat_panel.gd"]
        Client["ollama.gd"]
        Voice["voice.gd"]
        Spy["window_spy.gd"]
    end
    Main --> Pet
    Main --> Panel
    Main --> Client
    Main --> Voice
    Main --> Spy
    Main --> Life
    Main --> Tools
    Client --> Chat
    Tests["tests/run_tests.gd"] --> Pure
    Tests --> Pet
```

Logic that doesn't need a window lives in small static classes in `scripts/core/`, so the tests can run headless and fast.

## The code

| File | Lines | What's in it |
| --- | --- | --- |
| [`scripts/main.gd`](../../scripts/main.gd) | ~1,960 | the window, walking, dragging, falling, perching, sleeping, petting, chasing, the menu, the chat flow, tool calls, reminders, memories, reacting to the computer, voice wiring, debug flags |
| [`scripts/slime.gd`](../../scripts/slime.gd) | ~580 | Mochi: outline, poses, jelly, shading, face, accessories |
| [`scripts/pet.gd`](../../scripts/pet.gd) | ~340 | what every pet shares: moods, springs, jumps, hearts, z's, sweat, shadow |
| [`scripts/chat_panel.gd`](../../scripts/chat_panel.gd) | ~290 | the speech bubble and mic button |
| [`scripts/ollama.gd`](../../scripts/ollama.gd) | ~190 | the streaming client, tool calls, model capabilities, fact extraction |
| [`scripts/voice.gd`](../../scripts/voice.gd) | ~190 | recording, transcribing on a thread, speaking sentence by sentence |
| [`scripts/ghost.gd`](../../scripts/ghost.gd) | ~110 | Wisp, built on Mochi's body |
| [`scripts/window_spy.gd`](../../scripts/window_spy.gd) | ~80 | asks X11 about other windows, on a thread |
| [`scripts/system_watch.gd`](../../scripts/system_watch.gd) | ~80 | music, battery and CPU load, on a thread |
| [`scripts/core/`](../../scripts/core) | ~1,310 | 21 small classes of pure logic: chat, reminders, memories, speech, sentence splitting, the computer's state, time of day, colours, screens, X11 parsing… |

## Tests

```bash
godot --headless --path . -s tests/run_tests.gd
```

```text
740 checks, 0 failed
ALL TESTS PASSED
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
| `test_autostart` | where the entry goes, quoting `Exec` arguments, source vs. installed |
| `test_strokes` · `test_chase` | petting vs. tickling strokes; when the pointer is tempting |
| `test_personality` · `test_day_time` · `test_wearing` | presets and greetings; periods, nap times, the time line; what it's wearing |
| `test_attachment` · `test_markup` | file kinds (and invalid UTF-8), prompts that can't break their fence; code and bold in the bubble |
| `test_chat_store` | what's saved, titles, the recent list, broken files |
| `test_reminders` | due times from `in_minutes` and `at`, splitting due ones, describing, cancelling, the tool schemas, cleaning tool calls |
| `test_palette` | colour names, light-to-deep shades, blush for pink jelly |
| `test_screens` · `test_xwin` | the screen under a point and beside it; parsing `xprop`/`xwininfo`, frames and shadows, choosing a window |
| `test_speech` | finding the tools, cleaning text to speak, the record/whisper/Piper commands (text never in the script), cleaning transcripts |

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
| `--mood=<name>` | shows one mood: idle, walk, listen, think, talk, wave, happy, held, fall, sleep, petted, giggle, yawn |
| `--demo` · `--listen-demo` | opens the chat with a sample question and answer · as it looks while listening (records nothing) |
| `--drop[=px]` | lifts Mochi `px` (default 700) and drops it |
| `--squish` · `--bounce` | a full-strength squish · a double-click jump |
| `--press[=s]` | presses and holds for `s` seconds (default 0.6), then lets go |
| `--drag=vx,vy` | grabs Mochi by the top and moves it at (vx, vy) px/s for 0.4 s, then holds still |
| `--stroke=slow\|fast` | a pretend hand petting or tickling it |
| `--hour=<0..23>` | pretends it's that hour (greetings, yawns, naps, the prompt) |
| `--remind="text" --remind-in=<s>` | a reminder `s` seconds from now |
| `--drop-file=<path>` · `--clipboard="text"` | as if that file were dropped on it · that text copied |
| `--perch=x,y,w,h` · `--perch=demo` | pretends a window is there and hops onto it (`demo` draws one beside it) |
| `--fake-system=music,low,busy` | pretends music's playing, the battery's at 15%, the computer's busy (any of them) |
| `--memories="a\|b"` | pretends it remembers these (nothing is saved) |
| `--wireframe` | draws the outline points and shading triangles |
| `--show-hitbox` | draws the window edge, the click box, the passthrough shape and the feet |
| `--menu[=<Title>]` | opens the right-click menu, and that submenu |
| `--rename` · `--pick-color` | opens the rename box · the colour wheel |
| `--pet=slime\|ghost` · `--color=<name or #hex>` · `--name=<name>` · `--accessory=<name>` · `--personality=<name>` | for this run only |
| `--facing=left` · `--no-wander` | faces left · stays put |
| `--pet-size=0..2` · `--text-size=0..2` | for this run only |
| `--shot=<file.png> --wait=<s>` | saves what's drawn after `s` seconds, then quits. Shot runs never save settings, chats or reminders |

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
| `sizes`, `rename`, `menu`, `wireframe`, `hitbox` | one each |
| `colours` | `colours.png`, `custom-colours.png`, `color-picker.png` |
| `petting`, `daytime` | `petting.png`, `bounce.png`; `daytime.png`, `yawn.png` |
| `reading` | `drop-file.png`, `clipboard.png` (needs a live Ollama) |
| `reminder`, `voice`, `perching` | `reminder.png`, `reminders-menu.png`; `voice.png`, `voice-menu.png`; `perching.png` |
| `ghost`, `accessories` | `ghost.png`, `ghost-colours.png`; `accessories.png` |

## Packaging

```bash
GODOT=~/Downloads/Godot_v4.7.2-stable_linux.x86_64 tools/package.sh [version]
```

Needs Godot's export templates (Editor ▸ Manage Export Templates, or unpack them into `~/.local/share/godot/export_templates/4.7.2.stable/`).

```text
package.sh:
  godot --export-release "Linux" build/desktop-pet.x86_64    # export_presets.cfg: one binary, data embedded
  godot -s tools/icon_png.gd                                 # art/icon.svg -> 256 px PNG, no extra tools
  copy install.sh, get_voice.sh, a README
  tar -> dist/desktop-pet-<version>-linux-x86_64.tar.gz
```

The version defaults to `git describe`. Tests, tools and docs are left out of the export.

## CI and releases

Two GitHub Actions workflows, in [`.github/workflows/`](../../.github/workflows):

| Workflow | When | What it does |
| --- | --- | --- |
| `ci.yml` | every pull request, and pushes to `main` | installs Godot and only the Linux export templates (cached), imports, runs the tests, packages, and attaches the tarball to the run |
| `release.yml` | pushing a tag like `v0.2.0` | the same, then `gh release create` with the tarball and generated notes |

```bash
git tag -s v0.2.0 -m "Desktop Pet 0.2.0"
git push origin v0.2.0         # a few minutes later: a release with the tarball
```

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
- **Testing something that runs a program?** Put stand-in scripts first on `PATH` and point `XDG_DATA_HOME` somewhere temporary: that's how the voice pipeline was checked without a microphone or downloads.

## See also

- [Making a pet](08-making-a-pet.md) · [How Mochi is drawn](04-how-mochi-is-drawn.md) · [The window](07-the-window.md)
