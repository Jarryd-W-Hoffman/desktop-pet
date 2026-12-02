# The window

Desktop Pet looks like Mochi is sitting on your desktop, but it's an ordinary window: small, borderless, transparent, always on top, and click-through everywhere except Mochi. This page explains how, and the Linux details that make it work.

![The Desktop Pet window with debug outlines: the dashed window edge, the click area in green, the orange shape that catches the mouse and the red cross at Mochi's feet; with the chat open, the bubble joins the shape.](../images/hitbox.png)

## How it works

```mermaid
flowchart TD
    Project["project.godot<br/>borderless, transparent,<br/>always on top, X11"] --> Win["one small window"]
    Win --> Pass["mouse passthrough shape<br/>updated when it changes"]
    Win --> Place["_place_pet(x, feet y)<br/>moves the window with Mochi"]
    Place --> WM{"window manager<br/>allows off-screen?"}
    WM -- "no: keep it on screen" --> Lower["Mochi sits lower<br/>inside the window"]
```

The window is just big enough for Mochi, its stretches and the tallest chat bubble. When Mochi walks, falls or is dragged, the **whole window moves**. That's cheaper than a full-screen overlay, and it never sits over anything far from Mochi.

## Window settings

From [`project.godot`](../../project.godot):

| Setting | Value | Why |
| --- | --- | --- |
| `window/size/borderless` | `true` | no title bar or frame |
| `window/size/always_on_top` | `true` | stays above your other windows |
| `window/size/transparent`, `per_pixel_transparency/allowed`, `viewport/transparent_background` | `true` | only what's drawn shows |
| `display_server/driver.linuxbsd` | `"x11"` | see [Wayland](#wayland) |
| `rendering_method` | `gl_compatibility` | starts quickly, works on old and integrated GPUs |
| `application/run/max_fps` | `30` | a pet sitting still doesn't need more (60 while held or falling) |

Transparency needs a **compositor**. GNOME and KDE always have one; on a bare window manager, start one (like `picom`) or the window shows a black background.

## Click-through

A transparent window still catches every click inside it, which would make a dead zone on your screen. So Desktop Pet tells the X server which part of the window should catch the mouse; clicks anywhere else go straight through to the window underneath.

```text
_update_passthrough():
  if the menu is open:   shape = nothing (the whole window catches the mouse)
  elif the chat is open: shape = the bubble's rectangle + Mochi's click box under it
  else:                  shape = an octagon around Mochi's click box
  if shape changed:      DisplayServer.window_set_mouse_passthrough(shape)
```

The octagon cuts the corners off the click box, so the empty corners stay click-through:

```text
around(body):
  c = 0.29 × the shorter side
  8 points: each corner of body cut back by c along both edges
```

The bubble shape is one outline that never crosses itself: the bubble's rectangle, then Mochi's box hanging below it, clamped to the bubble's width.

## Following Mochi

Desktop Pet keeps track of where Mochi's **feet** are on the screen, and moves the window to match:

```text
_place_pet(window x, feet y):
  window y = feet y − (window height − 6 − room below the feet)
  window y = min(window y, bottom of the usable screen − window height)
  move the window there
  Mochi's y inside the window = feet y − window y
```

The **room below the feet** is there so Mochi can stretch downward when you drag it upward. Near the floor there's no screen left below it, and window managers (GNOME's Mutter, for one) refuse to put a window partly below the screen. So instead the window stops at the bottom of the screen and Mochi sits lower inside it.

The **floor** is 6 px above the bottom of the *usable* screen area, which leaves out panels, docks and taskbars:

```text
floor = the usable area of Mochi's screen, end.y − 6
        (or the top edge of the window it's sitting on, − 6)
```

## More than one screen

Desktop Pet asks for every screen's usable area (`DisplayServer.screen_get_usable_rect(i)`) and keeps track of which one Mochi is on. Dragging uses the screen under the pointer, and walking off one screen's edge carries on onto the screen beside it, falling or hopping if the floors are at different heights. See [Moving between screens](10-playing.md#moving-between-screens).

## Other windows

To [sit on windows](10-playing.md#sitting-on-windows), Desktop Pet needs to know where they are, which Godot can't tell it. `WindowSpy` asks X11 with `xprop` and `xwininfo`, on a background thread so a slow answer never makes Mochi stutter, and `XWin` (in `scripts/core/xwin.gd`) turns their output into rectangles:

```text
visible rect = client area
             + the window manager's frame (_NET_FRAME_EXTENTS: title bar, borders)
             − GTK's invisible shadow margins (_GTK_FRAME_EXTENTS)
```

Without that last step, Mochi would float above GTK apps by the width of their drop shadow (50 px on a scaled screen). On Wayland, only XWayland windows show up.

## Wayland

Wayland, by design, doesn't let an app:
- choose where its windows go,
- keep a window on top of others,
- or move a window by itself.

A desktop pet needs all three. So Desktop Pet uses Godot's **X11** driver, and on a Wayland session it runs through **XWayland**, which GNOME and KDE both provide. It's automatic; there's nothing to set.

To check that it's working:

```bash
xwininfo -root -tree | grep "Desktop Pet"     # its window, its size and position
```

## High-resolution screens

On GNOME with `xwayland-native-scaling` (the default on high-resolution screens), X11 apps are drawn at the screen's real pixel size, not scaled up. A 3456×2304 laptop screen at 1.25× scale shows Desktop Pet at 1×, so it looks small. That's why the pet and text sizes are settings, and why even **Small** is bigger than 1×: see [Settings](06-settings.md#sizes).

## Keyboard focus

Opening the chat gives Desktop Pet the keyboard, so you can type straight away. Like any new window, it may also take the keyboard when it first starts, so start it before you begin typing elsewhere. (The screenshot tool makes its windows unfocusable for exactly this reason.)

## Tips

- **Black box instead of Mochi?** No compositor is running.
- **Can't click something near Mochi?** Run with `--show-hitbox` to see exactly what catches the mouse.
- **Mochi on the wrong screen?** It starts on the screen Godot opens on, at the bottom right. Drag it to the one you want.

## See also

- [Picking Mochi up](03-picking-mochi-up.md) · [Settings](06-settings.md) · [Development](09-development.md)
