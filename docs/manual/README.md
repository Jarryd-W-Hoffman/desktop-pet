# Desktop Pet user manual

Everything Desktop Pet does, one part at a time: what it's for, how it works, and how to use it, step by step. New to Desktop Pet? Start with **Getting started**, then dip into whatever you need.

![Mochi, a mint-green jelly slime, at the bottom right of an empty desktop with its chat bubble open above it.](../images/hero.png)

## Contents

| | Page | What's in it |
| --- | --- | --- |
| 🚀 | [Getting started](01-getting-started.md) | Installing Godot and Ollama, running Desktop Pet, the first minute, Wayland and high-resolution screens |
| 🫧 | [Meet Mochi](02-meet-mochi.md) | Every mood and what brings it on, blinking, wandering, napping, eyes that follow you |
| 🤲 | [Picking Mochi up](03-picking-mochi-up.md) | Clicking, pressing, dragging, dropping, falling and landing |
| 🎨 | [How Mochi is drawn](04-how-mochi-is-drawn.md) | The outline, bumps, jelly shading, the face, and the two springs behind the squish and the drag |
| 💬 | [Chatting](05-chatting.md) | The chat bubble, streaming answers, the pet's personality, models, history and errors |
| ⚙️ | [Settings](06-settings.md) | The right-click menu, sizes, choosing a model, the settings file |
| 🪟 | [The window](07-the-window.md) | A transparent, click-through window that walks along the screen; X11, Wayland and high-resolution screens |
| 🧩 | [Making a pet](08-making-a-pet.md) | The `Pet` base class, writing a new pet step by step, and testing it |
| 🛠️ | [Development](09-development.md) | Tests, debug flags, screenshots, and finding your way around the code |

## Conventions

- **Bold** names a menu item or button, as it appears in Desktop Pet.
- `--flag` means a command-line flag, given after `--`: `godot --path . -- --mood=sleep`.
- Distances are in screen pixels at the **Medium** pet size unless a page says otherwise.
- `text` blocks are pseudocode: the idea of the code, simplified. The real thing is linked.

## About the screenshots

Every picture is taken from a real run of Desktop Pet by [`tools/screenshots.py`](../../tools/screenshots.py), so they can be brought up to date whenever the app changes:

```bash
OLLAMA_HOST=127.0.0.1:11436 python3 tools/screenshots.py     # all of them
python3 tools/screenshots.py moods drop                      # just some
```

That writes the images into [`docs/images/`](../images). Desktop Pet's window is transparent, so each shot is placed on a soft desktop-coloured background.
