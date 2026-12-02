# Making a pet

Mochi is the first pet, not the only one planned. Every pet is a small script that extends [`Pet`](../../scripts/pet.gd), which already handles everything pets have in common. A new pet only has to say who it is, draw itself, and pose for each mood.

![The moods every pet must show: idle, walk, listen, think, talk, wave, happy, held, fall and sleep.](../images/moods.png)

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
        #_pose(mood)
        #_head_pos() Vector2
        #_shadow_radius() float
        #_rescale()
        #_squish / _lag / _t / _blink / _sway
    }
    class Slime {
        +pet_name: Mochi
        +local_bounds()
        +click_rect()
        #_pose(mood)
        -_outline()
        -_xf(p) / _jelly(p)
        -_draw_slime()
        -_draw_face()
    }
    Pet <|-- Slime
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
| **Colour and name** | `color` (checked against `colors()`, falls back to the first), `default_name`; Main adds them to the menu, saves them per kind of pet, and renames `pet_name` |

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
| `_apply_color()` | | called when `color` changes: set your palette, and the `description` if it mentions the colour |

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

   With more than one entry, the right-click menu gets a **Pet** section.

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

## Rules of thumb

These come from what worked with Mochi, and what didn't:

- **One outline beats jointed parts.** A single shape that bends, with bumps for limbs, squashes and stretches cleanly. A rigged animal with separate legs and neck was tried first and looked stiff.
- **Work in rest space**, then map every point through one function (like Mochi's `_xf()`), so the squish, lean, facing, size and drag apply to everything, the face included.
- **Fill with triangles**, not `draw_colored_polygon()`. Drag bends can fold a polygon in a way Godot's triangulation rejects. See [Shading](04-how-mochi-is-drawn.md#shading).
- **Keep the feet planted.** Scale around y = 0, and only lift the pet with an explicit hop.
- **Clamp the pose.** Moods, squish and hops add up; limit the final scale and hop so they can't run away.
- **Give it a voice.** The `description` is what the model is told it is. Write it in the second person ("You hop…") and keep it short.

## Tests

[`tests/run_tests.gd`](../../tests/run_tests.gd) goes through **every entry in `PETS`**:

```text
for each pet:
  it builds, and super() ran (its layers exist), and it has a name and description
  for each size (Small, Medium, Large), facing (right, left), mood:
    run 12 frames; every outline point stays inside local_bounds()
  drag it at full stretch in 8 directions: still inside
  let go: it springs back to rest
  click_rect() is inside local_bounds()
  a full squish in Idle, Held and Happy: inside, goes flat (> 0.9),
    springs up tall (< −0.3), and settles back to 0
```

If a pet breaks a rule, the test names the pet, mood and size.

The **in-bounds** checks need the pet's points, and for now they're written for Mochi (`if pet is Slime`, using its `_outline()` and `_xf()`). The other checks run for every pet as is. When you add a pet, add the same branch for it, or better, give `Pet` an `outline_points()` method that returns the drawn outline in local space, and have the test use that for every pet.

## Tips

- **Forgot `super()`?** The pet draws nothing at all. The test checks for this.
- **Pet clipped at the edge of the window?** `local_bounds()` is too small for some mood or stretch; the tests will usually catch it.
- **Bubble floating too high or low?** Adjust `click_rect()`; the bubble sits on top of it.

## See also

- [How Mochi is drawn](04-how-mochi-is-drawn.md) · [Development](09-development.md) · [Meet Mochi](02-meet-mochi.md)
