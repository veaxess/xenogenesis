extends RefCounted

const World = preload('res://src/world/world.gd')
const STEP_RADIUS = {World.GRASS: 150.0, World.SOIL: 190.0, World.CONCRETE: 235.0, World.CERAMIC: 310.0}

var confidence := 0.0
var confirmed := false
var last_known := Vector2.INF
var memory := 0.0

func observe(dt: float, offset: Vector2, heading: float, clear: bool, light_on: bool, in_beam: bool):
	memory = maxf(0,memory-dt)
	if memory == 0:
		last_known = Vector2.INF
	var distance = offset.length()
	var alignment = Vector2.from_angle(heading).dot(offset.normalized())
	var rate = 0.0
	if clear:
		if in_beam or distance < 52:
			confidence = 1.0
			rate = 1.0
		elif alignment > .55 and distance < (435 if light_on else 245):
			rate = 6.0 if light_on else 2.4
		elif alignment > -.25 and distance < 145:
			rate = 3.0 if light_on else 1.6
	confidence = clampf(confidence + dt*(rate if rate > 0 else -2.5),0,1)
	# Residual suspicion speeds up reacquisition, but cannot track through walls.
	confirmed = rate > 0 and confidence >= 1.0

func remember(position: Vector2):
	last_known = position
	memory = 6.0

func hear_step(world: World, listener: Vector2, source: Vector2, ground: int, noise := 1.0) -> bool:
	var radius: float = STEP_RADIUS[ground]*noise
	if listener.distance_to(source) > radius:
		return false
	if not world.clear_path(listener,source):
		radius *= .45
	if listener.distance_to(source) > radius:
		return false
	# Footsteps identify a tile, not a live target.
	last_known = world.center(world.tile(source))
	memory = 3.5
	return true
