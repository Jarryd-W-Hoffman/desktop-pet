<h1 align="center">🫧 Desktop Pet</h1>

<p align="center">
    <strong>A desktop pet that lives on the bottom of your screen and chats through a local AI model.</strong><br>
    Meet Mochi, a little jelly slime. It hops about, naps when you leave it alone, squishes when you poke it,<br>
    stretches when you drag it, and answers your questions without anything leaving your computer.
</p>

<p align="center">
    <img src="https://img.shields.io/badge/Godot-4.7-478cbf" alt="Godot 4.7">
    <img src="https://img.shields.io/badge/GDScript-typed-478cbf" alt="Typed GDScript">
    <img src="https://img.shields.io/badge/platform-Linux%20(X11%20·%20Wayland)-6366f1" alt="Linux, X11 and Wayland">
    <img src="https://img.shields.io/badge/AI-Ollama%2C%20local-22c55e" alt="Local AI through Ollama">
    <img src="https://img.shields.io/badge/tests-255%20checks-22c55e" alt="255 test checks">
</p>

<p align="center">
    <img src="docs/images/hero.png" alt="Mochi, a mint-green jelly slime, sitting at the bottom right of an empty desktop with its chat bubble open above it, answering a question about what to work on first." width="900">
</p>

<p align="center">
    <a href="#why-desktop-pet">Why Desktop Pet?</a> ·
    <a href="#features">Features</a> ·
    <a href="#user-manual">User manual</a> ·
    <a href="#controls">Controls</a> ·
    <a href="#getting-started">Getting started</a> ·
    <a href="#how-it-works">How it works</a> ·
    <a href="#how-its-built">How it's built</a> ·
    <a href="#development">Development</a>
</p>

---

## Why Desktop Pet?

