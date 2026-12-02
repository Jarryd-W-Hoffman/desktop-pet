class_name Personality
## How the pet talks. Each preset adds a line to the system prompt and picks its greetings.

const NAMES := ["Cheerful", "Calm", "Sarcastic", "Nerdy"]

const LINES := {
	"Cheerful": "Your personality: cheerful and bouncy. Sound upbeat and encouraging in every reply, with the odd exclamation mark (like \"Ooh, good one!\").",
	"Calm": "Your personality: calm and gentle. Use short, soothing sentences and a soft, unhurried tone (like \"No rush. Let's take it one step at a time.\").",
	"Sarcastic": "Your personality: playfully sarcastic. Open every reply with a dry, teasing remark (like \"Oh, water? Groundbreaking stuff.\"), then give the real help. Tease, but never be mean.",
	"Nerdy": "Your personality: an excitable nerd. Slip a fun fact into most replies (like \"Fun fact: ...\") and enjoy explaining how things work.",
}

const HELLOS := {
	"Cheerful": "Hi, I'm %s!",
	"Calm": "Hello. I'm %s.",
	"Sarcastic": "Oh, hi. I'm %s. Thrilled, really.",
	"Nerdy": "Greetings! I'm %s.",
}

## Said after the personality line, whatever it is.
const ALWAYS := "Whatever your mood, keep your help clear and useful."


## A known preset, or the default for anything else.
static func pick(name: String) -> String:
	return name if LINES.has(name) else NAMES[0]


static func line(name: String) -> String:
	return LINES[pick(name)] + " " + ALWAYS


static func hello(name: String, pet_name: String) -> String:
	return HELLOS[pick(name)] % pet_name
