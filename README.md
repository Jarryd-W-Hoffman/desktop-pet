# Perch

A desktop buddy built in Godot 4.7. Perch is a little pixel-art giraffe that lives on the bottom edge of your
screen. It wanders around, waves hello, falls asleep when you leave it alone, and opens a chat bubble when you click it.
It talks to a local [Ollama](https://ollama.com) model, so nothing leaves your machine.

| Saying hello | Chatting | Asleep |
| --- | --- | --- |
| ![hello](docs/images/hello.png) | ![chat](docs/images/chat.png) | ![sleep](docs/images/sleep.png) |

## Run it

```sh
godot --path .                                   # Ollama on 127.0.0.1:11434
OLLAMA_HOST=127.0.0.1:11436 godot --path .       # or any other Ollama
```

- **Left-click** Perch to open or close the chat. **Esc** closes it.
- **Drag** Perch anywhere. Let go and it drops back to the floor.
- **Right-click** to pick a model, change the giraffe and text size, clear the chat, or quit.

By default Perch picks the smallest local model it finds (fastest replies, least RAM). Your choice is
saved in `user://perch.cfg`. Thinking models like qwen3.x are called with `think: false` so replies start
straight away.

## The giraffe

The poses come from one sprite sheet, `art/source/giraffe-sheet.jpeg`. That's a JPEG with the transparency
checkerboard baked in, so `tools/extract_sprites.py` cuts each pose out by flood-filling the light grey
background from the crop edges. Enclosed light areas survive, and specks are dropped. It writes
`art/giraffe/*.png` and `frames.json` (foot anchor and facing for each frame):

```sh
python3 tools/extract_sprites.py   # needs Pillow
```

| Mood | Frames |
| --- | --- |
| idle / listening | `idle`, with an occasional `blink` or `sway` |
| walking | `walk1 → walk2 → walk3 → walk2`, mirrored to walk left |
| thinking / replying | `typing` |
| greeting, opening the chat | `wave` |
| reply finished, being dragged | `happy` |
| asleep | `sleep` (never mirrored, so the Zzz reads correctly) |

## How it works

```mermaid
flowchart LR
  subgraph Window["transparent window (X11), sized to giraffe + bubble"]
    Buddy["Buddy<br/>sprite frames"]
    Panel["ChatPanel<br/>speech bubble"]
  end
  Main["main.gd<br/>walk · drag · fall · sleep"] --> Window
  Main -- "window_set_mouse_passthrough()" --> X11[(X server)]
  Panel -- submitted --> Main
  Main -- chat() --> Ollama["ollama.gd<br/>HTTPClient, NDJSON stream"]
  Ollama -- token --> Panel
  Ollama <--> Server[(Ollama /api/chat)]
```

The window is borderless, always on top and per-pixel transparent. Rather than covering the whole screen,
it is a window just big enough for the giraffe and the largest bubble, and it physically moves along the
bottom edge. That keeps compositing cheap.
**Mouse passthrough** makes everything except the giraffe (and the bubble, when open) click-through:

```text
every frame:
  poly = menu open  -> whole window
         chat open  -> bubble rectangle + body below it
         otherwise  -> octagon around the body
  if poly changed: DisplayServer.window_set_mouse_passthrough(poly)
```

Replies stream token by token. `HTTPRequest` buffers the whole response, so `ollama.gd` polls an
`HTTPClient` each frame and splits the body into NDJSON lines **as bytes**, so an emoji split across two
chunks still decodes:

```text
on chunk: buffer += chunk
          for each "\n" in buffer: parse line -> emit message.content
          keep the unfinished tail for next time
```

### Linux / Wayland

Wayland doesn't let apps position their own windows or keep them on top, so `project.godot` forces the
X11 driver (`display_server/driver.linuxbsd="x11"`). Under a Wayland session this runs through XWayland.
A compositor is needed for transparency (GNOME and KDE both have one).

On a HiDPI screen with GNOME's `xwayland-native-scaling`, X11 apps get raw physical pixels and Godot
doesn't scale itself. That's why the giraffe and text sizes are menu settings rather than fixed (stored in
`user://perch.cfg`; override them with `-- --pet-size=0..2 --text-size=0..2`).

## Development

```sh
godot --headless --path . -s tests/run_tests.gd             # unit tests (NDJSON, model pick, passthrough, ...)
OLLAMA_HOST=127.0.0.1:11434 godot --headless --path . -s tests/live_chat.gd   # smoke test against real Ollama
godot --path . -- --demo --shot=docs/images/chat.png --wait=1.5             # README screenshots
```

Other debug flags: `--mood=sleep|think|talk|wave|happy|walk`, `--no-wander`. Screenshot runs open a real
window, but they never take keyboard focus.

## Ideas for next steps

- Voice: `AudioEffectCapture` → whisper.cpp for input, Piper for output
- Reminders and timers ("nudge me at 3pm") with a small local helper service for tools
- Persisted chat history and memory
- Tray icon / hide from the taskbar
