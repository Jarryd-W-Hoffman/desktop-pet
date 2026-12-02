# Playing with Mochi

Mochi does more than sit there. Stroke it, tickle it, make it jump, tease it with the pointer, and it keeps its own day: sleepier at night, a good-morning when it wakes. When it's bored of the floor it climbs onto your windows, and it wanders between your screens. It notices what your computer is up to as well: it dances to your music and gets tired when the battery's low.

![Three Mochis: left alone it looks around; stroked slowly it closes its eyes contentedly with hearts; rubbed fast it squeezes its eyes shut and says: Hehe, that tickles!](../images/petting.png)

## How it works

```mermaid
flowchart TD
    Pointer["the pointer, every frame"] --> Over{"over Mochi?"}
    Over -- "yes, moving side to side" --> Strokes["count strokes<br/>in the last 1.2 s"]
    Strokes -- "2 or more" --> Petted["PETTED<br/>eyes closed, hearts"]
    Strokes -- "5 or more" --> Giggle["GIGGLE<br/>Hehe, that tickles!"]
    Over -- "no: fast, low, nearby" --> Chase["chase it<br/>pounce if caught"]
    Clock["the clock"] --> Day["greeting · yawns<br/>how soon it naps"]
    Idle["idle on the floor"] -- "1 in 4 wanders" --> Spy["look for a window"]
    Spy -- "found one" --> Hop["hop up and sit on it"]
```

## Petting and tickling

Move the pointer back and forth over Mochi, without clicking. Each change of direction after moving at least 14 px is a **stroke**:

```text
strokes in the last 1.2 seconds:
  2 or more  -> PETTED: eyes closed happily, hearts now and then
  5 or more  -> GIGGLE: eyes squeezed shut, arms flailing, "Hehe, that tickles!"
                (the words at most once every 8 seconds)
```

1. To pet it, sweep the pointer slowly from side to side across it, about once a second.
2. To tickle it, rub quickly, four or more times a second.

Petting counts as company, so Mochi won't fall asleep while you're doing it. Tickling even wakes it up. Petting a sleeping Mochi doesn't: it just keeps dozing.

## Jumping

**Double-click** Mochi and it jumps about 56 px straight up, then lands with a little squish. A single click still opens the chat: Desktop Pet waits a quarter of a second after the first click to see whether a second one is coming.

![Mochi crouching, in the air, and landing with a squish.](../images/bounce.png)

## Chasing the pointer

Flick the pointer along the bottom of the screen near Mochi and it may give chase:

```text
tempting = within 450 px to either side
         and less than 320 px above the floor
         and moving faster than 600 px/s
if tempting: a 60% chance each second that it starts chasing

while chasing (at most 4 s):
  hop toward the pointer at 160 px/s (walking is 70)
  within 26 px -> pounce: a jump and a happy flash, then 25 to 50 s before it chases again
  out of time  -> it gives up and sits down
```

It won't chase while it's sitting on a window, while the chat is open, or with `--no-wander`.

## Day and night

Mochi reads the clock when it starts and each time it wakes.

| Time | It says | Naps after | And |
| --- | --- | --- | --- |
| 5 am to noon | *Good morning!* | 2 minutes | the first time it wakes each morning: *Good morning! Did you sleep well?* |
| noon to 5 pm | *Good afternoon!* | 2 minutes | |
| 5 pm to 10 pm | *Good evening!* | 80 seconds | |
| 10 pm to 5 am | *You're up late!* | 40 seconds | yawns every minute or so (from 9 pm) |

