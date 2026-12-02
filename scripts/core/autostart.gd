class_name Autostart
## Builds the XDG autostart entry that starts the app when you log in.

const FILE_NAME := "desktop-pet.desktop"


## Where the entry goes: $XDG_CONFIG_HOME/autostart, or ~/.config/autostart.
static func path(config_home: String, home: String) -> String:
	var base := config_home if not config_home.is_empty() else home.path_join(".config")
	return base.path_join("autostart").path_join(FILE_NAME)


## The .desktop file. `exe` is the Godot (or exported) binary; `project` the project folder,
## or "" for an exported build; `ollama_host` is kept so it talks to the same Ollama.
static func entry(exe: String, project: String, ollama_host: String) -> String:
	var args: PackedStringArray = []
	if not ollama_host.is_empty():
		args.append_array(["env", "OLLAMA_HOST=" + ollama_host])
	args.append(exe)
	if not project.is_empty():
		args.append_array(["--path", project])
	var quoted: PackedStringArray = []
	for a in args:
		quoted.append(quote(a))
	return "\n".join([
		"[Desktop Entry]",
		"Type=Application",
		"Name=Desktop Pet",
		"Comment=A desktop pet that chats through a local AI model",
		"Exec=" + " ".join(quoted),
		"Terminal=false",
		"X-GNOME-Autostart-enabled=true",
		"",
	])


## Quotes one Exec argument per the Desktop Entry spec (only when it needs it).
static func quote(arg: String) -> String:
	var plain := true
	for c in " \t\n\"'\\><~|&;$*?#()`":
		if arg.contains(c):
			plain = false
	if plain:
		return arg.replace("%", "%%")
	var out := arg.replace("\\", "\\\\").replace("\"", "\\\"").replace("`", "\\`").replace("$", "\\$")
	return "\"" + out.replace("%", "%%") + "\""
