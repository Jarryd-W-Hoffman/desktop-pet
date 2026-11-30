class_name Toss
## Throw physics for the pet window: gravity, a little air drag, bouncing off the screen
## edges and the floor, then a short slide to a stop. Works in window-position space;
## `box` is the range of window positions that keep the pet itself on screen (its bottom
## edge is the floor). Tuned for a slime: heavy, soft landings, not a rubber ball.

const GRAVITY := 6500.0 ## px/s² (a fall across the whole screen takes about 0.8 s)
const AIR_DRAG := 0.9 ## fraction of speed kept per second in the air
const FLOOR_BOUNCE := 0.28 ## fraction of speed kept bouncing off the floor
const WALL_BOUNCE := 0.18 ## a slime splats on a wall rather than rebounding
const WALL_GRIP := 0.45 ## fraction of vertical speed kept when it hits a wall
const CEILING_BOUNCE := 0.3
const MIN_BOUNCE := 700.0 ## slower than this onto the floor and it just lands
const FRICTION := 6000.0 ## px/s² while sliding along the floor
const MAX_THROW := 7000.0 ## px/s
const STEP := 1.0 / 240.0 ## fixed physics step, whatever the frame rate
const SAMPLE_WINDOW := 0.1 ## seconds of pointer history a throw is measured over
const STILL_BEFORE_RELEASE := 0.06 ## pointer stopped this long before letting go: no throw


## Velocity of a throw from pointer samples [{t: seconds, p: Vector2}] (oldest first),
## released at time `now`. A least-squares fit over the last SAMPLE_WINDOW, so one
## jittery sample can't fling the pet across the screen.
static func release_velocity(samples: Array, now: float) -> Vector2:
	if samples.is_empty() or now - samples[-1].t > STILL_BEFORE_RELEASE:
		return Vector2.ZERO
	var recent := samples.filter(func(s: Dictionary) -> bool: return now - s.t <= SAMPLE_WINDOW)
	if recent.size() < 2:
		return Vector2.ZERO
	var mt := 0.0
	var mp := Vector2.ZERO
	for s: Dictionary in recent:
		mt += s.t
		mp += s.p
	mt /= recent.size()
	mp /= recent.size()
	var num := Vector2.ZERO
	var den := 0.0
	for s: Dictionary in recent:
		num += (s.t - mt) * (s.p - mp)
		den += (s.t - mt) * (s.t - mt)
	if den <= 0.0:
		return Vector2.ZERO
	return (num / den).limit_length(MAX_THROW)


## Advances `dt` seconds in fixed steps. Returns {pos, vel, floor: hardest floor impact,
## wall: hardest wall impact, resting}.
static func advance(pos: Vector2, vel: Vector2, dt: float, box: Rect2) -> Dictionary:
	var out := {"pos": pos, "vel": vel, "floor": 0.0, "wall": 0.0, "resting": false}
	var steps := maxi(1, ceili(dt / STEP))
	for i in steps:
		var r := step(out.pos, out.vel, dt / steps, box)
		out.pos = r.pos
		out.vel = r.vel
		out.floor = maxf(out.floor, r.floor)
		out.wall = maxf(out.wall, r.wall)
		if r.resting:
			out.resting = true
			break
	return out


## One physics step. Returns {pos, vel, floor: impact speed, wall: impact speed, resting}.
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
		vel.y *= WALL_GRIP # sticks for a moment, then slides down
	if pos.y < box.position.y:
		pos.y = box.position.y
		vel.y = absf(vel.y) * CEILING_BOUNCE
	if pos.y > floor_y:
		pos.y = floor_y
		out.floor = vel.y
		vel.y = -vel.y * FLOOR_BOUNCE if vel.y > MIN_BOUNCE else 0.0
		vel.x *= 0.6 # a slime grips when it lands

	out.resting = pos.y >= floor_y - 0.5 and vel.y == 0.0 and absf(vel.x) < 15.0
	if out.resting:
		vel = Vector2.ZERO
	out.pos = pos
	out.vel = vel
	return out
