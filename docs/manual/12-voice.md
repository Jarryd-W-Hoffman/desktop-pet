# Voice

Talk to Mochi instead of typing, and have it read its answers out loud. Like everything else in Desktop Pet it all happens on your computer: [whisper.cpp](https://github.com/ggml-org/whisper.cpp) writes down what you say, and [Piper](https://github.com/rhasspy/piper) (or your desktop's speech-dispatcher) does the talking.

![The chat bubble while listening: a red stop button beside the text box, which says: Listening… press ■ to stop.](../images/voice.png)

## How it works

```mermaid
flowchart LR
    Mic["🎤 pressed"] --> Rec["pw-record / arecord<br/>16 kHz mono WAV"]
    Stop["■ pressed<br/>(or 30 s)"] -- "SIGINT: finish the file" --> Rec
    Rec --> Whisper["whisper.cpp<br/>(on a thread)"]
    Whisper -- "clean up" --> Send["sent like typed text"]
    Send --> Model["the model"]
    Model --> Reply["the reply"]
    Reply -- "Read replies aloud" --> Clean["no code, links,<br/>markdown or emoji"]
    Clean --> Piper["Piper → pw-play<br/>or spd-say"]
```

## Setting it up

Speech out may already work: most Linux desktops have **speech-dispatcher** (`spd-say`). For a much nicer voice, and to talk to Mochi, run the setup script once:

```bash
tools/get_voice.sh                 # from the source folder
./get_voice.sh                     # or from the unpacked release
```

It puts everything in `~/.local/share/desktop-pet/voice` (about 250 MB):

| Part | What it is | Where it comes from |
| --- | --- | --- |
| `piper/` | Piper, a fast neural text-to-speech program | the [Piper release](https://github.com/rhasspy/piper/releases) for Linux x86_64 |
| `voice.onnx` (+ `.json`) | one voice, `en_US-amy-medium` | [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices) |
| `whisper-cli` | whisper.cpp's command-line transcriber | built from source (needs `g++`; `cmake` is fetched if missing) |
| `whisper.bin` | the `base.en` speech model | [ggerganov/whisper.cpp](https://huggingface.co/ggerganov/whisper.cpp) |

At the end it checks the round trip: Piper says a sentence and whisper.cpp writes down what it heard. Then right-click Mochi ▸ **Voice ▸ Look for speech tools again**.

Options:

```bash
tools/get_voice.sh --model tiny.en        # smaller and faster, less accurate (small.en: the reverse)
tools/get_voice.sh --voice en_GB-alba-medium
tools/get_voice.sh --no-whisper           # just the voice
tools/get_voice.sh --no-piper             # just listening
```

## Talking to Mochi

1. Open the chat and press **🎤**. The button turns red (**■**), Mochi leans in to listen, and the box says *Listening… press ■ to stop*.
2. Say what you want.
3. Press **■**. Mochi looks up while whisper.cpp works it out, then sends it as if you'd typed it.

Right-click ▸ **Voice ▸ Talk to me** does the same without opening the chat first. Recording stops by itself after 30 seconds. If it didn't catch anything, Mochi says so.

```text
record:     pw-record --rate 16000 --channels 1 --format s16 heard.wav
            (or arecord -f S16_LE -r 16000 -c 1 -d 30 heard.wav)
stop:       kill -INT <recorder>          # lets it write the WAV header properly
transcribe: whisper-cli -m whisper.bin -f heard.wav -nt -np -l en -t <half your cores>
clean up:   drop [BLANK_AUDIO], (coughs) and other notes; join the lines
```

The recording is kept in Desktop Pet's user folder as `heard.wav` until the next one replaces it.

## Hearing Mochi

Tick Right-click ▸ **Voice ▸ Read replies aloud**. Each answer is spoken when it's finished, while the chat is open.

Not everything in an answer is worth hearing:

```text
code blocks       -> "(there's some code in the chat)"
`inline code`     -> just the words
[text](link)      -> the text;   bare links -> "a link"
**bold**, # headings, > quotes, - bullets -> the words, without the marks
emoji             -> left out
over 700 characters -> stop at the last full sentence: "… The rest is in the chat."
```

Sending a new message, starting to talk, or closing the chat stops it mid-sentence.

With Piper, the text is passed to a small shell pipeline as an argument, never pasted into the command, so nothing in a reply can run as a command:

```text
sh -c 'printf "%s" "$1" | "$2" --model "$3" --output_file "$4" && exec "$5" "$4"' \
      sh  <text> <piper> <voice.onnx> said.wav <pw-play>
```

## The Voice menu

![The Voice submenu: Talk to me; Read replies aloud; Speech out: speech-dispatcher; Speech in: not set up; Look for speech tools again.](../images/voice-menu.png)

| Item | |
| --- | --- |
| **Talk to me** / **Stop listening** | starts or stops recording |
| **Read replies aloud** | on or off (greyed out with no way to speak) |
| *Speech out: …* | Piper, speech-dispatcher, or not found |
| *Speech in: …* | whisper.cpp, or not set up |
| **Look for speech tools again** | after running the setup script, or installing something |

## Tips

- **Mic not working?** Check it in your desktop's sound settings first: Desktop Pet records from the default input.
- **Transcription slow?** Run the setup again with `--model tiny.en`: it's several times faster than `base.en`, at some cost in accuracy.
- **Want another voice?** Browse the [Piper voice samples](https://rhasspy.github.io/piper-samples/) and pass its name to `--voice`.

## See also

- [Chatting](05-chatting.md) · [Helping out](11-helping-out.md) · [Settings](06-settings.md)