- **A companion, not a window.** Desktop Pet has no window frame and no title bar. Mochi sits on the bottom edge of your screen, on top of everything, and the rest of the screen stays clickable.
- **Private by default.** Mochi talks to [Ollama](https://ollama.com) on your own machine. Your questions and its answers never leave it.
- **Alive, not animated.** Mochi isn't a sprite sheet. It's drawn from scratch every frame, so it can squash, stretch, wobble and react to exactly how you handle it.
- **Built to grow.** Every pet shares one small base class. Mochi is the first; adding another means writing one script that draws it.

## Features

> 📖 **New to Desktop Pet?** The [user manual](docs/manual/README.md) covers everything step by step, with diagrams of how each part works.

### 🫧 Meet Mochi

Mochi is a jelly slime with a little drip on top: mint-green, unless you [choose another colour](docs/manual/06-settings.md#colour-and-name). It has a mood for everything it does, and its eyes follow your pointer around the screen.

<p align="center">
    <img src="docs/images/moods.png" alt="Ten moods of Mochi: idle, walk, listen, think, talk, wave, happy (with floating hearts), held, fall (wide eyes, a gasp and speed lines) and sleep (melted into a puddle, with z's)." width="900">
</p>

- **Idle:** breathes, wobbles gently, blinks and sways now and then.
- **Wandering:** every so often it hops off somewhere along the bottom of the screen, or turns around.
- **Napping:** leave it alone for two minutes and it melts into a sleepy puddle. Click to wake it.
- **Reacting:** it waves hello, leans in while you type, looks up while it thinks, chatters while it answers, and bounces with hearts when it's done.

### 🤲 Pick it up

Mochi is made of jelly, and it acts like it.

- **Press and hold** to squish it down. Let go and it springs back up.
- **Drag it** around and it stretches behind your pointer: pull it up and it hangs down, flick it sideways and it smears the other way. Stop, and it wobbles back into shape.
- **Let go** in mid-air and it falls, eyes wide, arms flapping. It splats into a puddle when it lands, then springs back up.

<p align="center">
    <img src="docs/images/drag.png" alt="Mochi being dragged: held still it sags a little; dragged up slowly it stretches a bit, dragged up fast it stretches long; dragged down it squashes; dragged left fast it smears to the right; dragged up and right it trails down and left." width="900">
</p>

<p align="center">
    <img src="docs/images/drop.png" alt="Mochi dropped from a height, frame by frame: it falls with wide eyes, a gasp and flapping arms, splats into a flat puddle at 0.68 seconds, springs up tall at 0.85 seconds and settles by 1.3 seconds." width="900">
</p>

### 💬 Chat

- **Click Mochi** to open its chat bubble. Type, press <kbd>Enter</kbd>, and the answer streams in word by word.
- **Short and useful:** answers are kept to a few sentences to fit the bubble, unless you need more (code, steps).
- **It knows who it is.** Ask Mochi what it is and it'll tell you it's a jelly slime. Each pet has its own name and personality.
- **Answers while you're away:** close the bubble mid-answer and Mochi tells you when it's finished.

<p align="center">
    <img src="docs/images/hello.png" alt="Mochi waving hello, with a note saying: Hi, I'm Mochi! Click me to chat. Right-click for options." width="45%">
    <img src="docs/images/sleep.png" alt="Mochi asleep: melted into a puddle with its eyes closed and z's floating up." width="30%">
</p>

### ⚙️ Make it yours

- **Pick a colour:** mint, strawberry, blueberry, lemon, peach or grape. Mochi knows what colour it is, so ask and it'll tell you.
- **Give it a name:** choose **Rename Mochi…** and type a new one. It introduces itself by that name from then on. Clear the box to go back to Mochi.
- **Right-click** for the rest: the AI model, the pet size and the text size, clearing the chat, or quitting.
- **Sizes** for high-resolution screens: small, medium and large, for both the pet and the chat text.
- **Remembers** your choices in `user://settings.cfg`.

<p align="center">
    <img src="docs/images/colours.png" alt="Mochi in six colours: mint, strawberry, blueberry, lemon, peach and grape." width="900">
</p>

<p align="center">
    <img src="docs/images/menu.png" alt="The right-click menu: the installed model qwen2.5:3b; Colour (Mint, Strawberry, Blueberry, Lemon, Peach, Grape) and Rename Mochi…; Pet size; Text size; Clear chat and Quit Desktop Pet." width="28%">
    <img src="docs/images/rename.png" alt="A strawberry-pink Mochi with a box above it asking: What should I be called? The box holds the name Mochi, ready to type over." width="40%">
</p>

<p align="center">
    <img src="docs/images/sizes.png" alt="Mochi at the three pet sizes: small, medium and large." width="62%">
</p>

### 🧩 More pets to come

Mochi is the first of several pets. Each one is a subclass of `Pet`, which already handles moods, blinking, the squish, the jelly drag, hearts, z's and the shadow. A new pet only has to draw itself and pose for each mood. See [Making a pet](docs/manual/08-making-a-pet.md).

## User manual

The features above are the short version. The **[user manual](docs/manual/README.md)** takes each part in turn: what it does, a diagram of how it works, screenshots, and step-by-step instructions, with tips at the end.

| | | |
| --- | --- | --- |
| [Getting started](docs/manual/01-getting-started.md) | [Meet Mochi](docs/manual/02-meet-mochi.md) | [Picking Mochi up](docs/manual/03-picking-mochi-up.md) |
| [How Mochi is drawn](docs/manual/04-how-mochi-is-drawn.md) | [Chatting](docs/manual/05-chatting.md) | [Settings](docs/manual/06-settings.md) |
| [The window](docs/manual/07-the-window.md) | [Making a pet](docs/manual/08-making-a-pet.md) | [Development](docs/manual/09-development.md) |

## Controls

| Do this | And Mochi… |
| --- | --- |
| **Click** | opens or closes the chat bubble (and wakes up, if it was asleep) |
| **Press and hold** | squishes down, then springs back up when you let go |
| **Drag** | stretches and wobbles behind your pointer |
| **Let go in mid-air** | falls, splats and springs back up |
| **Right-click** | opens the menu: model, colour, rename, pet size, text size, clear chat, quit |
| <kbd>Enter</kbd> in the bubble | sends your message |
| <kbd>Esc</kbd> | closes the chat bubble |

## Getting started

### Requirements

- **Linux** with a compositor (GNOME and KDE both have one). Wayland sessions work too, through XWayland.
- **[Godot 4.7](https://godotengine.org/download)**, the standard (not .NET) build.
- **[Ollama](https://ollama.com)** with at least one chat model:

  ```bash
  ollama pull qwen2.5:3b     # small and quick; any chat model works
  ```

### Run

```bash
git clone git@github.com:Jarryd-W-Hoffman/desktop-pet.git
cd desktop-pet
godot --path .                                   # Ollama on 127.0.0.1:11434
OLLAMA_HOST=127.0.0.1:11436 godot --path .       # or any other Ollama
```

Mochi appears at the bottom right of your screen, waves, and says hello. Click it to chat.

By default Desktop Pet picks the **smallest** local model it finds (fastest replies, least memory). Choose another from the right-click menu; your choice is remembered. Thinking models like qwen3 are called with `think: false`, so answers start straight away.

## How it works

```mermaid
flowchart LR
    subgraph Window["transparent, always-on-top window (X11)"]
        Pet["Pet<br/>Mochi, drawn every frame"]
        Panel["ChatPanel<br/>speech bubble"]
        Note["note<br/>Hi! / I answered you"]
    end
    Main["main.gd<br/>walk · drag · fall · sleep · menu"] --> Window
    Main -- "window_set_mouse_passthrough()" --> X11[("X server")]
    Panel -- "submitted" --> Main
    Main -- "chat()" --> Ollama["ollama.gd<br/>HTTPClient + NDJSON"]
    Ollama -- "token by token" --> Panel
    Ollama <--> Server[("Ollama /api/chat")]
```

Desktop Pet is a small, borderless, transparent window that's always on top. Rather than covering the whole screen, it's just big enough for Mochi and its chat bubble, and it moves along the bottom of the screen. Everything outside Mochi (and the bubble, when it's open) is **click-through**, so it never gets in your way:

<p align="center">
    <img src="docs/images/hitbox.png" alt="The Desktop Pet window shown with debug outlines: the dashed window edge, Mochi's click area in green and the orange shape that catches the mouse; with the chat open, the bubble joins it. Everything else in the window is click-through." width="600">
</p>

```text
every frame:
  catch the mouse inside = menu open  -> the whole window
                           chat open  -> the bubble + Mochi below it
                           otherwise  -> an octagon around Mochi
  if that shape changed: DisplayServer.window_set_mouse_passthrough(shape)
```

Mochi is one outline of 96 points that's squashed, stretched, wobbled and bent every frame, then filled with triangles and shaded like jelly. Two springs make it feel physical:

```text
squish spring  (press, landings)    0 = rest, 1 = puddle, below 0 = stretched tall
  target = pressed ? 0.35 : just landed ? how hard : 0
  stiff and well damped going down (a splat), soft and bouncy coming back (a spring)

drag spring    (while you hold it)  where Mochi's weight is, relative to your pointer
  each frame:  lag -= how far the window moved       # the weight stays behind
               lag springs back toward a small sag  # and overshoots, so it wobbles
  each point of the outline moves by lag × (how far it is from where you grabbed it)
```

<p align="center">
    <img src="docs/images/wireframe.png" alt="Mochi's wireframe: the outline points in orange and the triangles of its jelly shading, at rest, squished into a puddle, and stretched while dragged up fast." width="900">
</p>

[How Mochi is drawn](docs/manual/04-how-mochi-is-drawn.md) goes through all of it, with the maths.

## Your settings on disk

Desktop Pet keeps your choices in Godot's user folder, `~/.local/share/godot/app_userdata/Desktop Pet/settings.cfg`:

```ini
[settings]
model="qwen2.5:3b"   ; the model you chose (if it's gone, the smallest one is used)
pet_size=1           ; 0 small · 1 medium · 2 large
text_size=1
pet="Slime"          ; which pet, once there's a choice
slime_color="Strawberry"   ; each kind of pet keeps its own colour…
slime_name="Bubbles"       ; …and name (empty = its own name, Mochi)
```

Chats aren't saved: closing Desktop Pet forgets the conversation.

## How it's built

| Layer | Technology |
| --- | --- |
| Engine | [Godot 4.7](https://godotengine.org), GL Compatibility renderer |
| Language | GDScript, fully typed |
| Pets | `Pet` base class plus one script per pet, drawn with `CanvasItem` and `RenderingServer` triangle arrays |
| AI | [Ollama](https://ollama.com) `/api/chat`, streamed over Godot's `HTTPClient` |
| Window | X11 (XWayland on Wayland): borderless, transparent, always on top, mouse passthrough |
| Tests | A headless Godot test runner, `tests/run_tests.gd` |

The code keeps **pure logic** (streaming, model choice, click shapes, conversation trimming) in small static classes in `scripts/core/`, so it can be tested without a window. `main.gd` handles the window and behaviour, `pet.gd` and `slime.gd` the pet, `chat_panel.gd` the bubble and `ollama.gd` the network.

```text
desktop-pet/
├── project.godot          ← window flags, X11 driver, 30 fps cap
├── main.tscn
├── art/icon.svg
├── scripts/
│   ├── main.gd            ← window, walking, dragging, falling, sleep, menu, chat flow
│   ├── pet.gd             ← what every pet shares: moods, squish and drag springs, hearts, z's
│   ├── slime.gd           ← Mochi: outline, shading, face, poses
│   ├── chat_panel.gd      ← the speech bubble
│   ├── ollama.gd          ← streaming client
│   └── core/              ← pure helpers: ndjson, models, passthrough, conversation
├── tests/
│   ├── run_tests.gd       ← headless tests (255 checks)
│   └── live_chat.gd       ← smoke test against a real Ollama
├── tools/screenshots.py   ← regenerates every image in docs/
└── docs/
    ├── images/
    └── manual/
```

### Why Godot?

Honestly, a game engine isn't the obvious choice for a desktop assistant. Desktop Pet started as a question ("could Godot do a character that's always on screen?") and the answer turned out to be yes, with some caveats.

**What you'd normally reach for:** Electron or Tauri with a transparent window and a canvas, or a native toolkit. They have more guides for desktop features like tray icons, notifications and global shortcuts.

**The trade-offs:**

- **Wayland:** Wayland doesn't let apps place their own windows or keep them on top, so Desktop Pet runs through XWayland. It works on GNOME and KDE, but it's not native Wayland.
- **High-resolution screens:** on GNOME with native XWayland scaling, Godot draws at raw pixel size. That's why the pet and text sizes are settings.
- **Desktop features:** Godot has no built-in tray icon or global shortcuts on Linux; they'd need extra work.

**Why it's a good fit anyway:**

- **Drawing and animation are what it's for.** A frame loop, a canvas API, triangle arrays, springs at 240 Hz: Mochi's jelly would be much harder in a web view.
- **Transparent, click-through windows** are one project setting and one function call (`window_set_mouse_passthrough`).
- **Small and self-contained:** one engine binary, about 1,900 lines of GDScript, no node_modules.
- **GDScript, not C#:** C# would need the .NET build of Godot and ship the .NET runtime, adding memory and start-up time to something that runs all day, with no gain at this size.

## Development

```bash
godot --headless --path . -s tests/run_tests.gd              # all tests (255 checks)
OLLAMA_HOST=127.0.0.1:11436 godot --headless --path . -s tests/live_chat.gd   # ask a real model who it is
python3 tools/screenshots.py                                 # regenerate every image in docs/
```

The tests cover:
- **Every script compiles.**
- **Every pet** builds, poses in every mood at every size facing both ways, squishes, is dragged at full stretch in eight directions, and stays inside its bounds the whole time.
- **Streaming:** NDJSON split across chunks, including a multibyte character split in two.
- **Model choice**, **conversation trimming**, the **system prompt** and the **click-through shapes**.

| Debug flag (after `--`) | What it does |
| --- | --- |
| `--mood=idle\|walk\|listen\|think\|talk\|wave\|happy\|held\|fall\|sleep` | show one mood |
| `--demo` | open the chat with a sample conversation |
| `--drop[=px]` · `--squish` · `--press[=s]` | lift and drop · big squish · press and hold |
| `--drag=vx,vy` | grab it by the top and move it at that speed for 0.4 s |
| `--wireframe` · `--show-hitbox` | show the outline and triangles · the window, click area and passthrough |
| `--menu` · `--rename` | open the right-click menu · the rename box |
| `--color=strawberry` · `--name=Bubbles` | a colour or name for this run only |
| `--pet-size=0..2` · `--text-size=0..2` · `--pet=slime` · `--facing=left` · `--no-wander` | sizes, pet, direction, stay put |
| `--shot=file.png --wait=s` | save a screenshot after `s` seconds, then quit |

`tools/screenshots.py` uses those flags to take every picture in this README and the manual from real runs. It makes the windows unfocusable first, so they can't capture your typing.

### Contributing

Pull requests are welcome.
- Work on a feature branch and keep commits small.
- Sign off every commit (`git commit -s`), per the [Developer Certificate of Origin](https://developercertificate.org).
- Each change comes with tests, and `tests/run_tests.gd` should pass before you open a PR. If it changes how something looks, run `tools/screenshots.py` too.

## License

No license has been chosen yet; until then, all rights are reserved.
