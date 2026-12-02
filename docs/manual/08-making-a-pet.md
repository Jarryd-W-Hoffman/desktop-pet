# Making a pet

There are two pets so far: Mochi the slime and Wisp the ghost. Every pet is a small script that extends [`Pet`](../../scripts/pet.gd), which already handles everything pets have in common. A new pet only has to say who it is, draw itself, and pose for each mood. Or, like Wisp, it can build on another pet's body and change just what's different.

![Wisp the ghost: floating, happy with hearts, waving, thinking, asleep on the floor, and stretched while dragged.](../images/ghost.png)

## How it works

```mermaid
classDiagram
    class Pet {
        +pet_name: String
        +description: String
        +mood: Mood
        +facing: float
        +look_at_point: Vector2
        +pet_scale: float
        +flash(mood, seconds)
        +squish(strength)
        +land(strength)
        +press(down)
        +grab(at) / let_go() / drag_moved(d)
        +local_bounds() Rect2
        +click_rect() Rect2
        +outline_points() PackedVector2Array
        +colors() / accessories()
        +bounce()
        #_pose(mood)
        #_head_pos() Vector2
        #_shadow_radius() float
        #_rescale()
        #_squish / _lag / _t / _blink / _sway
    }
    class Slime {
        +pet_name: Mochi
        +palettes() Dictionary
        #_describe(word) String
        #_pose(mood)
        #_outline()
        -_xf(p) / _jelly(p)
        -_draw_slime() / _draw_face() / _draw_accessory()
    }
    class Ghost {
        +pet_name: Wisp
        +palettes(): 4 ghostly colours
        #_describe(word)
        #_pose(mood): float above the ground
        #_outline(): dome + scalloped hem
    }
    Pet <|-- Slime
    Slime <|-- Ghost
    Main --> Pet: buddy
```

## What `Pet` does for you

| You get | How |
| --- | --- |
| **Moods and flashes** | `mood`, `flash()`, `shown_mood()`, and `_mood_t` (how long the shown mood has been showing) |
| **Blinking and swaying** | `_blink > 0` means eyes shut; `_sway > 0` means sway |
| **The squish spring** | read `_squish` (0 rest, 1 puddle, below 0 tall) and `_squish_v` |
| **The drag spring** | read `_lag` (where the weight has swung to) and `_grab` (the held point) |
| **Hearts and z's** | drawn above `_head_pos()` in Happy and Sleep |
| **The shadow** | an ellipse of `_shadow_radius()`, hidden while held or falling |
| **Three layers** | `_shadow`, `_body` (yours) and `_fx`, in that order |
| **A clock** | `_t`, seconds since the pet was made |
| **Colour and name** | `color` (one of `colors()`, or any `#rrggbb`; anything else falls back to the first), `default_name`; Main adds them to the menu, saves them per kind of pet, and renames `pet_name` |
| **Accessories** | `accessory` (one of `accessories()`, or none); Main adds the menu and saves it |
| **A jump** | `bounce()` sets `_jump` (px above the ground, negative is up), which lands with a squish; add it to your pose's height |

Main calls the public methods; your pet only reads the results.

## What you write

| Method | Return | What it's for |
| --- | --- | --- |
| `_init()` | | **call `super()` first**, then set `default_name` and `pet_name`, set `color` (or `description` if it has one look), and connect `_body.draw` |
| `local_bounds()` | `Rect2` | everything the pet can ever cover, in any mood, squish or stretch. The window is sized from it |
| `click_rect()` | `Rect2` | the body at rest: what catches clicks, and what the bubble sits on |
| `_pose(m)` | | set this frame's shape from the mood, `_squish`, `_blink`… then `_body.queue_redraw()` |
| `_head_pos()` | `Vector2` | where hearts and z's start |
| `_shadow_radius()` | `float` | the shadow's size (optional) |
| `_rescale()` | | react to `pet_scale` changing (optional) |
| `colors()` | `PackedStringArray` | the colours it comes in, by name; the first is the default. Return none for a pet with one look |
| `_apply_color()` | | called when `color` changes: set your palette, and the `description` if it mentions the colour. For a custom `#rrggbb`, [`Palette.from_color()`](../../scripts/core/palette.gd) works out the shades |
| `accessories()` | `PackedStringArray` | things it can wear, by name; draw the one in `accessory` (optional) |
| `outline_points()` | `PackedVector2Array` | every point of its drawn edge (and accessory) in local space, so the tests can check them against `local_bounds()` |

The pet's origin, (0, 0), is the **ground point under its feet**. Up is negative y.

## Step by step

