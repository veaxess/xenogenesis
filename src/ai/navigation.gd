extends RefCounted

const World = preload('res://src/world/world.gd')
const DIRECT_PATH_LIMIT = 348.0
var world: World
var clearance: float
var route_start := Vector2i(-1,-1)
var route_end := Vector2i(-1,-1)
var route := PackedVector2Array()

func _init(map: World, radius := 10.0):
	world = map
	clearance = radius

func random_waypoint(origin: Vector2, steps: int) -> Vector2:
	var options = world.walking_ring(origin,steps)
	return world.center(options[world.rng.randi_range(0,options.size()-1)])

func advance(origin: Vector2, goal: Vector2, speed: float, dt: float) -> Vector2:
	var target = goal
	if origin.distance_to(goal) > DIRECT_PATH_LIMIT or not world.clear_path(origin,goal,clearance):
		var start = world.tile(origin)
		var end = world.tile(goal)
		if start != route_start or end != route_end:
			route = world.grid.get_point_path(start,end)
			route_start = start
			route_end = end
		target = origin
		for i in range(mini(5,route.size()-1),-1,-1):
			if world.clear_path(origin,route[i],clearance):
				target = route[i]
				break
	return origin.move_toward(target,speed*dt)
