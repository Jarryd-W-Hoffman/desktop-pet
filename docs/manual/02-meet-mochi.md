# Meet Mochi

Mochi is a jelly slime with a little drip on top: mint-green unless you [pick another colour or a new name](06-settings.md#colour-and-name). It always shows a **mood**, and the mood changes with what's happening: whether you're chatting, holding it, ignoring it, or it's just finished answering you.

![Mochi's ten moods: idle, walk, listen, think, talk, wave, happy, held, fall and sleep.](../images/moods.png)

## How it works

```mermaid
stateDiagram-v2
    [*] --> Idle: Desktop Pet starts, with a wave
    Idle --> Walk: wanders off
    Walk --> Idle: gets there
    Idle --> Sleep: two minutes alone
    Sleep --> Idle: you click it, and it waves
    Idle --> Listen: you open the chat
    Listen --> Think: you send a message
    Think --> Talk: the first word arrives
    Talk --> Listen: answer finished, a happy hop
    Listen --> Idle: you close the chat
    Idle --> Held: you drag it
    Held --> Fall: you let go in mid-air
    Fall --> Idle: it lands, with a squish
    Held --> Idle: you let go on the floor
```

There are two layers:

- **The mood** is what Mochi is doing: idle, walking, listening, and so on. Desktop Pet sets it.
- **A flash** shows another mood for a few seconds, then goes back to the mood underneath. Waving hello and the happy hop after an answer are flashes.

```text
shown mood = flash time left > 0 ? flash mood : mood

flash(m, seconds):   flash mood = m, flash time left = seconds
every frame:         flash time left -= delta
```

## Every mood

| Mood | When | What Mochi does |
| --- | --- | --- |
| **Idle** | nothing else is going on | breathes, wobbles gently, blinks, sways now and then |
| **Walk** | wandering to a new spot | little hops: stretched in the air, squashed on the ground, leaning forward |
| **Listen** | the chat is open | leans in towards you |
| **Think** | you've sent a message and it's waiting for the first word | leans back, looks up, mouth in a small "o" |
| **Talk** | the answer is streaming in | mouth flaps, a little bounce |
| **Wave** | flash: Desktop Pet starts (3 s), you open the chat (1.2 s), you wake it (2 s) | pushes an arm out of its side and waves it |
| **Happy** | flash: an answer has finished (1.6 s) | hops with both arms up, `^ ^` eyes, hearts float up |
| **Held** | you're dragging it | delighted face; the [drag](03-picking-mochi-up.md#drag) does the stretching |
| **Fall** | you let go of it in mid-air | stretches as it speeds up, eyes wide, gasps, flaps two little arms, speed lines |
| **Sleep** | two minutes with nothing happening | melts into a puddle, eyes closed, slow breathing, z's float up |

## Blinking and swaying

Mochi blinks on its own. Every 2.5 to 6 seconds it either blinks, or (one time in four) sways from side to side for two seconds instead:

```text
next = random(2.5, 6) s
when next runs out:
  next = random(2.5, 6) s
  25%:  sway for 2 s     # leans left and right
  75%:  blink for 0.16 s # eyes closed, if they were open
```

## Eyes that follow you

While its eyes are open, Mochi looks towards your pointer, wherever it is on the screen:

```text
look = (pointer - Mochi's face) / 120 px, at most 1 long
each eye moves look × 2.6 px
```

So the eyes move a little when the pointer is nearby, and stop moving once it's further than 120 px away. When Mochi is thinking it looks up instead; when it's falling, it stares back up at where it fell from.

## Wandering

When nothing else is going on, Mochi wanders along the bottom of your screen:

```text
every random(6, 16) s while idle:
  on a window:  30% walk off one end and drop down, else a spot along the top edge
  on the floor: 25% look for a window to sit on (if Sit on windows is ticked)
                20% head to the screen next door (if there's one on that side)
                60% of what's left: pick a spot up to 500 px left or right
                                    and hop there at 70 px/s
                otherwise: turn around
```

It doesn't wander while the chat is open, while it's asleep, or while you're holding it. Sitting on windows, chasing the pointer and moving between screens are in [Playing with Mochi](10-playing.md).

## Napping

After **two minutes** with no clicks, drags or chat, Mochi melts into a puddle and sleeps. In the evening it's 80 seconds, and late at night just 40 (see [Day and night](10-playing.md#day-and-night)). Petting it keeps it awake.

1. **Click** it to wake it up. It waves and says *"Oh! Hi there."*, but it doesn't open the chat; click again for that.
2. Opening the menu or dragging it also wakes it.

![Mochi asleep: a puddle with its eyes closed and z's floating up.](../images/sleep.png)

## Hearts and z's

These are drawn over Mochi, not by it, so every pet gets them for free (see [Making a pet](08-making-a-pet.md)):

```text
happy:  every 0.18 s, a heart appears just above the pet's head
        it drifts up and sideways, and fades out over about a second
sleep:  three z's rise from beside the head on a loop, growing and fading
```

## Tips

- **Want it to stay put?** Run Desktop Pet with `-- --no-wander`.
- **Want to see a mood?** `godot --path . -- --mood=fall` shows it without having to drop Mochi.
- **Mochi looking the wrong way?** It faces the way it last walked. It turns to face right when you open the chat.

## See also

- [Playing with Mochi](10-playing.md) · [Picking Mochi up](03-picking-mochi-up.md) · [How Mochi is drawn](04-how-mochi-is-drawn.md) · [Chatting](05-chatting.md)
