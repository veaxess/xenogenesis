extends Node2D

const World = preload('res://src/world/world.gd')
const TILE = World.TILE
const HALF = TILE / 2
const INK = Color('1b1c19')
const RUST = Color('985236')
const BONE = Color('dbd4b6')
const SLAB = Rect2(-HALF,-HALF,TILE,TILE)
var world: World
var focus := Vector2i(-1,-1)
var rng := RandomNumberGenerator.new()

func follow(player: Vector2):
	var id = world.tile(player)
	if focus != id:
		focus = id
		queue_redraw()

func _draw():
	if not world:
		return
	var nearby = []
	for y in range(focus.y-5,focus.y+6):
		for x in range(focus.x-8,focus.x+9):
			var id = Vector2i(x,y)
			nearby.append(id)
			draw_set_transform(world.center(id))
			draw_rect(SLAB,INK if world.solid(id) else Color('63553f'))
	# Scatter beyond tile edges so grass and scree blend across the grid.
	for id in nearby:
		rng.seed = world.world_seed ^ (world.index(id)*7919)
		draw_set_transform(world.center(id))
		if world.solid(id):
			cliff(id)
		elif world.human(world.ground(id)):
			foundation(id)
		else:
			wilderness(world.ground(id))
	for id in nearby:
		if not world.props.has(id):
			continue
		rng.seed = world.world_seed ^ world.index(id)
		draw_set_transform(world.center(id))
		match world.props[id]:
			World.FERNS: fern(Vector2.ZERO,1.0)
			World.SPORES: seed_pods()
			World.RELAY: relay()
			World.HATCH: hatch()
			World.SURVEY_SIGN: signpost()
	draw_set_transform(Vector2.ZERO)

func spot() -> Vector2:
	return Vector2(rng.randi_range(-HALF,HALF),rng.randi_range(-HALF,HALF))

func wilderness(kind: int):
	var grassy = kind == World.GRASS
	for i in 15:
		var shade = Color('4759348c') if grassy else Color('96745268')
		draw_circle(spot(),rng.randf_range(4,15),shade.darkened(rng.randf()*.35),true,-1,false)
	for i in (16 if grassy else 4):
		var p = spot()
		var color = Color('78833f').lerp(Color('b8a85e'),rng.randf())
		for j in 3:
			var tip = p+Vector2(j*4-2,-rng.randi_range(3,10))
			draw_line(p,tip,Color('303823'),2)
			draw_line(p,tip+Vector2.RIGHT,color,1)
	for i in (4 if grassy else 11):
		var p = spot()
		var r = rng.randf_range(.7,2.7)
		draw_circle(p,r,Color('382d26'))
		draw_circle(p-Vector2.ONE,r*.7,Color('a49874'))
	if rng.randf()<.16:
		var branch = spot()*.6
		for i in 5:
			var tip = branch+Vector2(rng.randi_range(-4,6),-5)
			draw_line(branch,tip,Color('39281e'),3)
			draw_line(tip,tip+spot()*.35,Color('473529'),1)
			branch = tip

func cliff(id: Vector2i):
	for step in World.STEPS:
		if world.solid(id+step):
			continue
		var edge = Vector2(step)*22
		var along = Vector2(step).orthogonal()
		for i in 5:
			var p = edge*.69 + along*(i-2)*10
			var r = rng.randf_range(8,14)
			draw_circle(p,r+2,Color('141715'))
			draw_circle(p,r,Color('4c4c43'))
			draw_circle(p+edge*.18,r*.66,Color('766e59'))
			for j in 4:
				draw_circle(p+spot()*.4,rng.randf_range(1,4),Color('3c492e'))
		if rng.randf()<.45:
			fern(edge,.65)

func fern(p: Vector2, scale_factor: float):
	for i in 7:
		var ray = Vector2.from_angle(i*TAU/7+rng.randf()*.3)*rng.randf_range(16,26)*scale_factor
		var side = ray.orthogonal()*.22
		draw_line(p,p+ray,Color('303e25'),2)
		for j in 4:
			var root = p+ray*(.15+j*.19)
			for s in [-1,1]:
				var tip = root+ray*.23+side*s*(1-j*.16)
				draw_line(root,tip,Color('243d27'),4)
				draw_line(root,tip,Color('76964e'),2)

func seed_pods():
	fern(Vector2(3,8),.82)
	for i in 6:
		var bulb = spot()*.68-Vector2(0,6)
		draw_line(Vector2(0,12),bulb,Color('9d9270'),1.6)
		draw_circle(bulb,5,Color('292335'))
		draw_circle(bulb,3.8,Color('895471'))
		draw_arc(bulb,3,-PI,0,8,Color('ecaaa3'),1.7)
		draw_circle(bulb,1.3,Color('a5efd2'))

func foundation(id: Vector2i):
	var ceramic = world.ground(id)==World.CERAMIC
	draw_rect(SLAB,Color('829283') if ceramic else Color('77766e'))
	var size = HALF if ceramic else TILE
	for x in range(-HALF,HALF,size):
		for y in range(-HALF,HALF,size):
			draw_rect(Rect2(x,y,size,size),Color('424744'),1)
	var crack = spot()*.6
	for i in 5:
		var tip = crack+Vector2(rng.randi_range(-6,6),4)
		draw_line(crack,tip,Color('423c33'),1)
		crack = tip
	for i in 14:
		draw_circle(spot(),rng.randf_range(1,6),Color(.21,.12,.04,.19))
	for step in World.STEPS:
		var other = id+step
		if world.solid(other) or not world.human(world.ground(other)):
			var edge = Vector2(step)*19
			var axis = Vector2(step).orthogonal()*24
			draw_line(edge-axis,edge+axis,INK,5)
			draw_line(edge-axis,edge+axis,Color('cf9949'),2)
			fern(edge,.52)

func relay():
	var cable = PackedVector2Array([Vector2(-45,16),Vector2(-28,2),Vector2(-20,11),Vector2(-10,8)])
	draw_polyline(cable,INK,3)
	draw_rect(Rect2(-19,-20,38,40),INK)
	draw_rect(Rect2(-17,-18,34,36),RUST)
	draw_rect(Rect2(-14,-15,28,21),Color('263949'))
	for x in range(-14,15,7):
		draw_line(Vector2(x,-15),Vector2(x,6),Color('70969b'))
	for y in [-15,-8,-1,6]:
		draw_line(Vector2(-14,y),Vector2(14,y),Color('70969b'))
	for x in [-11,-6,-1,4]:
		draw_rect(Rect2(x,9,3,6),INK)
	fern(Vector2(16,13),.64)

func hatch():
	draw_rect(Rect2(-21,-21,42,42),INK)
	draw_rect(Rect2(-19,-19,38,38),Color('55574e'))
	draw_circle(Vector2.ZERO,16,RUST)
	draw_circle(Vector2.ZERO,13,Color('393c36'))
	draw_circle(Vector2.ZERO,8,Color('b36842'),false,2)
	for axis in [Vector2.RIGHT,Vector2.UP]:
		draw_line(-axis*9,axis*9,Color('b36842'),2)
	for x in [-16,16]:
		for y in [-16,16]:
			draw_circle(Vector2(x,y),1.5,BONE)

func signpost():
	draw_rect(Rect2(-2,-12,4,34),RUST)
	draw_rect(Rect2(-24,-15,48,24),INK)
	draw_rect(Rect2(-22,-13,44,20),Color('c39c5d'))
	draw_string(ThemeDB.fallback_font,Vector2(-18,1),'SITE 07',HORIZONTAL_ALIGNMENT_LEFT,-1,10,INK)
	fern(Vector2(-10,15),.53)
