# Perch

A desktop buddy built in Godot 4.7. Perch is a little vector giraffe that lives on the bottom edge of your
screen. It wanders around, waves hello, lies down for a nap when you leave it alone, and opens a chat bubble when you click it.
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

Perch is drawn in one layered SVG, [`art/giraffe.svg`](art/giraffe.svg), traced over the big "Idle" giraffe in
the concept sheet `art/source/giraffe-vector-sheet.png` (the SVG uses that drawing's coordinates and faces
left like it does). The look comes from one continuous silhouette: the neck flows into the chest and the
mane into the back, the near legs blend into the body with only short inner lines, and spots and cel
shading are clipped to each part with `clipPath`. Each top-level `<g id="…" data-pivot="x,y">` is a moving part.
`SvgParts.split()` turns every part into its own little SVG, which is rasterised at the current giraffe
size (so it stays sharp at any scale). `Image.fix_alpha_edges()` then bleeds the edge colours outward, so
overlapping parts don't show thin dark seams. The parts are then hung on a rig and rotated around their pivots:

```mermaid
flowchart TD
  root["rig (scaled, mirrored to face left)"] --> legs["4 legs"]
  root --> body
  body --> tail["tail (drawn behind body)"]
  body --> neck
  neck --> head
  head --> eyes["eyes_open / eyes_closed / eyes_happy"]
  head --> mouth["mouth / mouth_open"]
```

```text
every frame, per mood:
  idle    breathe, gentle neck and head bob, tail swish, blink or sway now and then
  walk    diagonal leg pairs swing (sin), body bobs, tail follows
  listen  curious head tilt          think   head tilts, eyes look up
  talk    mouth flaps                wave    front leg lifts and waves
  happy   hops, ^ ^ eyes, hearts     held    legs dangle, tail wags
  sleep   lies down with legs tucked, head droops, Zzz
  eyes_open shifts toward the mouse pointer
```

Edit the SVG in Inkscape or by hand. Keep the group ids and pivots, and don't nest groups inside a part.
`godot --headless --path . -s tools/render_svg.gd -- art/giraffe.svg out.png 3` renders a preview.

## How it works

```mermaid
flowchart LR
  subgraph Window["transparent window (X11), sized to giraffe + bubble"]
    Buddy["Buddy<br/>SVG rig"]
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
tools/shots.sh                                                              # README screenshots
tools/shots.sh /tmp/out idle walk:--facing=left sleep                       # one PNG per mood
```

Other debug flags: `--mood=sleep|think|talk|wave|happy|walk`, `--facing=left`, `--no-wander`.
`tools/shots.sh` opens real windows, but it makes them unfocusable (through a temporary `override.cfg`)
so they can't capture your typing.

## Ideas for next steps

- Voice: `AudioEffectCapture` → whisper.cpp for input, Piper for output
- Reminders and timers ("nudge me at 3pm") with a small local helper service for tools
- Persisted chat history and memory
- Tray icon / hide from the taskbar