1. Create `scripts/<name>.gd`:

   ```gdscript
   class_name Bun
   extends Pet

   var _crust: Color

   func _init() -> void:
       super() # Pet._init builds the layers; GDScript doesn't call it for you
       default_name = "Bun"
       pet_name = default_name
       color = "Golden" # calls _apply_color(), which sets the description
       _body.draw.connect(_draw_bun)

   func colors() -> PackedStringArray:
       return PackedStringArray(["Golden", "Burnt"])

   func _apply_color() -> void:
       _crust = Color("e8b464") if color == "Golden" else Color("8a5a2b")
       description = "a round, sleepy, %s bread roll with a dusting of flour." % color.to_lower()
       _body.queue_redraw()

   func local_bounds() -> Rect2:
       var k := pet_scale
       return Rect2(-120 * k, -160 * k, 240 * k, 220 * k)

   func click_rect() -> Rect2:
       var k := pet_scale
       return Rect2(-70 * k, -100 * k, 140 * k, 104 * k)

   func _head_pos() -> Vector2:
       return Vector2(0, -90) * pet_scale

   func _pose(m: Mood) -> void:
       # work out this frame's shape from m, _squish, _lag, _blink...
       _body.queue_redraw()

   func _draw_bun() -> void:
       # draw into _body
       pass
   ```

2. Register it in [`main.gd`](../../scripts/main.gd):

   ```gdscript
   const PETS := {
       "Slime": "res://scripts/slime.gd",
       "Bun": "res://scripts/bun.gd",
   }
   ```

   With more than one entry, the right-click menu gets a **Pet ▸** submenu.

3. Import the new class once, so Godot knows its `class_name`:

   ```bash
   godot --headless --path . --import
   ```

4. Look at it in every mood:

   ```bash
   godot --path . -- --pet=bun --mood=fall
   godot --path . -- --pet=bun --squish --wireframe
   ```

5. Run the tests (below), then take its pictures with `tools/screenshots.py`.

## Building on another pet: Wisp

A ghost has the same face, moods, squish and drag as Mochi; only its shape, colours and floating are different. So [`ghost.gd`](../../scripts/ghost.gd) extends `Slime` and overrides five things:

| Override | Wisp |
| --- | --- |
| `palettes()` | Moonlight, Lavender, Seafoam and Pumpkin, a little see-through (alpha 0.93) |
| `_describe(word)` | *"a small, friendly, lavender ghost who floats a little above the ground…"* |
| `_outline()` | the same 96 points in the same order (right, bottom, left, top), but a dome over flared sides and a hem of four scallops that ripple |
| `_pose(m)` | `super(m)`, then lift it 24 px with a gentle bob (by subtracting from `_hop`); settle to the floor to sleep; no lift while held or falling |
| `local_bounds()` · `click_rect()` | higher and a little wider, for the float and the flared hem |

Everything that goes through `_xf()` (the face, accessories, the drag) follows automatically, because floating is just a bigger `_hop`.

```text
the hem, right to left:
  x     = from +flared width to −flared width
  y     = −9 + 9 × |sin(along × π × 4)| × (0.75 + 0.25 × sin(time × 3.2 − along × 7))
          scallops hanging between fixed points   × a ripple running along the hem
```

![Wisp in Moonlight, Lavender with a bow, Seafoam with glasses and Pumpkin with a top hat.](../images/ghost-colours.png)

## Rules of thumb

These come from what worked with Mochi, and what didn't:

- **One outline beats jointed parts.** A single shape that bends, with bumps for limbs, squashes and stretches cleanly. A rigged animal with separate legs and neck was tried first and looked stiff.
- **Work in rest space**, then map every point through one function (like Mochi's `_xf()`), so the squish, lean, facing, size and drag apply to everything, the face included.
- **Fill with triangles**, not `draw_colored_polygon()`. Drag bends can fold a polygon in a way Godot's triangulation rejects. See [Shading](04-how-mochi-is-drawn.md#shading).
- **Keep the feet planted.** Scale around y = 0, and only lift the pet with an explicit hop.
- **Clamp the pose.** Moods, squish and hops add up; limit the final scale and hop so they can't run away.
- **Give it a voice.** The `description` is what the model is told it is. Write it in the second person ("You hop…") and keep it short.

## Tests

[`tests/run_tests.gd`](../../tests/run_tests.gd) goes through **every entry in `PETS`**, using `outline_points()` to check where it's drawn:

```text
for each pet:
  it builds, super() ran (its layers exist), it has a name and description,
  and outline_points() isn't empty
  for each size (Small, Medium, Large), facing (right, left), mood:
    run 12 frames; every outline point stays inside local_bounds()
  drag it at full stretch in 8 directions: still inside
  let go: it springs back to rest
  click_rect() is inside local_bounds()
  a full squish in Idle, Held and Happy: inside, goes flat (> 0.9),
    springs up tall (< −0.3), and settles back to 0
  a double-click jump: rises over 40 px, lands, stays inside
  every colour: its own palette, shaded light to deep, described differently
  every accessory, in every mood, at two sizes: inside
```

If a pet breaks a rule, the test names the pet, mood and size.

## Tips

- **Forgot `super()`?** The pet draws nothing at all. The test checks for this.
- **Pet clipped at the edge of the window?** `local_bounds()` is too small for some mood or stretch; the tests will usually catch it.
- **Bubble floating too high or low?** Adjust `click_rect()`; the bubble sits on top of it.

## See also

- [How Mochi is drawn](04-how-mochi-is-drawn.md) · [Development](09-development.md) · [Meet Mochi](02-meet-mochi.md)
