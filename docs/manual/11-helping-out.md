# Helping out

Mochi can do more than chat. Hand it a file and it reads it; copy some text and it explains it; ask it to remind you about something and it will, on time, even after a restart. And your chats are kept, so you can pick up where you left off.

![A text file of standup notes dropped on Mochi, who summarises it in the chat bubble.](../images/drop-file.png)

## How it works

```mermaid
flowchart LR
    File["a file dropped on Mochi"] --> Kind{"what is it?"}
    Kind -- "text or code" --> Prompt["the text, fenced,<br/>up to 6,000 characters"]
    Kind -- "PDF" --> PDF["pdftotext<br/>(first 20 pages)"] --> Prompt
    Kind -- "picture" --> Vision{"vision model?"}
    Vision -- "yes" --> Image["sent as an image"]
    Copied["copied or highlighted text"] --> Prompt
    Prompt --> Chat["the chat"]
    Image --> Chat
    Chat <--> Model["the model,<br/>with reminder tools"]
    Model --> Reminders[("reminders.json")]
    Chat --> Saved[("chats.json")]
```

## Dropping files

1. Drag a file from your file manager and drop it on Mochi.
2. Mochi gulps it down (a little squish) and opens the chat with **File: name · Summarise it in a few sentences.**
3. Once it's answered, ask anything else about the file: it stays in the conversation.

| You drop | Mochi |
| --- | --- |
| Text or code (any file that's valid UTF-8) | reads the first 6,000 characters |
| A PDF | reads the text of its first 20 pages with `pdftotext` (from poppler-utils) |
| A picture (PNG, JPEG, WebP, GIF, BMP) | looks at it, if the model can see pictures (qwen2.5vl, llava…); otherwise it says so |
| Anything else | says it can't read that |

Only the first file is read if you drop several. The file's contents go into the message inside a fenced code block, with any ``` in the file turned into ''' so it can't close the fence early and pass itself off as your words:

```text
prompt = Here's a file called notes.txt:
         ```
         the first 6,000 characters   (``` inside becomes ''')
         ```
         (That's the first 6000 characters; the file is longer.)   ← only if it is
         Summarise it in a few sentences.
```

## Help with copied text

Copied an error message, a paragraph you can't make sense of, or some code?

- Right-click ▸ **Help with copied text**, or
- **Middle-click** Mochi while the text is highlighted (no copying needed: it uses the highlighted text, the X11 "primary selection").

Mochi asks the model what it is and how to deal with it, and shows **"the first few words…" · What's this?** in the chat.

![Mochi explaining a copied Python traceback, with code in a monospace font on a tinted background.](../images/clipboard.png)

## Code in answers

Answers with code are shown as code: fenced blocks and `inline code` in a monospace font on a tinted background, and **bold** as bold. A reply still being written with an unclosed fence shows as code as it streams.

## Saved chats

Your conversation is saved to `chats.json` after every answer and comes back when you start Desktop Pet again.

| Right-click ▸ | What it does |
| --- | --- |
| **New chat** | puts the current chat in **Recent chats** and starts an empty one |
| **Recent chats ▸** | the last ten, titled by their first question; pick one to carry on with it (the current one is kept) |
| **Forget this chat** | deletes the current chat for good |

Pictures you dropped aren't saved (they're big), just the words around them. Screenshot and demo runs (`--shot`, `--demo`) never touch your saved chats.

## Reminders and timers

Ask in your own words:

- *"Remind me to stretch in 20 minutes."*
- *"Remind me about the standup at 9:45."* (a time that's already passed today means tomorrow)
- *"What reminders do I have?"*
- *"Cancel the stretch reminder."*

![Mochi bouncing and waving under a note that says: Time to stretch! (click me).](../images/reminder.png)

### How the model sets them

The model doesn't just say it'll remind you; it calls a tool, and Desktop Pet does the work. When you choose a model, Desktop Pet asks Ollama what it can do (`/api/show`). If the answer includes `tools`, every message offers three:

| Tool | Arguments | Desktop Pet |
| --- | --- | --- |
| `set_reminder` | `message`, and `in_minutes` or `at` ("15:30") | saves it and replies "Reminder set in 20 min: stretch" |
| `list_reminders` | none | replies with the list |
| `cancel_reminder` | `message` (or part of it) | removes every reminder whose text contains it |

```text
send the message, with the tools
while the reply asks for tools (at most 3 rounds):
  run each one, add its result to the conversation
  ask the model again
show the model's answer
```

qwen2.5, llama3.1 and later, and mistral can call tools. With a model that can't, reminders aren't offered and Mochi just chats.

### When one goes off

- A note with the message (and *"(click me)"*), and Mochi **bounces and waves** every second or so.
- A **desktop notification** (`notify-send`) and a **chime** (`canberra-gtk-play`), if you have them.
- It keeps going for up to a minute. **Click Mochi** to stop it.
- Reminders that came due while Desktop Pet was closed go off when it starts, as *"While I was away: …"*.

### The Reminders menu

Right-click ▸ **Reminders ▸** lists what's coming up (*"Stretch your legs, in 20 min"*). Click one to cancel it. **Focus for 25 minutes** sets a focus timer without asking the model.

![The Reminders submenu: Click one to cancel it; Stretch your legs, in 20 min; Focus for 25 minutes.](../images/reminders-menu.png)

## Tips

- **Want a quick test?** `--remind="Time to stretch!" --remind-in=5` sets one off five seconds after starting.
- **Long file?** Ask about a part of it: "what does the section on billing say?" Only the first 6,000 characters are read, so for big files paste the part you care about instead.
- **Reminder didn't stick?** Check the model can call tools: small or old models sometimes answer "Sure!" without calling one. qwen2.5:3b handles it well.

## See also

- [Chatting](05-chatting.md) · [Voice](12-voice.md) · [Remembering you](13-remembering.md) · [Settings](06-settings.md)
