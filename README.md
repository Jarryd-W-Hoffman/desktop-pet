# Perch

Perch is a desktop pet app built in Godot 4.7. Its first pet is Mochi, a little jelly slime that lives on the
bottom edge of your screen. It hops around, waves hello, melts into a puddle for a nap when you leave it alone, and opens a chat bubble when you click it.
It talks to a local [Ollama](https://ollama.com) model, so nothing leaves your machine.

| Saying hello | Chatting | Asleep |
| --- | --- | --- |
| ![hello](docs/images/hello.png) | ![chat](docs/images/chat.png) | ![sleep](docs/images/sleep.png) |

## Run it

```sh
godot --path .                                   # Ollama on 127.0.0.1:11434
OLLAMA_HOST=127.0.0.1:11436 godot --path .       # or any other Ollama
```

- **Left-click** your pet to open or close the chat (press and hold to squish it). **Esc** closes it.
- **Drag** your pet anywhere, or **throw** it: it flies, bounces off the screen edges and floor, and slides to a stop.
- **Right-click** to pick a model, change the pet and text size, clear the chat, or quit.

By default Perch picks the smallest local model it finds (fastest replies, least RAM). Your choice is
saved in `user://perch.cfg`. Thinking models like qwen3.x are called with `think: false` so replies start
straight away.

## The pet

Pets are code, not sprites. [`scripts/pet.gd`](scripts/pet.gd) holds what every pet shares (moods,
blinking, the landing squash, hearts, the sleepy "z"s, the ground shadow), and each pet is a subclass
that draws itself and poses for the current mood.

```mermaid
flowchart TD
  Pet["Pet (pet.gd)<br/>moods · flash · land · hearts · z's · shadow"] --> Slime["Slime (slime.gd)"]
  Pet -.-> More["your next pet"]
  Main["main.gd PETS list"] -- "load + new()" --> Slime
```

The slime is drawn from scratch every frame with `CanvasItem` calls. Its body is one outline: a mochi
shape with a round dome and a flat, planted bottom. That outline gets squashed, stretched, sheared and
wobbled. Arms and the drip on top are **bumps pushed out of the same outline**, so they melt into the body
with no seams:

```text
for each of 96 points around the body:
  p = dome on top, flat sag underneath
  p += wobble(angle, time) * how far up the body it is   # the bottom stays put
  for each bump (drip, waving arm, happy arms):
    p += outward * length * cos-shaped falloff near the bump's angle
  p = squash/stretch, lean, hop, mirror for facing, scale
fill: triangle fan from a light spot top-left -> mid ring -> edges (deeper toward the bottom)
then: shine streak + dot, ink outline, face (eyes follow the mouse)
```

| mood | slime |
| --- | --- |
| idle | breathes, wobbles, sways now and then |
| walk | little hops: stretched in the air, squashed on landing |
| think / listen | leans back and looks up / leans in |
| talk, wave, happy | mouth flaps; an arm pops out and waves; hops with both arms up and hearts |
| sleep | melts into a puddle, eyes closed, z's |
| held | stretches and jiggles |

### The squish

Hard landings (and pressing on the pet) run a spring in `Pet`: `_squish` is 1 when flat as a puddle, 0 at
rest and negative when stretched tall. The spring is stiff and well damped going down, so it splats
instead of easing in. Coming back up it's soft and bouncy, so it overshoots into a tall stretch with a
little pop off the ground, then wobbles to a stop. All of that comes from the spring, with no keyframes.

```text
squish(strength):  hold flat at `strength` for 0.05–0.26 s, kick the spring downward
every frame (240 Hz substeps):
  target = pressed ? 0.35 : holding ? strength : 0
  k, damping = target > 0 ? (480, 0.8) : (210, 0.2)        # splat vs. spring
  v += (-k * (x - target) - c * v) * dt;  x += v * dt
slime: x > 0  -> flatter and wider, ripples, arms melt in, > < eyes when x > 0.55
       x < 0  -> taller and thinner, pops up to 10 px, ^ ^ eyes
```

Timeline of a full squish: flat by 0.1 s, held until 0.35 s, tallest at about 0.55 s, settled by about 1.2 s.

### Adding a pet

1. Make `scripts/<name>.gd` with `extends Pet`, and call `super()` first in `_init()`.
2. Draw into `_body`, and override `_pose(mood)`, `local_bounds()`, `_head_pos()` and `_shadow_radius()`.
3. Give it a `pet_name` and a `description` in `_init()`. The system prompt is built from them
   ("You are Mochi, a small, squishy, mint-green jelly slime…"), and the chat header, input and greeting
   use the name. Switching pets starts a fresh chat.
4. Add it to `PETS` in `scripts/main.gd`. Once there's more than one, the right-click menu offers a choice
   (saved in `user://perch.cfg`, or `-- --pet=name`).

`tests/run_tests.gd` builds every pet in `PETS`, runs it through every mood, size and facing, and checks
that it stays inside its bounds.

## How it works

```mermaid
flowchart LR
  subgraph Window["transparent window (X11), sized to pet + bubble"]
    Buddy["Pet<br/>procedural drawing"]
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
it is a window just big enough for the pet and the largest bubble, and it physically moves along the
bottom edge. That keeps compositing cheap.
**Mouse passthrough** makes everything except the pet (and the bubble, when open) click-through:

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

### Throwing

While you drag, Perch samples the pointer on every mouse-motion event. On release, a least-squares fit over
the last 0.1 s becomes the throw, so one jittery sample can't fling the pet across the screen. If you stopped
moving before letting go, it just drops. From then on the *window* is the physics body
([`scripts/core/toss.gd`](scripts/core/toss.gd)), stepped at a fixed 240 Hz so it moves the same at any frame
rate. The walls are the pet's own body (`hit_box()`) against the screen edges, not the bigger window, so the
window can hang off-screen (X11 allows that). Perch runs at 30 fps while idle to save power and at 60 fps while
dragging or flying.

It's tuned for a slime: heavy, and it splats rather than ricochets.

```text
every 1/240 s while flying:
  on the floor and still?  slide: vx -> 0 by friction
  otherwise                vy += gravity (6500 px/s²); v *= air drag
  pos += v * dt
  hit a side   -> vx = -vx * 0.18, vy *= 0.45     pet.hit_wall(speed, side)   # presses flat against it
  hit the top  -> vy =  |vy| * 0.3
  hit floor    -> fast: vy = -vy * 0.28 (small bounce), vx *= 0.6; slow: land   pet.land(speed)
  resting when on the floor with no bounce and |vx| < 15
```

The pet also gets `velocity`, and the slime stretches along it. Opening the chat slides the window back on
screen so the bubble fits.

### Linux / Wayland

Wayland doesn't let apps position their own windows or keep them on top, so `project.godot` forces the
X11 driver (`display_server/driver.linuxbsd="x11"`). Under a Wayland session this runs through XWayland.
A compositor is needed for transparency (GNOME and KDE both have one).

On a HiDPI screen with GNOME's `xwayland-native-scaling`, X11 apps get raw physical pixels and Godot
doesn't scale itself. That's why the pet and text sizes are menu settings rather than fixed (stored in
`user://perch.cfg`; override them with `-- --pet-size=0..2 --text-size=0..2`).

## Development

```sh
godot --headless --path . -s tests/run_tests.gd             # unit tests (NDJSON, model pick, passthrough, ...)
OLLAMA_HOST=127.0.0.1:11434 godot --headless --path . -s tests/live_chat.gd   # smoke test against real Ollama
tools/shots.sh                                                              # README screenshots
tools/shots.sh /tmp/out idle walk:--facing=left sleep                       # one PNG per mood
```

Other debug flags: `--mood=sleep|think|talk|wave|happy|walk`, `--facing=left`, `--no-wander`, `--pet=slime`,
`--throw=vx,vy` (throws the pet from mid-screen and prints each bounce), `--squish`.
`tools/shots.sh` opens real windows, but it makes them unfocusable (through a temporary `override.cfg`)
so they can't capture your typing.

## Ideas for next steps

- Voice: `AudioEffectCapture` → whisper.cpp for input, Piper for output
- Reminders and timers ("nudge me at 3pm") with a small local helper service for tools
- Persisted chat history and memory
- Tray icon / hide from the taskbar
