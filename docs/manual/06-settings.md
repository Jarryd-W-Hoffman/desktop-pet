# Settings

Desktop Pet has no settings window. Everything is in the **right-click menu** on Mochi, and your choices are saved as you make them.

![The right-click menu above Mochi, with the Personality submenu open: Cheerful, Calm, Sarcastic and Nerdy.](../images/menu.png)

## How it works

```mermaid
flowchart LR
    Right(["right-click Mochi"]) --> Ask["ask Ollama for its models<br/>GET /api/tags"]
    Ask --> Build["rebuild the menu"]
    Build --> Pick(["you pick an item"])
    Pick --> Save["save to settings.cfg"]
    Save --> Apply["apply it now<br/>resize window, switch model…"]
```

## The menu

Items with ▸ open a submenu. The menu opens up and to the left of the pointer so the submenus have room.

| Item | What it does |
| --- | --- |
| **Model ▸** | every chat model Ollama has; the one in use is ticked, ☁ marks cloud models. *No models found (refresh)* asks again |
| **Pet ▸** | **Slime** (Mochi) or **Ghost** (Wisp). Each keeps its own look and name; switching starts a fresh chat |
| *the pet's name* | a heading for the next four |
| **Colour ▸** | six presets, or **Custom…** for any colour (see [Any colour](#any-colour)) |
| **Accessory ▸** | **None**, or something to wear (see [Accessories](#accessories)) |
| **Personality ▸** | **Cheerful**, **Calm**, **Sarcastic** or **Nerdy** (see [Personality](#personality)) |
| **Rename Mochi…** | opens a box above it to type a new name |
| **Help with copied text** | asks about whatever's on the clipboard ([Helping out](11-helping-out.md#help-with-copied-text)) |
| **Reminders ▸** | what's coming up (click to cancel), and **Focus for 25 minutes** ([Helping out](11-helping-out.md#reminders-and-timers)) |
| **Memories ▸** | what Mochi remembers about you (click to forget), **Forget everything**, and **Pick up things I mention** ([Remembering you](13-remembering.md)) |
| **Voice ▸** | talking, reading replies aloud, and what speech tools were found ([Voice](12-voice.md)) |
| **Pet size ▸** · **Text size ▸** | **Small**, **Medium** or **Large** |
| **React to my computer** | dancing to music, tiredness on low battery, sweating when it's busy ([Playing](10-playing.md#reacting-to-your-computer)) |
| **Sit on windows** | whether it climbs onto your windows ([Playing](10-playing.md#sitting-on-windows)) |
| **Start on login** | starts Desktop Pet when you log in (see [Start on login](#start-on-login)) |
| **New chat** · **Recent chats ▸** · **Forget this chat** | [saved chats](11-helping-out.md#saved-chats) |
| **Quit Desktop Pet** | closes Desktop Pet |

The menu asks Ollama for its models every time it opens, so a model you've just pulled shows up straight away.

## Colour and name

![Mochi in all six colours.](../images/colours.png)

**Colour:** pick one from **Colour ▸**. The change is instant and saved.

Each colour is a small palette, not just a tint, so the shading, edges and blush all match:

| Colour | Light | Body | Edge | Mochi says it's… |
| --- | --- | --- | --- | --- |
| Mint | `#e4fdec` | `#8be3b0` | `#38a987` | mint-green |
| Strawberry | `#ffe9ef` | `#ffa3bb` | `#dc5c82` | strawberry-pink |
| Blueberry | `#e6f1ff` | `#94bdf6` | `#4d79cc` | blueberry-blue |
| Lemon | `#fffce6` | `#fbe27e` | `#d9a62b` | lemon-yellow |
| Peach | `#fff1e4` | `#ffc093` | `#e07c3e` | peachy-orange |
| Grape | `#f3e9ff` | `#c3a0f2` | `#7c55c6` | grape-purple |

The last column goes into its [system prompt](05-chatting.md#who-mochi-thinks-it-is), so a strawberry Mochi knows it's pink.

**Name:**

![The rename box above a strawberry Mochi: "What should I be called?", with Mochi in the box ready to type over.](../images/rename.png)

1. Right-click and choose **Rename Mochi…**. A box opens above it with its current name selected.
2. Type a new name and press <kbd>Enter</kbd>. It hops and says *"I'm Bubbles now!"*
3. To cancel, press <kbd>Esc</kbd> or click it.
4. To go back to **Mochi**, clear the box and press <kbd>Enter</kbd>.

The new name shows in the chat header and the input (*"Ask Bubbles anything…"*), and the model is told it (*"You are Bubbles, a small, squishy, strawberry-pink jelly slime…"*). The chat so far is kept.

Names are tidied before they're used:

```text
clean(name):
  line breaks and tabs -> spaces
  runs of spaces       -> one space
  trim, and keep the first 24 characters
  nothing left         -> use the pet's own name
```

Each kind of pet keeps its own colour, name, accessory and personality, so switching from Wisp back to the slime brings back yours.

## Any colour

![Mochi in four custom colours: #ff5a36, #36d6c3, #b0b8c8 and #3b3f8f.](../images/custom-colours.png)

1. Right-click ▸ **Colour ▸ Custom…**. A colour wheel opens above Mochi.
2. Drag around the wheel and the slider, or type a hex code. Mochi changes colour as you go.
3. Click **Done** (or Mochi) to keep it, or press <kbd>Esc</kbd> to put the old colour back.

![The colour wheel above a turquoise Mochi, with a hex box and a Done button.](../images/color-picker.png)

A whole palette is worked out from the one colour, so the shading still looks like jelly, and Mochi gets a rough name for it to tell the model:

```text
base  = your colour, kept between washed-out and too dark
light = nearly white, a hint of the colour         (the shine)
deep  = darker and a touch more saturated          (the edges)
blush = pink, or a deeper rose if the jelly is pink or red itself
name  = grey/silvery-white for greys, else "pale", "deep", "bright" or plain + the hue
        (red, orange, yellow, green, teal, blue, purple, pink)
```

## Accessories

![Mochi in a bow, a leaf sprout, a top hat and glasses; squished in the top hat; and dragged with the sprout.](../images/accessories.png)

Pick one from **Accessory ▸**: a **Bow**, a **Leaf** sprout, a **Top hat** or **Glasses** for Mochi (Wisp has all but the leaf). They're drawn as part of the body, through the same squash, stretch and wobble, so a squished Mochi squishes its hat and a stretched one carries its sprout up with it. The sprout grows from the drip on top and sways with it; the drip tucks itself under the top hat.

## Personality

Pick one from **Personality ▸**. It changes how Mochi talks (one line added to its [system prompt](05-chatting.md#who-mochi-thinks-it-is)) and how it says hello:

| Personality | Talks like | Says hello |
| --- | --- | --- |
| **Cheerful** (the default) | upbeat and encouraging: *"Ooh, good one!"* | *Hi, I'm Mochi!* |
| **Calm** | short, soothing, unhurried: *"No rush. Let's take it one step at a time."* | *Hello. I'm Mochi.* |
| **Sarcastic** | a dry, teasing opener, then the real help: *"Oh, water? Groundbreaking stuff."* | *Oh, hi. I'm Mochi. Thrilled, really.* |
| **Nerdy** | slips in fun facts and loves explaining how things work | *Greetings! I'm Mochi.* |

Whatever the personality, the prompt ends with *"keep your help clear and useful"*.

## Start on login

Tick **Start on login** and Desktop Pet writes an XDG autostart entry, `~/.config/autostart/desktop-pet.desktop`, which GNOME, KDE and most other desktops run when you log in. Untick it to delete the entry.

```ini
[Desktop Entry]
Type=Application
Name=Desktop Pet
Exec=env OLLAMA_HOST=127.0.0.1:11436 /path/to/godot --path /path/to/desktop-pet
X-GNOME-Autostart-enabled=true
```

The `Exec` line is whatever started this copy: the installed `desktop-pet` binary, or Godot and the project folder when you run from source. `OLLAMA_HOST` is kept if you set it, so it talks to the same Ollama.

## Choosing a model

The list leaves out models that can't chat:

```text
chat_models(all):
  skip names containing "embed"
  skip models whose capabilities are listed but don't include "completion"
```

When Desktop Pet starts (or the model you chose has gone), it picks one for you:

```text
pick(models, saved):
  saved is still installed     -> saved
  any local models             -> the smallest (quickest, least memory)
  only cloud models            -> the first one
  none                         -> no model ("No model yet…")
```

## Sizes

| | Small | Medium | Large |
| --- | --- | --- | --- |
| Pet size | 0.95× | 1.15× | 1.5× |
| Text size | 1.2× | 1.5× | 1.9× |

Even "Small" is bigger than 1×, because on high-resolution Linux screens Desktop Pet is usually drawn at raw pixel size (see [The window](07-the-window.md#high-resolution-screens)).

![Mochi at the three pet sizes.](../images/sizes.png)

Changing a size resizes the window to fit, and keeps Mochi's feet where they were:

```text
apply sizes:
  window width  = max(bubble width × text size, pet width) + margin
  window height = pet height + tallest bubble + margin
  put the feet back on the floor at the same x
```

## The settings file

Settings are saved in Godot's user folder for the app:

```text
~/.local/share/godot/app_userdata/Desktop Pet/settings.cfg
```

```ini
[settings]
model="qwen2.5:3b"
pet_size=1
text_size=1
pet="Slime"                  ; or "Ghost"
slime_color="Strawberry"     ; a preset, or any "#rrggbb"
slime_name="Bubbles"
slime_personality="Calm"
slime_accessory="Top hat"
ghost_color="Lavender"       ; each kind of pet has its own
sit_on_windows=true
react_to_computer=true
learn_about_me=true          ; Memories ▸ Pick up things I mention
speak_replies=false
greeted="2026-12-02"         ; the last day it said good morning
```

Chats, reminders and memories are kept next to it, in `chats.json`, `reminders.json` and `memories.json`.

Each choice is written as you make it. Delete the file to go back to the defaults (Medium sizes, the smallest model).

## Command-line overrides

These win over the saved settings for one run, and aren't saved:

```bash
godot --path . -- --pet-size=2 --text-size=2
godot --path . -- --pet=ghost
godot --path . -- --color=grape --name=Bubbles
godot --path . -- --color=#ff8800 --accessory=top-hat --personality=sarcastic
OLLAMA_HOST=127.0.0.1:11436 godot --path .
```

## Tips

- **Text too small, pet just right?** The two sizes are separate on purpose.
- **Model missing from the list?** Embedding models are left out. Otherwise check `ollama list` against the same `OLLAMA_HOST`.

## See also

- [Chatting](05-chatting.md) · [The window](07-the-window.md) · [Getting started](01-getting-started.md)
