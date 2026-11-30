class_name Toss
## Throw physics for the pet window: gravity, air drag, bouncing off the screen edges and
## the floor, then sliding to a stop. Works in window-position space; `box` is the range of
## window positions that keep the pet itself on screen (its bottom edge is the floor).

const GRAVITY := 2600.0 ## px/s²
const AIR_DRAG := 0.75 ## fraction of speed kept per second in the air
const FLOOR_BOUNCE := 0.42 ## fraction of speed kept bouncing off the floor
const WALL_BOUNCE := 0.55
const MIN_BOUNCE := 240.0 ## slower than this onto the floor and it just lands
const FRICTION := 1700.0 ## px/s² while sliding along the floor
const MAX_THROW := 4200.0 ## px/s


## Velocity of a throw from recent pointer samples [{t: seconds, p: Vector2}], oldest first.
static func release_velocity(samples: Array) -> Vector2:
	if samples.size() < 2:
		return Vector2.ZERO
	var a: Dictionary = samples[0]
	var b: Dictionary = samples[-1]
	var dt: float = b.t - a.t
	if dt <= 0.0:
		return Vector2.ZERO
	return ((b.p - a.p) / dt).limit_length(MAX_THROW)


## Advances one frame. Returns {pos, vel, floor: impact speed, wall: impact speed, resting}.
static func step(pos: Vector2, vel: Vector2, dt: float, box: Rect2) -> Dictionary:
	var out := {"floor": 0.0, "wall": 0.0, "resting": false}
	var floor_y := box.end.y
	if pos.y >= floor_y - 0.5 and vel.y == 0.0:
		vel.x = move_toward(vel.x, 0.0, FRICTION * dt) # sliding
	else:
		vel.y += GRAVITY * dt
		vel *= pow(AIR_DRAG, dt)
	pos += vel * dt

	if pos.x < box.position.x or pos.x > box.end.x:
		out.wall = absf(vel.x)
		pos.x = clampf(pos.x, box.position.x, box.end.x)
		vel.x = -vel.x * WALL_BOUNCE
	if pos.y < box.position.y:
		pos.y = box.position.y
		vel.y = absf(vel.y) * WALL_BOUNCE
	if pos.y > floor_y:
		pos.y = floor_y
		out.floor = vel.y
		vel.y = -vel.y * FLOOR_BOUNCE if vel.y > MIN_BOUNCE else 0.0
		vel.x *= 0.85

	out.resting = pos.y >= floor_y - 0.5 and vel.y == 0.0 and absf(vel.x) < 15.0
	if out.resting:
		vel = Vector2.ZERO
	out.pos = pos
	out.vel = vel
	return out