![Mochi's greeting at 8 am, 2 pm, 7 pm and 11 pm.](../images/daytime.png)

The model is told the date and time with every message (*"It's Wednesday 2 December 2026, 10:32 am (morning)"*), so you can ask *what day is it?* or *is it too late for coffee?*

## Sitting on windows

Every 6 to 16 seconds, if it's idle on the floor, Mochi picks something to do. One time in four, it looks for a window to sit on:

```text
ask X11 (on a background thread, so Mochi never freezes):
  xprop -root _NET_CLIENT_LIST_STACKING     the windows, bottom to top
  xprop -root _NET_ACTIVE_WINDOW             the one you're using
  for each:  xwininfo (where and how big)
             xprop _NET_FRAME_EXTENTS        add the title bar the window manager draws
             xprop _GTK_FRAME_EXTENTS        take away GTK's invisible shadow margin
keep windows that are:  normal (not docks or popups), on screen, visible,
                        at least 260 px wide, with 220 px of room above, and not Desktop Pet
choose:  the active window if it qualifies, else the topmost that does
```

Then it hops: an arc from where it stands to the window's top edge, rising about half the height difference plus 60 px above the edge so it clears it and drops on.

![Mochi on the floor in front of a window, then sitting on its top edge.](../images/perching.png)

While it's up there:

- It **walks along** the top edge, never closer than 50 px to the corners.
- It **rides along** when you move the window. It checks where the window is twice a second.
- It **jumps down** now and then, by walking off one end.
- It **falls** to the floor when you close or minimise the window, or move it somewhere it can't sit.
- Picking it up and dropping it puts it back on the floor.

To stop it climbing, untick Right-click ▸ **Sit on windows**.

> **Wayland:** X11 tools only see X11 windows, so on a Wayland desktop Mochi sits on apps running through XWayland (many Electron and older apps), not native Wayland ones. Without `xprop` it simply never finds a window.

## Moving between screens

With more than one monitor, Mochi lives on one at a time, standing on that screen's floor (above any panel or dock):

- **Drag it** to another screen and drop it there: that screen's floor and edges apply from then on.
- **Wandering** sometimes takes it to the screen next door: one wander in five, when there's a screen touching that side.
- **Walking off the edge** onto a screen whose floor is lower, it falls and lands; onto a higher floor, it hops up.

```text
screen under a point  = the one containing it, else the nearest
screen beside (left/right) = the one whose edge touches this one's (within 4 px)
                             and that overlaps it top to bottom
```

## Reacting to your computer

![Three Mochis: dancing with its arms up under "Ooh, Lo-fi Beats – Rainy Afternoon!"; slumped with heavy eyelids under "I'm getting tired… 15% battery. Could you plug me in?"; and with a sweat drop beside its head under "Phew, your computer's working hard!"](../images/reacting.png)

| When | Mochi |
| --- | --- |
| music is playing | dances where it is, bopping at about 120 beats a minute with its arms up in turn, and says the song's name when it changes |
| the battery drops to 20% | slumps, with heavy eyelids and a drooping drip, and asks to be plugged in |
| the battery drops to 10% | asks again, and sends a desktop notification |
| you plug it in | perks up: *"Ahh, that's better!"* |
| the computer is working hard | a sweat drop runs down beside its head, whatever it's doing |

The model is told too, so it knows what's on: *"On the user's computer right now: music is playing (Lo-fi Beats – Rainy Afternoon), the battery is at 64% and draining."*

Every 5 seconds, on a background thread so it never stutters, it looks at:

```text
music:    gdbus: the session's org.mpris.MediaPlayer2.* players (Spotify, Firefox, VLC, …)
            the first with PlaybackStatus "Playing" -> its Metadata: artist – title
battery:  /sys/class/power_supply/*: the first Battery that isn't a device's (a mouse, a pen)
            capacity, and status Charging / Full / Not charging = plugged in
busy:     /proc/loadavg: 1-minute load per core above 0.9 -> busy; below 0.6 -> calm again
            (two thresholds, so it doesn't flicker on and off)
```

It only remarks on a *change*: a new song at most every 10 minutes, the busy remark at most every half hour, and the battery once at 20% and once at 10%. It doesn't wake up from a nap to tell you, and it keeps quiet while the chat is open.

Turn it all off with Right-click ▸ **React to my computer**.

## Tips

- **Want to see it?** `--stroke=slow` and `--stroke=fast` pet or tickle it with a pretend hand, `--bounce` jumps, `--hour=23` pretends it's late, `--perch=demo` hops onto a pretend window, `--fake-system=music,low,busy` pretends music's on, the battery's low and the computer is busy.
- **Mochi on a window you're about to maximise?** It falls off when there's no room above the window. No harm done.
- **Too sleepy at night?** It only naps sooner; any click wakes it.

## See also

- [Meet Mochi](02-meet-mochi.md) · [Picking Mochi up](03-picking-mochi-up.md) · [The window](07-the-window.md)
