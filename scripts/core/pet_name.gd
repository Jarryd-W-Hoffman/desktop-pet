class_name PetName
## Cleans up a name the user typed for their pet.

const MAX_LENGTH := 24


## Trims it, squashes runs of spaces and line breaks into one space, and keeps it short.
## Returns "" when nothing is left (meaning: go back to the pet's own name).
static func clean(text: String) -> String:
	var words := text.replace("\t", " ").replace("\n", " ").replace("\r", " ").split(" ", false)
	return " ".join(words).left(MAX_LENGTH).strip_edges()
