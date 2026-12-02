class_name DayTime
## What time of day it is, for greetings, sleepiness, and telling the model.

const MORNING := "morning"
const AFTERNOON := "afternoon"
const EVENING := "evening"
const NIGHT := "night"

const DAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August",
	"September", "October", "November", "December"]


static func period(hour: int) -> String:
	if hour >= 5 and hour < 12:
		return MORNING
	if hour >= 12 and hour < 17:
		return AFTERNOON
	if hour >= 17 and hour < 22:
		return EVENING
	return NIGHT


static func greeting(hour: int) -> String:
	match period(hour):
		MORNING:
			return "Good morning!"
		AFTERNOON:
			return "Good afternoon!"
		EVENING:
			return "Good evening!"
	return "You're up late!"


## Seconds of quiet before it falls asleep: sooner in the evening, sooner still at night.
static func sleep_after(hour: int) -> float:
	match period(hour):
		NIGHT:
			return 40.0
		EVENING:
			return 80.0
	return 120.0


## Whether it yawns now and then.
static func sleepy(hour: int) -> bool:
	return hour >= 21 or hour < 6


## "It's Tuesday 2 December 2026, 9:14 pm (evening)." for the system prompt.
static func describe(t: Dictionary) -> String:
	var h: int = t.hour
	var h12 := 12 if h % 12 == 0 else h % 12
	return "It's %s %d %s %d, %d:%02d %s (%s)." % [DAYS[t.weekday], t.day, MONTHS[t.month - 1], t.year,
		h12, t.minute, "am" if h < 12 else "pm", period(h)]
