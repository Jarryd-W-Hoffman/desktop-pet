# Getting started

Desktop Pet is what it sounds like: a little character that lives on the bottom edge of your screen, on top of your other windows, and chats with you through an AI model running on your own computer. Its first pet is **Mochi**, a jelly slime.

![Mochi waving hello when Desktop Pet starts, with a note saying: Hi, I'm Mochi! Click me to chat. Right-click for options.](../images/hello.png)

## How it works

```mermaid
flowchart LR
    You(["You"]) -- "click, drag, type" --> App["Desktop Pet<br/>Godot window"]
    App -- "your message + the chat so far" --> Ollama["Ollama<br/>on your computer"]
    Ollama -- "the answer, word by word" --> App
    App -- "Mochi reacts, the bubble fills in" --> You
```

- Desktop Pet is a **Godot** project: you run it with the Godot editor's binary, no build step needed.
- The AI is **[Ollama](https://ollama.com)**, which runs models locally. Desktop Pet only ever talks to the Ollama you point it at.
- Nothing is sent anywhere else, and chats aren't saved.

## What you need

| | Version | Notes |
| --- | --- | --- |
| Linux | any recent desktop | needs a compositor for transparency (GNOME and KDE have one) |
| [Godot](https://godotengine.org/download) | 4.7 | the **standard** build, not .NET |
| [Ollama](https://ollama.com) | any | plus at least one chat model |

## Install

1. Install Ollama and pull a small chat model:

   ```bash
   curl -fsSL https://ollama.com/install.sh | sh
   ollama pull qwen2.5:3b
   ```

   Any chat model works. Small ones (1–4 B parameters) answer quickest and use the least memory.

2. Download Godot 4.7 and put the binary somewhere handy (the examples call it `godot`).

3. Get Desktop Pet:

   ```bash
   git clone git@github.com:Jarryd-W-Hoffman/desktop-pet.git
   cd desktop-pet
   ```

## Run

```bash
godot --path .
```

If your Ollama isn't on the default `127.0.0.1:11434`, say where it is:

```bash
OLLAMA_HOST=127.0.0.1:11436 godot --path .
OLLAMA_HOST=http://my-box.lan:11434 godot --path .
```

`OLLAMA_HOST` takes the same forms Ollama itself does:

```text
""                        -> 127.0.0.1:11434
"0.0.0.0:11437"           -> 127.0.0.1:11437    (a bind address means "this machine")
"http://box.lan:9000/"    -> box.lan:9000
"https://ollama.example"  -> ollama.example:443 over TLS
```

## The first minute

1. Mochi appears at the bottom right of your screen, waves, and says hello.
2. It asks Ollama which models are installed and picks the **smallest** local one.
3. **Click** Mochi to open the chat bubble, type a question and press <kbd>Enter</kbd>.
4. **Right-click** Mochi for the menu: a different model, its colour and name, bigger or smaller sizes, clearing the chat, quitting.
5. Leave it alone and it'll wander about, and after two minutes it falls asleep.

## Wayland

Wayland doesn't let apps choose where their windows go or keep them on top, which a desktop pet needs. So Desktop Pet asks Godot for its **X11** driver (`display_server/driver.linuxbsd="x11"` in `project.godot`), and on a Wayland session it runs through **XWayland**. You don't need to do anything; it's automatic.

## High-resolution screens

On a high-resolution screen with GNOME's `xwayland-native-scaling`, X11 apps are drawn at the screen's raw pixel size, so Mochi and the text can look small. Make them bigger from the right-click menu (**Pet size** and **Text size**, remembered), or for one run from the command line:

```bash
godot --path . -- --pet-size=2 --text-size=2
```

## Tips

- **Quit** from the right-click menu (**Quit Desktop Pet**). There's no window to close.
- **Slow first answer?** The model is loading into memory. Desktop Pet asks Ollama to keep it loaded for 10 minutes, so the next answers start quickly.
- **No answer at all?** See [When something goes wrong](05-chatting.md#when-something-goes-wrong).

## See also

- [Meet Mochi](02-meet-mochi.md) · [Settings](06-settings.md) · [The window](07-the-window.md)
