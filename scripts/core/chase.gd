class_name Chase
## When to chase the pointer: it has to be moving quickly, low on the screen, and not
## too far away, and the pet mustn't have chased it recently.

const NEAR := 450.0 ## px to either side of the pet
const LOW := 320.0 ## px above the floor
const FAST := 600.0 ## px/s
const CHANCE := 0.6 ## per second, once all of that is true
const SPEED := 160.0 ## px/s while chasing (walking is 70)
const CATCH := 26.0 ## px: close enough to pounce
const GIVE_UP := 4.0 ## seconds


## Whether the pointer is tempting: near, low and fast.
static func tempting(dx: float, above_floor: float, speed: float) -> bool:
	return absf(dx) < NEAR and above_floor >= 0.0 and above_floor < LOW and speed > FAST
