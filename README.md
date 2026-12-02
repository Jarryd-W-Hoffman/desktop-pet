<h1 align="center">🫧 Desktop Pet</h1>

<p align="center">
    <strong>A desktop pet that lives on the bottom of your screen and chats through a local AI model.</strong><br>
    Meet Mochi, a little jelly slime (or Wisp, a little ghost). It hops about, naps when you leave it alone, giggles when you tickle it,<br>
    reads the files you drop on it, reminds you to stretch, and answers your questions, out loud if you like, without anything leaving your computer.
</p>

<p align="center">
    <img src="https://img.shields.io/badge/Godot-4.7-478cbf" alt="Godot 4.7">
    <img src="https://img.shields.io/badge/GDScript-typed-478cbf" alt="Typed GDScript">
    <img src="https://img.shields.io/badge/platform-Linux%20(X11%20·%20Wayland)-6366f1" alt="Linux, X11 and Wayland">
    <img src="https://img.shields.io/badge/AI-Ollama%2C%20local-22c55e" alt="Local AI through Ollama">
    <img src="https://img.shields.io/badge/tests-740%20checks-22c55e" alt="740 test checks">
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

- **A companion, not a window.** Desktop Pet has no window frame and no title bar. Mochi sits on the bottom edge of your screen (or on top of your windows), above everything else, and the rest of the screen stays clickable.
- **Private by default.** Mochi talks to [Ollama](https://ollama.com) on your own machine, and listens and speaks with local tools too. Your questions, files and voice never leave it.
- **Alive, not animated.** Mochi isn't a sprite sheet. It's drawn from scratch every frame, so it can squash, stretch, wobble and react to exactly how you handle it.
- **Actually helpful.** Drop a file on it to have it read, ask about whatever you just copied, or ask it to remind you about something in twenty minutes. It remembers what you tell it about yourself.
- **Built to grow.** Every pet shares one small base class. Wisp the ghost is a single script that reshapes Mochi's body.

## Features

> 📖 **New to Desktop Pet?** The [user manual](docs/manual/README.md) covers everything step by step, with diagrams of how each part works.

### 🫧 Meet Mochi

Mochi is a jelly slime with a little drip on top. It has a mood for everything it does, and its eyes follow your pointer around the screen.

<p align="center">
    <img src="docs/images/moods.png" alt="Ten moods of Mochi: idle, walk, listen, think, talk, wave, happy (with floating hearts), held, fall (wide eyes, a gasp and speed lines) and sleep (melted into a puddle, with z's)." width="900">
</p>

- **Idle:** breathes, wobbles gently, blinks and sways now and then.
- **Wandering:** every so often it hops off somewhere along the bottom of the screen, turns around, or heads over to the next screen.
- **Napping:** leave it alone for two minutes and it melts into a sleepy puddle. Click to wake it.
- **Reacting:** it waves hello, leans in while you type, looks up while it thinks, chatters while it answers, and bounces with hearts when it's done.

### 🤗 Play with it

- **Stroke it** slowly with the pointer and it closes its eyes happily, with hearts. **Rub it fast** and it giggles: *"Hehe, that tickles!"*
- **Double-click** and it jumps.
- **Wave the pointer** quickly along the bottom of the screen and it may chase it, hopping after it, and pounce if it catches it.
- **Day and night:** it says good morning, good afternoon or *"You're up late!"*, yawns at night and naps sooner, and greets you the first time it wakes each morning. The model knows the time too.
- **Sitting on windows:** now and then it hops up and sits on top of a window, rides along when you move it, and drops back down when you close it.

<p align="center">
    <img src="docs/images/petting.png" alt="Three Mochis: left alone it looks around; stroked slowly it closes its eyes contentedly with hearts floating up; rubbed fast it squeezes its eyes shut, waves its arms and says: Hehe, that tickles!" width="62%">
</p>

<p align="center">
    <img src="docs/images/perching.png" alt="Two frames: Mochi on the floor in front of an app window, then sitting on that window's top edge." width="70%">
</p>

### 🤲 Pick it up

Mochi is made of jelly, and it acts like it.

- **Press and hold** to squish it down. Let go and it springs back up.
- **Drag it** around and it stretches behind your pointer: pull it up and it hangs down, flick it sideways and it smears the other way. Stop, and it wobbles back into shape. Drag it onto another screen and it lives there now.
- **Let go** in mid-air and it falls, eyes wide, arms flapping. It splats into a puddle when it lands, then springs back up.

<p align="center">
    <img src="docs/images/drag.png" alt="Mochi being dragged: held still it sags a little; dragged up slowly it stretches a bit, dragged up fast it stretches long; dragged down it squashes; dragged left fast it smears to the right; dragged up and right it trails down and left." width="900">
</p>

### 💬 Chat

- **Click Mochi** to open its chat bubble. Type, press <kbd>Enter</kbd>, and the answer streams in word by word, with code shown as code.
- **Short and useful:** answers are kept to a few sentences to fit the bubble, unless you need more (code, steps).
- **It knows who it is:** its name, its colour, what it's wearing, and the personality you picked (Cheerful, Calm, Sarcastic or Nerdy).
- **Chats are kept:** close Desktop Pet and pick up where you left off. **New chat** starts afresh, and **Recent chats** brings back any of the last ten.

### 📎 Hand it things

- **Drop a file** on Mochi and it gulps it down and sums it up; then ask whatever you like about it. It reads text and code, PDFs (with `pdftotext`) and, with a vision model, pictures.
- **Copied something?** Right-click ▸ **Help with copied text**, or just **middle-click** Mochi with some text highlighted.

<p align="center">
    <img src="docs/images/drop-file.png" alt="A text file of standup notes dropped on Mochi, who summarises it in the chat bubble." width="42%">
    <img src="docs/images/clipboard.png" alt="Mochi explaining a copied Python error, with the code in its answer shown in a monospace font on a tinted background." width="42%">
</p>

### ⏰ Reminders and timers

Just ask: *"remind me to stretch in 20 minutes"*, *"what reminders do I have?"*, *"cancel the stretch one"*. Mochi uses the model's tool calling to set them, so they're exact, and keeps them across restarts. When one is due it bounces and waves with the message, sends a desktop notification and plays a chime until you click it. **Reminders ▸** lists them and starts a 25-minute focus timer.

<p align="center">
    <img src="docs/images/reminder.png" alt="Mochi bouncing and waving under a note that says: Time to stretch! (click me)." width="62%">
</p>

### 🎤 Voice

Press the microphone in the chat and talk; Mochi writes down what you said with [whisper.cpp](https://github.com/ggml-org/whisper.cpp) and answers. Turn on **Voice ▸ Read replies aloud** and it speaks its answers with [Piper](https://github.com/rhasspy/piper), or your desktop's speech-dispatcher, starting at the first full stop rather than waiting for the whole answer. It's all local: `tools/get_voice.sh` sets it up.

<p align="center">
    <img src="docs/images/voice.png" alt="The chat bubble while listening: a red stop button beside the text box, which says: Listening… press ■ to stop." width="45%">
</p>

### 🧠 It remembers you

Mention your name, your cat or what you're learning, and Mochi remembers it in every chat after: *"💭 I'll remember: You have a cat named Biscuit"*. Ask it to forget something, or open **Memories ▸** to see everything it knows and click to forget. It's kept in one small file on your computer.

<p align="center">
    <img src="docs/images/memories.png" alt="The Memories submenu: Your name is Sam; You're learning to play the cello; You have a cat named Biscuit; You live in Brisbane; Forget everything; Pick up things I mention." width="34%">
</p>

### 🎵 It notices your computer

Mochi dances when music's playing (and says what song), slumps with heavy eyelids when the battery's low and asks to be plugged in, and breaks a sweat when the computer is working hard. The model knows what's going on too.

<p align="center">
    <img src="docs/images/reacting.png" alt="Three Mochis: dancing with its arms up under the name of the song; slumped and tired asking to be plugged in at 15% battery; and with a sweat drop beside its head saying the computer's working hard." width="90%">
</p>

### ⚙️ Make it yours

- **Colour:** six presets, or **Custom…** for any colour on a colour wheel; the shading is worked out from the one colour you pick.
- **Accessories:** a bow, a leaf sprout, a top hat or glasses. They squish, stretch and wobble with it.
- **Name and personality:** rename it, and choose how it talks.
- **Sizes** for high-resolution screens, for both the pet and the chat text.
- **Start on login**, and turn off **Sit on windows** or **React to my computer** if you'd rather it didn't.

<p align="center">
    <img src="docs/images/colours.png" alt="Mochi in six colours: mint, strawberry, blueberry, lemon, peach and grape." width="900">
</p>

<p align="center">
    <img src="docs/images/accessories.png" alt="Mochi wearing a bow, a leaf sprout, a top hat and glasses; squished flat in its top hat; and stretched tall while dragged, the sprout on top." width="900">
</p>

<p align="center">
    <img src="docs/images/color-picker.png" alt="The colour wheel open above a turquoise Mochi, with a hex box and a Done button." width="30%">
    <img src="docs/images/menu.png" alt="The right-click menu with the Personality submenu open: Cheerful, Calm, Sarcastic and Nerdy." width="30%">
</p>

### 👻 More pets

**Wisp** is a little ghost that floats above the floor with a rippling hem. Pick it from Right-click ▸ **Pet**; each pet keeps its own colour, name, accessory and personality. Pets are subclasses of `Pet`, so a new one only has to draw itself. See [Making a pet](docs/manual/08-making-a-pet.md).

<p align="center">
    <img src="docs/images/ghost.png" alt="Wisp the ghost: floating, happy with hearts, waving, thinking, asleep on the floor, and stretched while dragged." width="900">
</p>

## User manual

The features above are the short version. The **[user manual](docs/manual/README.md)** takes each part in turn: what it does, a diagram of how it works, screenshots, and step-by-step instructions, with tips at the end.

| | | |
| --- | --- | --- |
| [Getting started](docs/manual/01-getting-started.md) | [Meet Mochi](docs/manual/02-meet-mochi.md) | [Picking Mochi up](docs/manual/03-picking-mochi-up.md) |
| [How Mochi is drawn](docs/manual/04-how-mochi-is-drawn.md) | [Chatting](docs/manual/05-chatting.md) | [Settings](docs/manual/06-settings.md) |
| [The window](docs/manual/07-the-window.md) | [Making a pet](docs/manual/08-making-a-pet.md) | [Development](docs/manual/09-development.md) |
| [Playing with Mochi](docs/manual/10-playing.md) | [Helping out](docs/manual/11-helping-out.md) | [Voice](docs/manual/12-voice.md) |
| [Remembering you](docs/manual/13-remembering.md) | | |

## Controls

| Do this | And Mochi… |
| --- | --- |
| **Click** | opens or closes the chat bubble (wakes up, if it was asleep; stops a reminder, if one's going off) |
| **Double-click** | jumps |
| **Stroke it slowly** · **rub it fast** | closes its eyes happily · giggles |
| **Press and hold** | squishes down, then springs back up when you let go |
| **Drag** | stretches and wobbles behind your pointer |
| **Let go in mid-air** | falls, splats and springs back up |
| **Middle-click** | helps with the text you've highlighted |
| **Drop a file on it** | reads it and sums it up |
| **Right-click** | opens the menu |
| 🎤 in the bubble | listens; press ■ when you're done |
| <kbd>Enter</kbd> in the bubble | sends your message |
| <kbd>Esc</kbd> | closes the chat bubble |

## Getting started

### Install

Download `desktop-pet-<version>-linux-x86_64.tar.gz` from the [releases](https://github.com/Jarryd-W-Hoffman/desktop-pet/releases), then:

```bash
tar xzf desktop-pet-*-linux-x86_64.tar.gz
cd desktop-pet-*-linux-x86_64
./install.sh              # into ~/.local, with a launcher entry; ./install.sh --uninstall removes it
./get_voice.sh            # optional: talking and listening (about 250 MB)
```

You also need **[Ollama](https://ollama.com)** with at least one chat model:

```bash
ollama pull qwen2.5:3b     # small and quick, and can set reminders; any chat model works
```

### Run from source

You'll need **[Godot 4.7](https://godotengine.org/download)** (the standard build, not .NET):

```bash
git clone git@github.com:Jarryd-W-Hoffman/desktop-pet.git
cd desktop-pet
godot --path .                                   # Ollama on 127.0.0.1:11434
OLLAMA_HOST=127.0.0.1:11436 godot --path .       # or any other Ollama
```

Mochi appears at the bottom right of your screen, waves, and says hello. Click it to chat.

By default Desktop Pet picks the **smallest** local model it finds (fastest replies, least memory). Choose another from the right-click menu; your choice is remembered. Thinking models like qwen3 are called with `think: false`, so answers start straight away.

**Optional extras**, used when they're installed: `pdftotext` (PDFs), `notify-send` and `canberra-gtk-play` (reminders), `xprop` and `xwininfo` (sitting on windows), `pw-record` or `arecord` (voice).

## How it works

```mermaid
flowchart LR
    subgraph Window["transparent, always-on-top window (X11)"]
        Pet["Pet<br/>Mochi or Wisp, drawn every frame"]
        Panel["ChatPanel<br/>speech bubble + mic"]
        Note["note<br/>Hi! / reminders"]
    end
    Main["main.gd<br/>walk · drag · perch · sleep · menu"] --> Window
    Main -- "window_set_mouse_passthrough()" --> X11[("X server")]
    Spy["WindowSpy<br/>xprop · xwininfo"] -- "a window to sit on" --> Main
    Panel -- "submitted" --> Main
    Voice["Voice<br/>pw-record → whisper.cpp<br/>Piper → speakers"] <--> Main
    Main -- "chat() + tools" --> Ollama["ollama.gd<br/>HTTPClient + NDJSON"]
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

### Reminders: the model calls a tool

Reminders aren't guessed from the reply text. Models that can call tools (Ollama reports it in `/api/show`) are offered three: `set_reminder`, `list_reminders` and `cancel_reminder`. Desktop Pet runs the call and sends back the result, and the model answers in its own words:

```mermaid
sequenceDiagram
    participant You
    participant Pet as Desktop Pet
    participant M as Model (Ollama)
    You->>Pet: remind me to stretch in 20 minutes
    Pet->>M: chat(history, tools = [set_reminder, list_reminders, cancel_reminder])
    M-->>Pet: tool_calls: set_reminder({message: "stretch", in_minutes: 20})
    Pet->>Pet: save to reminders.json, due 10:52
    Pet->>M: tool result: "Reminder set in 20 min: stretch"
    M-->>Pet: I'll remind you to stretch at 10:52!
    Note over Pet: at 10:52: note, bounce, notification, chime
```

### Remembering you: a second, narrow question

Small models rarely call a `remember` tool on their own mid-chat. So after a reply, if your message said something about you, Desktop Pet asks the model one narrow question with [structured outputs](https://ollama.com/blog/structured-outputs) and a few worked examples, then keeps only the facts that are really in what you wrote:

```mermaid
sequenceDiagram
    participant You
    participant Pet as Desktop Pet
    participant M as Model (Ollama)
    You->>Pet: My cat Biscuit just knocked my tea over.
    Pet->>M: chat(…)
    M-->>Pet: Oh no! …
    Note over Pet: mentions "my": worth asking
    Pet->>M: extract: lasting facts? format {"facts": [string]}
    M-->>Pet: {"facts": ["The user has a cat named Biscuit"]}
    Pet->>Pet: grounded? "Biscuit" and "cat" are in the message: save
    Note over Pet: every chat after: in the system prompt
```

[Remembering you](docs/manual/13-remembering.md) has the details, including why the grounding check is needed.

### Sitting on windows

```text
every 6-16 s when it's idle on the floor, 1 in 4 times:
  ask X11 for the windows (on a thread):  xprop _NET_CLIENT_LIST_STACKING, xwininfo per window
  keep the ones that are normal, visible, wide enough, with room above, and not us
  choose the active one, else the topmost  ->  hop up in an arc onto its top edge
while sitting, every 0.5 s:  where's that window now?
  moved   -> ride along           closed or minimised -> fall to the floor
```

It only sees X11 windows, so on Wayland it sits on apps running through XWayland.

## Your settings on disk

Desktop Pet keeps everything in Godot's user folder, `~/.local/share/godot/app_userdata/Desktop Pet/`:

| File | What's in it |
| --- | --- |
| `settings.cfg` | your choices (below) |
| `chats.json` | the current chat and the last ten (text only; pictures aren't saved) |
| `reminders.json` | reminders that haven't gone off yet |
| `memories.json` | what it remembers about you (Memories ▸ to see or forget) |

```ini
[settings]
model="qwen2.5:3b"          ; the model you chose (if it's gone, the smallest one is used)
pet_size=1                  ; 0 small · 1 medium · 2 large
text_size=1
pet="Slime"                 ; Slime (Mochi) or Ghost (Wisp)
slime_color="#36d6c3"       ; each kind of pet keeps its own colour (a preset or any #rrggbb)…
slime_name="Bubbles"        ; …name (empty = its own name)…
slime_personality="Calm"    ; …personality…
slime_accessory="Top hat"   ; …and accessory
sit_on_windows=true
react_to_computer=true
learn_about_me=true         ; Memories ▸ Pick up things I mention
speak_replies=false
greeted="2026-12-02"        ; the last morning it said good morning
```

## How it's built

| Layer | Technology |
| --- | --- |
| Engine | [Godot 4.7](https://godotengine.org), GL Compatibility renderer |
| Language | GDScript, fully typed |
| Pets | `Pet` base class plus one script per pet, drawn with `CanvasItem` and `RenderingServer` triangle arrays |
| AI | [Ollama](https://ollama.com) `/api/chat` with tool calling, streamed over Godot's `HTTPClient` |
| Voice | [whisper.cpp](https://github.com/ggml-org/whisper.cpp) (speech in), [Piper](https://github.com/rhasspy/piper) or speech-dispatcher (speech out) |
| Window | X11 (XWayland on Wayland): borderless, transparent, always on top, mouse passthrough |
| Tests | A headless Godot test runner, `tests/run_tests.gd` |
| Builds | GitHub Actions: tests and a Linux package on every PR, a release for every `v*` tag |

The code keeps **pure logic** (streaming, tool calls, reminders, memories, time of day, colours, window parsing, speech, the computer's state) in small static classes in `scripts/core/`, so it can be tested without a window. `main.gd` handles the window and behaviour, `pet.gd`, `slime.gd` and `ghost.gd` the pets, `chat_panel.gd` the bubble, `ollama.gd` the network, `voice.gd` speaking and listening, `window_spy.gd` other windows, and `system_watch.gd` music, the battery and the CPU.

```text
desktop-pet/
├── project.godot          ← window flags, X11 driver, 30 fps cap
├── export_presets.cfg     ← the Linux export
├── main.tscn
├── art/icon.svg
├── scripts/
│   ├── main.gd            ← window, walking, dragging, perching, sleep, menu, chat flow, reminders
│   ├── pet.gd             ← what every pet shares: moods, squish and drag springs, jumps, hearts, z's
│   ├── slime.gd           ← Mochi: outline, shading, face, poses, accessories
│   ├── ghost.gd           ← Wisp: Mochi's body reshaped into a floating ghost
│   ├── chat_panel.gd      ← the speech bubble and mic button
│   ├── ollama.gd          ← streaming client, tool calls, model capabilities
│   ├── voice.gd           ← recording, transcribing, speaking
│   ├── window_spy.gd      ← finds windows to sit on, off the main thread
│   └── core/              ← pure helpers: ndjson, models, conversation, reminders, memories, speech, system_state, xwin, …
├── tests/
│   ├── run_tests.gd       ← headless tests (740 checks)
│   └── live_chat.gd       ← smoke test against a real Ollama
├── tools/
│   ├── screenshots.py     ← regenerates every image in docs/
│   ├── package.sh         ← builds the release tarball
│   └── get_voice.sh       ← sets up Piper and whisper.cpp
├── packaging/install.sh
├── .github/workflows/     ← CI and releases
└── docs/
    ├── images/
    └── manual/
```

### Why Godot?

Honestly, a game engine isn't the obvious choice for a desktop assistant. Desktop Pet started as a question ("could Godot do a character that's always on screen?") and the answer turned out to be yes, with some caveats.

**What you'd normally reach for:** Electron or Tauri with a transparent window and a canvas, or a native toolkit. They have more guides for desktop features like tray icons, notifications and global shortcuts.

**The trade-offs:**

- **Wayland:** Wayland doesn't let apps place their own windows or keep them on top, so Desktop Pet runs through XWayland. It works on GNOME and KDE, but it's not native Wayland, and it can only sit on XWayland windows.
- **High-resolution screens:** on GNOME with native XWayland scaling, Godot draws at raw pixel size. That's why the pet and text sizes are settings.
- **Desktop features:** Godot has no built-in tray icon, notifications or global shortcuts on Linux. Desktop Pet calls small system tools (`notify-send`, `xprop`, `pw-record`) instead, and works without them.

**Why it's a good fit anyway:**

- **Drawing and animation are what it's for.** A frame loop, a canvas API, triangle arrays, springs at 240 Hz: Mochi's jelly would be much harder in a web view.
- **Transparent, click-through windows** are one project setting and one function call (`window_set_mouse_passthrough`).
- **Small and self-contained:** one engine binary, about 5,100 lines of GDScript, no node_modules. The release is a single 74 MB file.
- **GDScript, not C#:** C# would need the .NET build of Godot and ship the .NET runtime, adding memory and start-up time to something that runs all day, with no gain at this size.

## Development

```bash
godot --headless --path . -s tests/run_tests.gd              # all tests (740 checks)
OLLAMA_HOST=127.0.0.1:11436 godot --headless --path . -s tests/live_chat.gd   # ask a real model who it is
OLLAMA_HOST=127.0.0.1:11436 python3 tools/screenshots.py     # regenerate every image in docs/
GODOT=godot tools/package.sh                                 # build dist/desktop-pet-<version>-linux-x86_64.tar.gz
```

The tests cover:
- **Every script compiles.**
- **Every pet** builds, poses in every mood at every size facing both ways, squishes, bounces, wears every accessory, is dragged at full stretch in eight directions, and stays inside its bounds the whole time.
- **Streaming:** NDJSON split across chunks, including a multibyte character split in two.
- **Chat:** model choice, conversation trimming, the system prompt, tool calls, saved chats, markup.
- **Helpers:** reminders and times, time of day, petting strokes, chasing, attachments, colours, screens, X11 window parsing, speech commands and text cleaning, autostart entries, and the click-through shapes.

| Debug flag (after `--`) | What it does |
| --- | --- |
| `--mood=idle\|walk\|listen\|think\|talk\|wave\|happy\|held\|fall\|sleep\|petted\|giggle\|yawn` | show one mood |
| `--demo` · `--listen-demo` | open the chat with a sample conversation · as it looks while listening |
| `--drop[=px]` · `--squish` · `--press[=s]` · `--bounce` | lift and drop · big squish · press and hold · double-click jump |
| `--drag=vx,vy` · `--stroke=slow\|fast` | drag it by the top at that speed · pet it or tickle it |
| `--wireframe` · `--show-hitbox` | show the outline and triangles · the window, click area and passthrough |
| `--menu[=Title]` · `--rename` · `--pick-color` | open the right-click menu (and a submenu) · the rename box · the colour wheel |
| `--pet=slime\|ghost` · `--color=strawberry\|#hex` · `--name=Bubbles` · `--accessory=top-hat` · `--personality=calm` | this run only |
| `--hour=23` · `--remind="text" --remind-in=S` | pretend it's that hour · a reminder S seconds from now |
| `--drop-file=path` · `--clipboard="text"` | as if that file were dropped on it · that text copied |
| `--perch=x,y,w,h\|demo` | pretend there's a window there and hop onto it |
| `--pet-size=0..2` · `--text-size=0..2` · `--facing=left` · `--no-wander` | sizes, direction, stay put |
| `--shot=file.png --wait=s` | save a screenshot after `s` seconds, then quit (and save nothing) |

`tools/screenshots.py` uses those flags to take every picture in this README and the manual from real runs. It makes the windows unfocusable first, so they can't capture your typing.

**CI** runs the tests and builds the Linux package on every pull request (the tarball is attached to the run). **Releases:** push a tag like `v0.2.0` and GitHub Actions tests, packages and publishes a release with the tarball.

### Contributing

Pull requests are welcome.
- Work on a feature branch and keep commits small.
- Sign off every commit (`git commit -s`), per the [Developer Certificate of Origin](https://developercertificate.org).
- Each change comes with tests, and `tests/run_tests.gd` should pass before you open a PR. If it changes how something looks, run `tools/screenshots.py` too.

## License

No license has been chosen yet; until then, all rights are reserved.
