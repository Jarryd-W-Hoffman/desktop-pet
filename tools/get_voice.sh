#!/usr/bin/env bash
# Sets up Desktop Pet's voice, all running on this computer:
#   speech out - Piper (https://github.com/rhasspy/piper) and one of its voices
#   speech in  - whisper.cpp (https://github.com/ggml-org/whisper.cpp), built here, and a model
# Everything goes in ~/.local/share/desktop-pet/voice (about 250 MB). Then right-click
# the pet ▸ Voice ▸ Look for speech tools again.
#
#   tools/get_voice.sh [--model tiny.en|base.en|small.en] [--voice en_US-amy-medium]
#                      [--no-piper] [--no-whisper]
set -euo pipefail

MODEL="base.en"
VOICE="en_US-amy-medium"
PIPER=1
WHISPER=1
while [[ $# -gt 0 ]]; do
	case "$1" in
		--model) MODEL="$2"; shift ;;
		--voice) VOICE="$2"; shift ;;
		--no-piper) PIPER=0 ;;
		--no-whisper) WHISPER=0 ;;
		-h|--help) sed -n '2,10p' "$0"; exit 0 ;;
		*) echo "unknown option: $1" >&2; exit 2 ;;
	esac
	shift
done

DIR="${XDG_DATA_HOME:-$HOME/.local/share}/desktop-pet/voice"
PIPER_RELEASE="2023.11.14-2"
WHISPER_TAG="v1.9.6"
CMAKE_VERSION="4.5.1"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$DIR"

fetch() { # url dest: skipped if dest is already there, so reruns pick up where they stopped
	if [[ -s "$2" ]]; then
		echo "  have $(basename "$2")"
		return
	fi
	echo "  downloading $(basename "$2")…"
	if [[ -t 2 ]]; then
		curl -fL --progress-bar -o "$2.part" "$1"
	else # not a terminal (e.g. run from another program): a line every few seconds instead
		curl -fsSL -o "$2.part" "$1" &
		local pid=$!
		while kill -0 "$pid" 2>/dev/null; do
			sleep 4
			[[ -f "$2.part" ]] && echo "    $(( $(stat -c %s "$2.part") / 1048576 )) MB"
		done
		wait "$pid"
	fi
	mv "$2.part" "$2"
}

# Runs a long, quiet command, saying it's still going every 20 s.
busy() { # label command...
	local label="$1"; shift
	"$@" &
	local pid=$! start=$SECONDS
	while kill -0 "$pid" 2>/dev/null; do
		sleep 2
		(( (SECONDS - start) % 20 < 2 && SECONDS - start >= 20 )) && echo "    still $label ($(( SECONDS - start )) s)" >&2
	done
	wait "$pid"
}

if [[ $PIPER == 1 ]]; then
	echo "Speech out: Piper with the $VOICE voice"
	if [[ ! -x "$DIR/piper/piper" ]]; then
		fetch "https://github.com/rhasspy/piper/releases/download/$PIPER_RELEASE/piper_linux_x86_64.tar.gz" "$WORK/piper.tar.gz"
		tar -C "$DIR" -xzf "$WORK/piper.tar.gz" # unpacks to piper/
	fi
	# Voices are named <lang>_<REGION>-<name>-<quality>, stored under lang/lang_REGION/name/quality/.
	# A different voice than last time: replace it.
	[[ "$(cat "$DIR/voice.name" 2>/dev/null)" == "$VOICE" ]] || rm -f "$DIR/voice.onnx" "$DIR/voice.onnx.json"
	IFS='-' read -r LANG_REGION NAME QUALITY <<<"$VOICE"
	BASE="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${LANG_REGION%%_*}/$LANG_REGION/$NAME/$QUALITY/$VOICE.onnx"
	fetch "$BASE" "$DIR/voice.onnx"
	fetch "$BASE.json" "$DIR/voice.onnx.json"
	echo "$VOICE" >"$DIR/voice.name"
fi

