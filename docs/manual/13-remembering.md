# Remembering you

Tell Mochi your name, your cat's name or what you're learning, and it remembers it in every chat after, even after a restart. You can see everything it knows in the menu and make it forget any of it. Memories are stored only on your computer, in one small file.

![The Memories submenu: Click one to forget it; Your name is Sam; You're learning to play the cello; You have a cat named Biscuit; You live in Brisbane; Forget everything; a ticked Pick up things I mention.](../images/memories.png)

## How it works

Mochi learns things in two ways. You can ask it directly, and it also notices things you mention in passing:

```mermaid
flowchart TD
    You["you send a message"] --> Chat["the model answers<br/>(it can call remember / forget)"]
    Chat --> Done["reply finished"]
    Done --> Mentions{"says something about you?<br/>my · I'm · I love · I live…"}
    Mentions -- no --> Nothing["nothing more"]
    Mentions -- yes --> Extract["a second, short question to the model:<br/>which lasting facts are in this message?"]
    Extract --> Grounded{"is each fact really<br/>in what you wrote?"}
    Grounded -- yes --> Save["saved to memories.json<br/>💭 I'll remember: …"]
    Grounded -- no --> Drop["dropped"]
    Save --> Prompt["every chat after:<br/>listed in the system prompt"]
```

Why two ways? Small models like `qwen2.5:3b` hardly ever think to call a `remember` tool on their own in the middle of a conversation; in testing it didn't once in two runs. They're good at a narrow question asked on its own, though, so after each reply Mochi asks exactly that.

## Telling it things

Just chat. Mentioning something is enough:

> **You:** Hi! My name's Sam, and I'm learning to play the cello.
> **Mochi:** Nice to meet you, Sam! …
> *💭 I'll remember: Your name is Sam; You're learning to play the cello*

What it keeps:

- your name
- people and pets in your life, with their names
- where you live, and your job
- hobbies, and what you're learning or working on
- things you love or hate

What it leaves out: what you're doing today, passing moods, questions and requests. *"I'm making pasta tonight"* and *"My code won't compile"* aren't saved.

You can also be direct: *"remember that I'm vegetarian"*. A model that can call tools saves it with `remember`.

## Seeing and forgetting

Right-click ▸ **Memories ▸** lists what Mochi knows, in your words ("You have a cat named Biscuit").

- **Click one** to forget it.
- **Forget everything** clears them all.
- **Pick up things I mention** turns off noticing things in passing. It still remembers what you ask it to.

Or ask: *"I gave up the cello, please forget that."* The model calls `forget` with a word or two, and every memory that matches goes. The match is loose, so "playing the cello" finds "learning to play cello".

## Picking out facts

The second question uses Ollama's [structured outputs](https://ollama.com/blog/structured-outputs): the answer has to be JSON in the form `{"facts": [...]}`. The question comes with a few worked examples, given as earlier turns, because small models follow examples far better than rules:

```text
system:    List what this message reveals about the person who wrote it that would
           still be true next month. Include … Leave out … Each item starts "The user".
user:      My dog Rex chewed my shoes again!
assistant: {"facts": ["The user has a dog called Rex"]}
user:      What's the capital of Peru?
assistant: {"facts": []}
…
user:      <your message>
```

Small models also copy their examples. Asked about *"I work as a nurse"*, one answered *"Priya works as a nurse"*, Priya being an example name. So every fact is checked against what you actually wrote before it's saved:

```text
grounded(fact, message):
  any name in the fact (a capitalised word) not in the message  -> drop    ("Priya …")
  hedging or about now: not, may, today, tonight, in the process -> drop    ("… cooking pasta tonight")
  shares no real word with the message                           -> drop    (made-up facts)
  otherwise                                                      -> keep
```

It only runs for messages that say something about you (they contain *my*, *I'm*, *I love* and the like), so most messages cost nothing extra. It runs after the reply has finished, so it never slows an answer down.

## Where they're kept

`memories.json` in Desktop Pet's user folder, next to `settings.cfg`:

```json
[
	{ "at": 1796191548, "text": "The user's name is Sam" },
	{ "at": 1796191602, "text": "The user has a cat named Biscuit" }
]
```

It holds at most 40; past that the oldest goes. Each chat's system prompt ends with them:

```text
What you remember about the user from earlier chats (use it naturally; don't list it back unless asked):
- The user's name is Sam
- The user has a cat named Biscuit
```

## Tips

- **Something wrong in there?** Click it in **Memories ▸** to forget it. Small models get things wrong now and then.
- **Bigger models remember better.** They pick facts out more reliably, and are more likely to use `remember` and `forget` themselves.
- **Want to see the menu with pretend memories?** `--memories="The user's name is Sam|The user has a cat"`.

## See also

- [Chatting](05-chatting.md) · [Helping out](11-helping-out.md) · [Settings](06-settings.md)
