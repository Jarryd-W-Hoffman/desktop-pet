# Settings

Desktop Pet has no settings window. Everything is in the **right-click menu** on Mochi, and your choices are saved as you make them.

![The right-click menu above Mochi: the model qwen2.5:3b, Pet size, Text size, Clear chat and Quit Desktop Pet.](../images/menu.png)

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

| Item | What it does |
| --- | --- |
| *the models* | every chat model Ollama has; the one in use is ticked, ☁ marks cloud models. Pick one and Mochi says *"Switched to …"* |
| *No models found (refresh)* | shown when Ollama isn't reachable or has no chat models; click it to ask again |
| **Pet** | which pet to show (only once there's more than one). A new pet starts a fresh chat |
| **Pet size** | **Small**, **Medium** or **Large** |
| **Text size** | **Small**, **Medium** or **Large**: the chat bubble, notes and this menu |
| **Clear chat** | forgets the conversation (and stops an answer that's still coming) |
| **Quit Desktop Pet** | closes Desktop Pet |

The menu asks Ollama for its models every time it opens, so a model you've just pulled shows up straight away.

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
pet="Slime"
```

Each choice is written as you make it. Delete the file to go back to the defaults (Medium sizes, the smallest model).

## Command-line overrides

These win over the saved settings for one run, and aren't saved:

```bash
godot --path . -- --pet-size=2 --text-size=2
godot --path . -- --pet=slime
OLLAMA_HOST=127.0.0.1:11436 godot --path .
```

## Tips

- **Text too small, pet just right?** The two sizes are separate on purpose.
- **Model missing from the list?** Embedding models are left out. Otherwise check `ollama list` against the same `OLLAMA_HOST`.

## See also

- [Chatting](05-chatting.md) · [The window](07-the-window.md) · [Getting started](01-getting-started.md)
