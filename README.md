# Perch

A desktop buddy built in Godot 4.7. Perch is a small round bird that lives on the bottom edge of your
screen. It wanders around, falls asleep when you leave it alone, and opens a chat bubble when you click it.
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
- **Right-click** to pick a model, clear the chat, or quit.

By default Perch picks the smallest local model it finds (fastest replies, least RAM). Your choice is
saved in `user://perch.cfg`. Thinking models like qwen3.x are called with `think: false` so replies start
straight away.

## How it works

```mermaid
flowchart LR
  subgraph Window["380×460 transparent window (X11)"]
    Buddy["Buddy<br/>drawn with _draw()"]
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
it is a small window that physically moves along the bottom edge. That keeps compositing cheap.
**Mouse passthrough** makes everything except the bird (and the bubble, when open) click-through:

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

## Development

```sh
godot --headless --path . -s tests/run_tests.gd             # unit tests (NDJSON, model pick, passthrough, ...)
OLLAMA_HOST=127.0.0.1:11434 godot --headless --path . -s tests/live_chat.gd   # smoke test against real Ollama
godot --path . -- --demo --shot=docs/images/chat.png --wait=1.5             # README screenshots
```

Other debug flags: `--mood=sleep|think|talk`, `--no-wander`.

## Ideas for next steps

- Voice: `AudioEffectCapture` → whisper.cpp for input, Piper for output
- Reminders and timers ("nudge me at 3pm") with a small local helper service for tools
- Persisted chat history and memory
- Tray icon / hide from the taskbar
