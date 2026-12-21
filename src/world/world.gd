extends RefCounted

const SIZE = 256
const LEGACY_SIZE = 128
var extent: int
var start_tile: Vector2i
const TILE = 48
const SECTOR = 16
const START = Vector2i(SIZE / 2,SIZE / 2)
const STEPS = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
enum { CONCRETE, SHALE, CERAMIC, SOIL }
enum { SCREE, CRYSTALS, RELAY, HATCH, SURVEY_SIGN }
const RUIN_SHARE = .10

var world_seed: int
var rng := RandomNumberGenerator.new()
var walls := PackedByteArray()
var terrain := PackedByteArray()
var props := {}
var batteries: Array[Vector2] = []
var grid := AStarGrid2D.new()

func _init(value: int, legacy := false, stone_age := true):
	extent = LEGACY_SIZE if legacy else SIZE
	start_tile = Vector2i(extent / 2,extent / 2)
	world_seed = value
	rng.seed = value
	walls.resize(extent*extent)
	walls.fill(255)
	terrain.resize(extent*extent)
	var noise = FastNoiseLite.new()
	noise.seed = value
	noise.frequency = .055
	noise.fractal_octaves = 2
	for y in extent:
		for x in extent:
			var n = noise.get_noise_2d(x,y)
			terrain[y*extent+x] = SHALE if n < .07 else SOIL

	var centers = {}
	for y in range(0,extent,SECTOR):
		for x in range(0,extent,SECTOR):
			var sector = Vector2i(x,y)
			var hub = sector + Vector2i(rng.randi_range(6,10),rng.randi_range(6,10))
			centers[sector] = hub
			clear_patch(hub,rng.randi_range(5,7) if legacy else rng.randi_range(8,11))
			for i in 4:
				var offset = Vector2i(rng.randi_range(-4,4),rng.randi_range(-4,4))
				clear_patch(hub+offset,rng.randi_range(2,4))

	# Each hub joins an earlier hub; extra links create loops for evasion.
	for sector in centers:
		var left = sector + Vector2i.LEFT*SECTOR
		var up = sector + Vector2i.UP*SECTOR
		var links = rng.randf()
		if centers.has(left) and (not centers.has(up) or links < .76):
			connect_rooms(centers[sector],centers[left])
		if centers.has(up) and (not centers.has(left) or links > .24):
			connect_rooms(centers[sector],centers[up])
	connect_rooms(start_tile,centers[start_tile])
	carve(start_tile-Vector2i(4,3),start_tile+Vector2i(4,3))
	if not legacy:
		carve(start_tile-Vector2i(10,6),start_tile+Vector2i(10,6))
	if not stone_age:
		place_ruins(centers.values())
	populate(centers,stone_age)

	if stone_age:
		props[start_tile+Vector2i.LEFT*2] = SCREE
		props[start_tile+Vector2i.RIGHT*3] = CRYSTALS
	elif not legacy:
		for y in range(-2,3):
			for x in range(-5,1):
				var id = start_tile+Vector2i(x,y)
				terrain[index(id)] = CONCRETE
				props.erase(id)
		props[start_tile+Vector2i(-2,0)] = RELAY
		props[start_tile+Vector2i(-4,-1)] = HATCH
		props[start_tile+Vector2i(-4,1)] = SURVEY_SIGN

func build_navigation():
	grid.region = Rect2i(0,0,extent,extent)
	grid.cell_size = Vector2.ONE*TILE
	grid.offset = grid.cell_size*.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in extent:
		for x in extent:
			if walls[y*extent+x]:
				grid.set_point_solid(Vector2i(x,y))

func index(id: Vector2i) -> int:
	return id.y*extent+id.x

func ground(id: Vector2i) -> int:
	return terrain[index(id)]

func solid(id: Vector2i) -> bool:
	return id.x < 0 or id.y < 0 or id.x >= extent or id.y >= extent or walls[index(id)] != 0

func center(id: Vector2i) -> Vector2:
	return (Vector2(id)+Vector2(.5,.5))*TILE

func tile(p: Vector2) -> Vector2i:
	return Vector2i((p/TILE).floor())

func carve(a: Vector2i, b: Vector2i):
	for y in range(maxi(1,a.y),mini(extent-1,b.y+1)):
		for x in range(maxi(1,a.x),mini(extent-1,b.x+1)):
			walls[y*extent+x] = 0

