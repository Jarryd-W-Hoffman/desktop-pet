class_name Markup
## Turns a model's reply (a little markdown) into RichTextLabel BBCode: code blocks and
## `inline code` in a monospace font, **bold** in bold. Everything else is plain text.

const CODE_BG := "f1e6d0"


## Text with nothing BBCode-like left in it.
static func escape(s: String) -> String:
	return s.replace("[", "[lb]")


## Works on a reply that's still streaming in too: an unclosed ``` runs to the end.
static func reply(text: String) -> String:
	var out := ""
	var parts := text.split("```")
	for i in parts.size():
		var part := parts[i]
		if i % 2 == 1: # inside a fence: drop the language tag on its first line
			var nl := part.find("\n")
			var first := part.substr(0, nl) if nl != -1 else part
			if nl != -1 and not first.strip_edges().contains(" "):
				part = part.substr(nl + 1)
			out += "[bgcolor=#%s][code]%s[/code][/bgcolor]" % [CODE_BG, escape(part.strip_edges(false, true))]
		else:
			out += _inline(part)
	return out


static func _inline(text: String) -> String:
	var out := ""
	var ticks := text.split("`")
	for i in ticks.size():
		if i % 2 == 1 and i < ticks.size() - 1: # a closed `span`
			out += "[bgcolor=#%s][code]%s[/code][/bgcolor]" % [CODE_BG, escape(ticks[i])]
		else:
			var plain := escape(ticks[i] if i % 2 == 0 else "`" + ticks[i])
			var stars := plain.split("**")
			for j in stars.size():
				out += ("[b]%s[/b]" % stars[j]) if j % 2 == 1 and j < stars.size() - 1 else ("**" + stars[j] if j % 2 == 1 else stars[j])
	return out
