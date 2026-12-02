# Getting started

Desktop Pet is what it sounds like: a little character that lives on the bottom edge of your screen, on top of your other windows, and chats with you through an AI model running on your own computer. Its first pet is **Mochi**, a jelly slime; the second is **Wisp**, a little ghost.

![Mochi waving hello when Desktop Pet starts, with a note saying: Hi, I'm Mochi! Click me to chat. Right-click for options.](../images/hello.png)

## How it works

```mermaid
flowchart LR
    You(["You"]) -- "click, drag, type" --> App["Desktop Pet<br/>Godot window"]
    App -- "your message + the chat so far" --> Ollama["Ollama<br/>on your computer"]
    Ollama -- "the answer, word by word" --> App
    App -- "Mochi reacts, the bubble fills in" --> You
```

- Desktop Pet is a **Godot** project. Install the release (one self-contained binary), or run the source with the Godot editor's binary, no build step needed.
- The AI is **[Ollama](https://ollama.com)**, which runs models locally. Desktop Pet only ever talks to the Ollama you point it at.
- Nothing is sent anywhere else. Chats are saved on your computer, in Desktop Pet's own folder.

## What you need

| | Version | Notes |
| --- | --- | --- |
| Linux | any recent desktop | needs a compositor for transparency (GNOME and KDE have one) |
| [Ollama](https://ollama.com) | any | plus at least one chat model |
| [Godot](https://godotengine.org/download) | 4.7 | only to run from source: the **standard** build, not .NET |

Optional, used when they're installed (most desktops already have some):

| Tool | For | Package (Debian/Ubuntu) |
| --- | --- | --- |
| `pdftotext` | reading PDFs you drop on it | `poppler-utils` |
| `notify-send`, `canberra-gtk-play` | reminder notifications and chimes | `libnotify-bin`, `gnome-session-canberra` |
| `xprop`, `xwininfo` | sitting on windows | `x11-utils` |
| `pw-record` or `arecord`, `spd-say` | voice | `pipewire-bin` or `alsa-utils`, `speech-dispatcher` |

## Install

First, Ollama and a small chat model:

```bash
curl -fsSL https://ollama.com/install.sh | sh
ollama pull qwen2.5:3b
```

Any chat model works. Small ones (1–4 B parameters) answer quickest and use the least memory, and qwen2.5 can also set [reminders](11-helping-out.md#reminders-and-timers).

### From a release (recommended)

1. Download `desktop-pet-<version>-linux-x86_64.tar.gz` from the [releases page](https://github.com/Jarryd-W-Hoffman/desktop-pet/releases).
2. Unpack it and run the installer:

   ```bash
   tar xzf desktop-pet-*-linux-x86_64.tar.gz
   cd desktop-pet-*-linux-x86_64
   ./install.sh
   ```

3. Start **Desktop Pet** from your apps, or run `desktop-pet`.

The installer copies the app to `~/.local/share/desktop-pet`, links `~/.local/bin/desktop-pet`, and adds a launcher entry and icon. Nothing needs root. `./install.sh --uninstall` takes it all away again (your chats and settings stay, in `~/.local/share/godot/app_userdata/Desktop Pet`, until you delete them).

```text
desktop-pet-<version>-linux-x86_64/
├── desktop-pet        ← the app: Godot and the game data in one file
├── desktop-pet.png    ← its icon
├── install.sh         ← install for you (--uninstall to remove)
├── get_voice.sh       ← optional: set up talking and listening
└── README.txt
```

Want to talk to it? Run `./get_voice.sh` too: see [Voice](12-voice.md).

### From source

1. Download Godot 4.7 and put the binary somewhere handy (the examples call it `godot`).
2. Get Desktop Pet and run it:

   ```bash
   git clone git@github.com:Jarryd-W-Hoffman/desktop-pet.git
   cd desktop-pet
   godot --path .
   ```

## Run

```bash
desktop-pet                 # installed
godot --path .              # from source
```

If your Ollama isn't on the default `127.0.0.1:11434`, say where it is:

```bash
OLLAMA_HOST=127.0.0.1:11436 desktop-pet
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

1. Mochi appears at the bottom right of your screen, waves, and says hello (good morning, afternoon or evening).
2. It asks Ollama which models are installed and picks the **smallest** local one.
3. **Click** Mochi to open the chat bubble, type a question and press <kbd>Enter</kbd>.
4. **Right-click** Mochi for the menu: a different model or pet, its colour, accessory, name and personality, reminders, voice, sizes, starting on login, and quitting.
5. Leave it alone and it'll wander about, sometimes climbing onto a window, and after two minutes it falls asleep.
6. Try dropping a text file on it, or stroking it with the pointer. [Playing with Mochi](10-playing.md) and [Helping out](11-helping-out.md) have the rest.

## Wayland

Wayland doesn't let apps choose where their windows go or keep them on top, which a desktop pet needs. So Desktop Pet asks Godot for its **X11** driver (`display_server/driver.linuxbsd="x11"` in `project.godot`), and on a Wayland session it runs through **XWayland**. You don't need to do anything; it's automatic.

## High-resolution screens

On a high-resolution screen with GNOME's `xwayland-native-scaling`, X11 apps are drawn at the screen's raw pixel size, so Mochi and the text can look small. Make them bigger from the right-click menu (**Pet size** and **Text size**, remembered), or for one run from the command line:

```bash
godot --path . -- --pet-size=2 --text-size=2
```

## Tips

- **Quit** from the right-click menu (**Quit Desktop Pet**). There's no window to close.
- **Want it every day?** Right-click ▸ **Start on login**.
- **Slow first answer?** The model is loading into memory. Desktop Pet asks Ollama to keep it loaded for 10 minutes, so the next answers start quickly.
- **No answer at all?** See [When something goes wrong](05-chatting.md#when-something-goes-wrong).

## See also

- [Meet Mochi](02-meet-mochi.md) · [Settings](06-settings.md) · [The window](07-the-window.md)
