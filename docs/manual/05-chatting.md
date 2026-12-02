# Chatting

Click Mochi and a speech bubble opens above it. Type a question, press <kbd>Enter</kbd>, and the answer streams in a few words at a time while Mochi thinks, then talks, then hops happily when it's done.

![Mochi's chat bubble open, showing a question about what to tackle first and Mochi's short answer, with "Ask Mochi anything…" in the box below.](../images/chat.png)

## How it works

```mermaid
sequenceDiagram
    participant You
    participant Bubble as ChatPanel
    participant Main as main.gd
    participant Client as ollama.gd
    participant Ollama as Ollama /api/chat
    You->>Bubble: type, press Enter
    Bubble->>Main: submitted(text)
    Main->>Main: add to history, mood = Think
    Main->>Client: chat(model, history, system prompt)
    Client->>Ollama: POST, stream true
    loop each line of the reply
        Ollama-->>Client: one JSON object
        Client-->>Main: token(piece)
        Main-->>Bubble: append_reply(piece), mood = Talk
    end
    Ollama-->>Client: done true
    Client-->>Main: finished
    Main->>Main: mood = Listen, flash Happy
```

## Using the bubble

1. **Click** Mochi. The bubble opens, Mochi waves and faces right, and the text box gets the keyboard.
2. Type and press <kbd>Enter</kbd>. Your message shows in italics.
3. Mochi **thinks** (looks up, small "o" mouth) until the first word arrives, then **talks** while the answer fills in.
4. When the answer's finished, Mochi does a happy hop with hearts.
5. **Click** Mochi again, press <kbd>Esc</kbd>, or click the **×** to close the bubble. The chat is kept, even when you quit: see [saved chats](11-helping-out.md#saved-chats).

Rather talk? Press the **🎤** beside the text box ([Voice](12-voice.md)). Code in answers is shown as code, in a monospace font on a tinted background.

While an answer is coming, new messages are ignored until it's finished.

If you close the bubble before the answer's done, it keeps arriving. When it finishes, Mochi says *"I answered you, click me to read it."*

## Who Mochi thinks it is

Every request starts with a **system prompt** built from the pet's own name and description, its [personality](06-settings.md#personality), rules that every pet shares, and a few facts about right now:

```text
You are Mochi, a small, squishy, mint-green jelly slime with a little drip on top.
You hop instead of walking, wobble when you laugh, and melt into a puddle when you nap.
Your personality: cheerful and bouncy. Sound upbeat and encouraging in every reply, with the odd
exclamation mark (like "Ooh, good one!"). Whatever your mood, keep your help clear and useful.
You live on the bottom edge of the user's screen, in a desktop app called Desktop Pet.
If asked who or what you are, answer in character: your name and the creature you are.
You are also a friendly, practical personal assistant. Your replies appear in a small speech bubble,
so keep them short: usually one to three sentences, plain text, no markdown headings or tables.
If the user needs something longer (code, a list of steps), give it, but stay compact.
It's Wednesday 2 December 2026, 2:46 pm (afternoon).
You're wearing a top hat.                                          ← if it is
On the user's computer right now: music is playing (…), the battery is at 64% and draining.
                                                                   ← React to my computer
You can set, list and cancel reminders and timers with your tools. Only set one when the user asks
you to remind them or time something.
When the user mentions something lasting about themselves (…), save it with remember. Use forget
when they ask you to, or something stops being true.                ← if the model can call tools
What you remember about the user from earlier chats (…):
- The user's name is Sam                                           ← if it remembers anything
```

So when you ask *"What are you?"*, qwen2.5:3b answers something like *"I am Mochi, a cheerful mint-green jelly slime…"*. Wisp gets its own first two lines (*"a small, friendly, moonlight-white ghost who floats a little above the ground…"*), and the colour word follows whatever colour you pick.

## What's sent

```json
{
  "model": "qwen2.5:3b",
  "messages": [
    {"role": "system", "content": "You are Mochi, …"},
    {"role": "user", "content": "…"},
    {"role": "assistant", "content": "…"},
    {"role": "user", "content": "the new message"}
  ],
  "stream": true,
  "think": false,
  "keep_alive": "10m",
  "tools": [{"type": "function", "function": {"name": "set_reminder", …}}, …]
}
```

- `think: false` stops thinking models (like qwen3) streaming a long hidden monologue before they answer.
- `keep_alive: "10m"` keeps the model loaded for 10 minutes, so the next answer starts quickly.
- `tools` is only there for models that can call tools; see [Reminders and timers](11-helping-out.md#reminders-and-timers).
- Messages can carry a file's text or a picture: see [Dropping files](11-helping-out.md#dropping-files).

### History

Only the **last 16 messages** (8 back-and-forths) go with each request, so long chats stay quick. The cut never starts on one of Mochi's answers:

```text
trim(history, 16):
  keep the last 16
  while the first one isn't from you: drop it
```

The bubble shows the whole chat either way; only what's sent is trimmed.

## Streaming

Ollama streams its answer as **NDJSON**: one JSON object per line, each with the next piece of text.

```text
{"message":{"content":"Start"},"done":false}
{"message":{"content":" with the"},"done":false}
…
{"message":{"content":""},"done":true}
```

The network hands these over in chunks that don't line up with lines, and can split a multibyte character (an emoji, an accented letter) across two chunks. So [`Ndjson`](../../scripts/core/ndjson.gd) works on **bytes**, and only turns a line into text once it has all of it:

```text
feed(buffer, chunk):
  data = buffer + chunk
  for each newline in data:
    parse the bytes before it as UTF-8 JSON (skip blank or broken lines)
  return [the objects, the bytes after the last newline]   # kept for next time

when the stream ends: parse whatever is left
```

[`ollama.gd`](../../scripts/ollama.gd) drives Godot's `HTTPClient` by hand (not `HTTPRequest`, which waits for the whole reply) and polls it every frame:

```text
every frame while a chat is going:
  poll the client
  connected, not sent yet  -> POST /api/chat with the body
  reading the body:
    status isn't 200        -> read the error, fail
    otherwise               -> feed each chunk to Ndjson
                               for each object: emit its text as a token; stop at done
  disconnected              -> finished (if sent) or failed
```

## When something goes wrong

Errors appear in the bubble, and the message that failed is taken out of the history so it isn't sent again.

| You see | What it means | What to do |
| --- | --- | --- |
| *Couldn't reach Ollama at http://127.0.0.1:11434. Is it running?* | nothing is listening there | start Ollama (`ollama serve`), or set `OLLAMA_HOST` |
| *No model yet. Pull one with `ollama pull qwen2.5:3b`, then right-click me.* | Ollama has no chat models | pull one, then right-click Mochi to refresh |
| *model "…" not found* | the chosen model was removed | pick another from the right-click menu |
| *Ollama returned HTTP 500.* (or another code) | Ollama had a problem | check Ollama's log |
| a long wait before the first word | the model is loading into memory | wait; the next answer will be quicker |

## Tips

- **Start fresh** with Right-click ▸ **New chat** (the old one goes into **Recent chats**), or **Forget this chat** to delete it; both stop an answer that's still coming.
- **Smaller models answer faster.** 1–4 B models are usually best for quick questions in a bubble.
- **Code and steps** still come through; the bubble grows up to a maximum height (which scales with the text size), then scrolls.

## See also

- [Helping out](11-helping-out.md) · [Voice](12-voice.md) · [Remembering you](13-remembering.md) · [Settings](06-settings.md) · [Making a pet](08-making-a-pet.md)
