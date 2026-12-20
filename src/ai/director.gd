extends RefCounted

const World = preload('res://src/world/world.gd')
var pressure := 0.0
var cooldown := 0.0
var hint_delay := 0.0

func tick(dt: float, distance: float, exposed: bool):
	hint_delay = maxf(0,hint_delay-dt)
	cooldown = maxf(0,cooldown-dt)
	if cooldown > 0:
		return
	if distance < 320 and exposed:
		pressure += dt*1.5
	elif distance < 490:
		pressure += dt*.6
	else:
		pressure = maxf(0,pressure-dt)
	if pressure >= 10:
		pressure = 0
		cooldown = 8.0

# Only idle patrols receive a waypoint. It never counts as sensory evidence.
func suggest(world: World, player: Vector2) -> Vector2:
	if cooldown > 0 or hint_delay > 0:
		return Vector2.INF
	hint_delay = world.rng.randf_range(7,11)
	var ring = world.walking_ring(player,world.rng.randi_range(4,6))
	return world.center(ring[world.rng.randi_range(0,ring.size()-1)])