if [[ $WHISPER == 1 ]]; then
	echo "Speech in: whisper.cpp $WHISPER_TAG with the $MODEL model"
	if [[ ! -x "$DIR/whisper-cli" ]]; then
		command -v g++ >/dev/null || { echo "whisper.cpp needs a C++ compiler: sudo apt install build-essential" >&2; exit 1; }
		CMAKE="$(command -v cmake || true)"
		if [[ -z "$CMAKE" ]]; then
			echo "  no cmake: using Kitware's prebuilt CMake $CMAKE_VERSION for this build only"
			fetch "https://github.com/Kitware/CMake/releases/download/v$CMAKE_VERSION/cmake-$CMAKE_VERSION-linux-x86_64.tar.gz" "$WORK/cmake.tar.gz"
			tar -C "$WORK" -xzf "$WORK/cmake.tar.gz"
			CMAKE="$WORK/cmake-$CMAKE_VERSION-linux-x86_64/bin/cmake"
		fi
		echo "  fetching the whisper.cpp source…"
		git -c advice.detachedHead=false clone -q --depth 1 --branch "$WHISPER_TAG" \
			https://github.com/ggml-org/whisper.cpp "$WORK/whisper.cpp" 2>"$WORK/git.log" \
			|| { cat "$WORK/git.log" >&2; exit 1; }
		echo "  building (a few minutes)…"
		"$CMAKE" -S "$WORK/whisper.cpp" -B "$WORK/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
			-DWHISPER_BUILD_TESTS=OFF -DWHISPER_BUILD_EXAMPLES=ON -DWHISPER_SDL2=OFF >"$WORK/cmake.log" 2>&1 \
			|| { tail -20 "$WORK/cmake.log" >&2; exit 1; }
		busy building "$CMAKE" --build "$WORK/build" -j "$(nproc)" --target whisper-cli >>"$WORK/cmake.log" \
			|| { tail -20 "$WORK/cmake.log" >&2; exit 1; }
		install -m 755 "$WORK/build/bin/whisper-cli" "$DIR/whisper-cli"
	fi
	[[ "$(cat "$DIR/whisper.name" 2>/dev/null)" == "$MODEL" ]] || rm -f "$DIR/whisper.bin"
	fetch "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$MODEL.bin" "$DIR/whisper.bin"
	echo "$MODEL" >"$DIR/whisper.name"
fi

# Round trip: Piper says something, whisper.cpp writes down what it heard.
if [[ -x "$DIR/piper/piper" && -x "$DIR/whisper-cli" && -f "$DIR/voice.onnx" && -f "$DIR/whisper.bin" ]]; then
	echo "Checking: Piper speaks, whisper.cpp listens…"
	echo "Hello, I am your desktop pet." | "$DIR/piper/piper" --model "$DIR/voice.onnx" --output_file "$WORK/said.wav" >/dev/null 2>&1
	# Piper speaks at 22 kHz and whisper.cpp wants 16 kHz (the app records at 16 kHz), so resample.
	python3 -I - "$WORK/said.wav" "$WORK/said16.wav" <<'PY'
import array, sys, wave
with wave.open(sys.argv[1]) as w:
    rate, data = w.getframerate(), array.array("h", w.readframes(w.getnframes()))
n = int(len(data) * 16000 / rate)
out = array.array("h", (data[min(len(data) - 1, int(i * rate / 16000))] for i in range(n)))
with wave.open(sys.argv[2], "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000); w.writeframes(out.tobytes())
PY
	HEARD="$("$DIR/whisper-cli" -m "$DIR/whisper.bin" -f "$WORK/said16.wav" -nt -np -l en 2>/dev/null | tr -s ' \n' ' ' | sed 's/^ //; s/ $//' || true)"
	echo "  said:  Hello, I am your desktop pet."
	echo "  heard: ${HEARD:-(nothing)}"
fi
echo "Done. Right-click the pet ▸ Voice ▸ Look for speech tools again."