func clear_patch(hub: Vector2i, radius: int):
	for y in range(-radius,radius+1):
		var span = int(sqrt(radius*radius-y*y))
		carve(hub+Vector2i(-span,y),hub+Vector2i(span,y))

func connect_rooms(a: Vector2i, b: Vector2i):
	var curve = Vector2(b-a).orthogonal().normalized()*rng.randf_range(-4,4)
	var steps = ceili(a.distance_to(b))
	for i in range(0,steps,2):
		var t = float(i)/steps
		var p = Vector2(a).lerp(Vector2(b),t)+curve*sin(PI*t)
		clear_patch(Vector2i(p.round()),2)

func human(kind: int) -> bool:
	return kind == CONCRETE or kind == CERAMIC

func place_ruins(hubs: Array):
	# Claim existing walkable land in clusters; never seal an escape route.
	var remaining = roundi(walls.count(0)*RUIN_SHARE)
	while remaining > 0 and not hubs.is_empty():
		var hub: Vector2i = hubs.pop_at(rng.randi_range(0,hubs.size()-1))
		if hub.distance_to(start_tile)<10:
			continue
		props[hub] = RELAY
		for radius in 5:
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if maxi(absi(x),absi(y)) != radius:
						continue
					var id = hub+Vector2i(x,y)
					if solid(id) or human(ground(id)):
						continue
					terrain[index(id)] = CERAMIC if x>=1 and y<=0 else CONCRETE
					if x == 2 and y == -2:
						props[id] = HATCH
					elif x == -3 and y == 2:
						props[id] = SURVEY_SIGN
					remaining -= 1
					if remaining == 0:
						return

func populate(centers: Dictionary, stone_age: bool):
	for sector in centers:
		var hub: Vector2i = centers[sector]
		if not props.has(hub):
			props[hub] = CRYSTALS
		var choices: Array[Vector2i] = []
		for y in SECTOR:
			for x in SECTOR:
				var id: Vector2i = sector + Vector2i(x,y)
				if not solid(id) and id.distance_to(hub)>1.5 and id.distance_to(start_tile)>3:
					choices.append(id)
		choices = choices.filter(func(id): return not props.has(id))
		for i in 5:
			var patch = choices.pop_at(rng.randi_range(0,choices.size()-1))
			if not human(ground(patch)):
				props[patch] = SCREE if i < 4 else CRYSTALS
		if not stone_age and sector != start_tile:
			batteries.append(center(choices[rng.randi_range(0,choices.size()-1)]))
	if not stone_age:
		props[start_tile+Vector2i.LEFT*3] = CRYSTALS
		batteries.append(center(start_tile+Vector2i.RIGHT*3))

func walkable(p: Vector2, radius: float) -> bool:
	for x in [-radius,radius]:
		for y in [-radius,radius]:
			if solid(tile(p+Vector2(x,y))):
				return false
	return true

func clear_path(a: Vector2, b: Vector2, margin := 0.0) -> bool:
	var first = tile(a.min(b)-Vector2.ONE*margin)
	var last = tile(a.max(b)+Vector2.ONE*margin)
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			if not solid(Vector2i(x,y)):
				continue
			var box = AABB(Vector3(x*TILE,y*TILE,-1),Vector3(TILE,TILE,2)).grow(margin)
			if box.intersects_segment(Vector3(a.x,a.y,0),Vector3(b.x,b.y,0)) != null:
				return false
	return true

func walking_ring(origin: Vector2, steps: int) -> Array:
	var start = tile(origin)
	var seen = {start:true}
	var frontier = [start]
	for depth in steps:
		var next = []
		for id in frontier:
			for step in STEPS:
				var neighbor: Vector2i = id+step
				if not seen.has(neighbor) and not solid(neighbor):
					seen[neighbor] = true
					next.append(neighbor)
		frontier = next
	return frontier

func stalker_spawn(player: Vector2) -> Vector2:
	var frontier = walking_ring(player,14)
	var far = frontier.filter(func(id): return center(id).distance_to(player)>440)
	var options = far if not far.is_empty() else frontier
	return center(options[rng.randi_range(0,options.size()-1)])
