# Picking Mochi up

Mochi is jelly, and it reacts to how you handle it: press it and it squishes, drag it and it stretches behind your pointer, let go in mid-air and it falls, splats, and springs back up.

![Mochi dragged six ways: held still, up slowly, up fast, down, left fast, and up and right.](../images/drag.png)

## How it works

```mermaid
flowchart TD
    Down(["mouse button down on Mochi"]) --> Press["press(true)<br/>squish toward 0.35<br/>grab(point)"]
    Press --> Moved{"moved more than 5 px?"}
    Moved -- "no, button up" --> Click["a click<br/>open or close the chat"]
    Moved -- "yes" --> Drag["dragging<br/>press(false), mood = Held<br/>window follows the pointer"]
    Drag --> Up(["button up"])
    Up --> Air{"feet above the floor?"}
    Air -- "yes" --> Fall["mood = Fall<br/>gravity 2600 px/s²"]
    Air -- "no" --> Soft["land(0.25)<br/>a small squish"]
    Fall --> Land["hits the floor<br/>land(fall speed / 2000)"]
    Land --> Idle(["Idle"])
    Soft --> Idle
```

Pressing, dragging and falling all run at **60 fps**. The rest of the time Desktop Pet runs at 30 fps to save power.

## Click

A press and release that moves **5 px or less** counts as a click:

| Mochi is… | A click… |
| --- | --- |
| asleep | wakes it: it waves and says *"Oh! Hi there."* |
| awake, chat closed | opens the chat bubble |
| awake, chat open | closes the chat bubble |

Only clicks on Mochi's body count (the green box in the [hitbox picture](07-the-window.md#click-through)). Clicks anywhere else go to the app underneath.

## Press

Press and hold, and Mochi squishes down like jelly under a finger. Let go and it springs back up past its normal height before settling:

![Press and hold: Mochi squishes down to about two-thirds of its height while held, then springs up tall when released and wobbles back to rest.](../images/press.png)

```text
press(true):   squish target = 0.35, start moving down
press(false):  squish target = 0     # the spring overshoots, so it pops up tall
```

The spring itself is explained in [How Mochi is drawn](04-how-mochi-is-drawn.md#the-squish-spring).

## Drag

Once you've moved more than 5 px with the button down, you're dragging. The press is released (so Mochi pops out of the squish), it wakes up, and its mood becomes **Held**.

1. The window follows the pointer, so the point you grabbed stays under it.
2. Mochi's weight lags behind. Pull it up and its body hangs down; flick it sideways and it smears the other way.
3. The faster you move, the further it stretches (up to a limit), and the thinner it gets across the stretch.
4. Stop moving and the weight swings back past the middle and wobbles to a stop, sagging a little under its own weight.

```text
every frame while dragging:
  before = feet
  move the window so the grabbed point is under the pointer
  pet.drag_moved(feet - before)    # lag -= how far it moved
```

Here's a sideways flick, frame by frame. The pointer stops at 0.4 s and the jelly keeps going:

![Mochi dragged quickly to the right and stopped: it trails left while moving, swings past to the right after stopping, and wobbles back to its shape.](../images/drag-wobble.png)

## Drop and fall

Let go and Desktop Pet checks where Mochi's feet are:

- **On the floor** (or below it): it lands with a small squish, `land(0.25)`.
- **In the air:** it falls under gravity, 2,600 px/s², and lands harder the further it fell.

```text
on release:
  falling = feet.y < floor - 0.5
  speed = 0

every frame while falling:
  speed += 2600 × delta
  feet.y += speed × delta
  if feet.y >= floor:
    feet.y = floor
    land(clamp(speed / 2000, 0.25, 1))   # 1 = a full puddle
    mood = Idle
```

While falling, Mochi's **Fall** mood stretches it a little more as it speeds up, widens its eyes, flaps two little arms, streams its drip upward and draws speed lines above its head:

![Mochi dropped from a height: falling with wide eyes and flapping arms, splatting into a puddle, springing up tall, and settling.](../images/drop.png)

A drop from about 500 px lands at roughly 1,600 px/s, so `land(0.8)`: a flat puddle. A short drop gives a small bounce.

## Tips

- **Want a big splat?** Drag Mochi to the top of the screen and let go.
- **Moved it by accident?** It can't fall off the screen: it's kept inside the usable area (above the taskbar or dock).
- **No throwing.** Mochi drops straight down where you let go. Throwing was tried and felt wrong, so it isn't there.

## See also

- [How Mochi is drawn](04-how-mochi-is-drawn.md) · [The window](07-the-window.md) · [Meet Mochi](02-meet-mochi.md)
