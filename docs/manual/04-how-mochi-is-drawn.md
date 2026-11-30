# How Mochi is drawn

Mochi has no images. Every frame, [`slime.gd`](../../scripts/slime.gd) builds an outline of 96 points, poses it for the current mood, bends it for the squish and the drag, then fills it with shaded triangles and draws a face on top. This page goes through each step.

![Mochi's wireframe at rest, squished flat, and stretched while dragged up fast: orange outline points, the triangles of the shading, and the blue light centre.](../images/wireframe.png)

You can see this view yourself with `--wireframe` (see [Development](09-development.md)).

## How it works

```mermaid
flowchart LR
    Outline["outline()<br/>96 points: dome + flat bottom<br/>+ wobble + bumps"] --> Pose["_pose(mood)<br/>sets sx, sy, lean, hop,<br/>eyes, mouth, bumps"]
    Pose --> Squish["squish spring<br/>flattens or stretches"]
    Squish --> XF["_xf(point)<br/>squash, lean, hop,<br/>facing, size"]
    XF --> Jelly["_jelly(point)<br/>drag lag, if held"]
    Jelly --> Fill["triangles<br/>light → mid → edge"]
    Fill --> Face["shine, ink outline,<br/>face, speed lines"]
```

Everything is worked out in **rest space** first: Mochi facing right, at size 1, with its feet at (0, 0), 128 px wide and 90 px tall. `_xf()` then moves each point to where it should be on screen.

## The outline

The shape is a circle that's been reshaped: a dome on top and a soft, flat bottom.

```text
for i in 0..95:
  a = 2π × i / 96
  u, v = cos(a), sin(a)                 # v > 0 is the bottom half
  y = v > 0 ? v^0.32 : v                # pushes the bottom half flat
  x = u × 64 × (1 + 0.07 × min(v, 0))   # the top is a touch narrower
  p = (x, -45 + y × 45)

  # Wobble: two slow waves round the edge. None at the bottom, so it stays planted.
  p += outward × (sin(3a + 2.3t) + 0.5 sin(5a - 3.1t)) × wobble × height above the floor

  # Bumps: the drip, arms, and so on
  for each bump (angle, length, width):
    if a is within width of angle:
      p += outward × length × cos(distance / width × 90°)^0.7
```

### Bumps

Bumps are how Mochi grows parts without having any. Each one is a smooth swelling of the outline at an angle:

| Bump | Angle | Length | When |
| --- | --- | --- | --- |
| drip | straight up, swaying ±0.22 rad | 9 px (6 asleep, up to 15 falling) | always |
| waving arm | up and forward, swinging | 30 px | Wave |
| two arms | each side, up | 20 px, flapping | Happy |
| flapping arms | each side | up to 15 px, fast | Fall |

When Mochi squishes, the arms melt back in: `length × max(0, 1 − 1.6 × squish)`.

## Posing

`_pose(mood)` starts from a gentle breathing shape every frame, then each mood changes it:

```text
breathe = sin(2.2t) × 0.025
sx, sy  = 1 - 0.8 × breathe, 1 + breathe    # width and height scale
lean, hop, wobble = 0, 0, 1                 # shear, lift off the ground, edge ripple

match mood:
  Walk:  hop up to 12 px on each step, stretch in the air, squash on landing, lean 0.09
  Sleep: sy ≈ 0.8, sx ≈ 1.13, breathing slowly, eyes closed
  Happy: hop up to 14 px, both arms up, ^ ^ eyes
  Fall:  over 0.35 s ramp to sy × 1.16, sx × 0.91, eyes wide, mouth O, arms flap
  ...

then the squish spring (below), then limits:
  sx in 0.6..1.75,  sy in 0.3..1.38,  hop no higher than 16 px
```

## From rest space to the screen

```text
_xf(p):
  q = (p.x × sx − lean × p.y,  p.y × sy + hop)   # squash, shear, lift
  q.x *= facing                                   # mirror when facing left
  q *= pet_scale                                  # Small, Medium, Large
  if lag ≠ 0: q = _jelly(q)                       # the drag
  return q
```

Because the bottom of the outline sits at y = 0, scaling and leaning leave the feet on the ground. Only `hop` lifts them.

## The squish spring

One number, `squish`, says how flat Mochi is: **0** is normal, **1** is a puddle, **below 0** is stretched tall. A spring moves it toward a target:

```text
target = 0
if pressed:            target = 0.35
if still holding a squish: target = max(target, its depth)

going down (target > 0):  stiffness 480, damping 0.8 × critical   # a quick, solid splat
coming back (target = 0): stiffness 210, damping 0.2 × critical   # a springy bounce

stepped at 240 Hz, whatever the frame rate:
  velocity += (−stiffness × (squish − target) − damping × velocity) × dt
  squish   += velocity × dt
```

A squish of strength `s` (from a landing or `--squish`) holds the puddle for a beat before letting go:

```text
squish(s):
  depth = s
  hold  = 0.05 + 0.3 × max(0, s − 0.3) s     # a full splat holds for about a quarter second
  velocity = max(velocity, 16 × s)            # slams down rather than easing in
```

The pose then reads it:

```text
if squish > 0:                     # flattening
  sy *= 1 − 0.58 × squish          # never flatter than 0.42, so the face still fits
  sx *= 1 + 0.66 × squish
  wobble += 2.5 × squish           # ripples through the puddle
  eyes squeeze shut past 0.55
else:                              # springing up
  sy *= 1 − 0.6 × squish           # taller
  sx *= 1 + 0.45 × squish          # thinner
  hop pops up a little
  eyes go ^ ^ past −0.2
```

Here it is with a full squish, frame by frame:

![A full squish, frame by frame: flat as a puddle at 0.12 s, still flat at 0.3 s, springing up tall at 0.42 s and settling by 1.2 s.](../images/squish.png)

## The drag spring

While you hold Mochi, `lag` is where its weight is compared with where it would be at rest, in pixels. Moving the window pushes the weight the other way; a spring pulls it back.

```text
drag_moved(d):  lag -= d                  # you moved; the weight stayed put

every frame (240 Hz steps):
  target = held ? (0, 10 px) : (0, 0)     # a little sag under its own weight
  lag_velocity += (−230 × (lag − target) − 0.3 × critical × lag_velocity) × dt
  lag += lag_velocity × dt
  lag is kept within 62 px, so a fast flick can't tear it apart
```

Damping of 0.3 of critical means it overshoots and wobbles a few times before it settles. That's what makes it look like jelly.

Then every point of the outline is bent by it:

```text
_jelly(p):
  rel = p − grab point
  w = smoothstep(|rel| / (1.3 × 90 px))   # 0 at your pointer, 1 far from it
  along, across = rel split along and across the lag direction
  thin = min(0.3, |lag| / 64 px × 0.45) × w
  return grab + along + across × (1 − thin) + lag × w
```

So the point under your pointer doesn't move, the far side of Mochi moves the whole `lag`, and it gets thinner across the stretch, like pulled taffy.

## Shading

Godot can fill a polygon, but a bent drag shape can fold in a way its triangulation rejects (it logs `triangulation failed` and draws nothing). So Mochi is filled with **explicit triangles**, in three rings:

```text
light centre  (up and to the left of the middle)   colour #e4fdec
mid ring      55% of the way from it to each edge   colour #8be3b0
edge          the outline itself                    #8be3b0 at the top, toward #38a987 at the bottom

for each of the 96 slices:
  1 triangle  centre → mid[i] → mid[i+1]
  2 triangles mid[i] → mid[i+1] → edge[i+1] → edge[i]
RenderingServer.canvas_item_add_triangle_array(triangles, points, colours)
```

The GPU blends the colours across each triangle, so the jelly looks lit from the top left whichever way Mochi faces. The shine (a streak and a dot) is filled the same way, as a fan from its middle.

On top: a 3.6 px ink outline, then the face.

## The face

| Eyes | Look | When |
| --- | --- | --- |
| open | dark ovals with a highlight, following your pointer | most of the time |
| closed | a gentle curve | blinking, asleep |
| happy | `^ ^` | Held, Happy, springing up |
| squeeze | `> <` | squished past 0.55 |
| wide | white with small pupils | Fall |

| Mouth | Look | When |
| --- | --- | --- |
| smile | a small curve | most of the time |
| open | flaps open and shut, with a tongue | Talk, Wave, Happy, Held |
| o / O | small / big round | Think / Fall |
| sleep | tiny and soft | Sleep |

The face sits 10 px toward the way Mochi faces, and goes through `_xf()` like everything else, so it squashes, leans and stretches with the body.

## Tips

- **Tweaking the look?** Run with `--wireframe --pet-size=2` to see the points and triangles.
- **Changing a spring?** Watch it with `--squish`, `--press` or `--drag`, and run the tests: they squish and drag every pet at full strength and check it stays inside its bounds.

## See also

- [Picking Mochi up](03-picking-mochi-up.md) · [Making a pet](08-making-a-pet.md) · [Development](09-development.md)
