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

# Reuse one soft-edged disc so adjacent terrain marks batch as textured quads
# instead of tessellating and submitting a polygon for every stone.
var disc: ImageTexture


func _ready():
	var image = Image.create(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var distance = Vector2(x,y).distance_to(Vector2(15.5,15.5))
			image.set_pixel(x,y,Color(1,1,1,clampf(16.0-distance,0,1)))
	disc = ImageTexture.create_from_image(image)

func mark(point: Vector2, radius: float, color: Color):
	var half_size = Vector2.ONE*radius
	draw_texture_rect(disc,Rect2(point-half_size,half_size*2),false,color)

func follow(player: Vector2):
	var id = world.tile(player)
	if focus != id:
		focus = id
		queue_redraw()

func _draw():
	if not world:
		return
	var nearby = []
	for y in range(focus.y-7,focus.y+8):
		for x in range(focus.x-11,focus.x+12):
			var id = Vector2i(x,y)
			nearby.append(id)
			draw_set_transform(world.center(id))
			draw_rect(SLAB,Color('36363d') if world.solid(id) else Color('886654'))
	# Scatter beyond tile edges so dust and scree blend across the grid.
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
			World.SCREE: outcrop(false)
			World.CRYSTALS: outcrop(true)
			World.RELAY: relay()
			World.HATCH: hatch()
			World.SURVEY_SIGN: signpost()
	draw_set_transform(Vector2.ZERO)

func spot() -> Vector2:
	return Vector2(rng.randi_range(-HALF,HALF),rng.randi_range(-HALF,HALF))

func wilderness(kind: int):
	var shale = kind == World.SHALE
	for i in 13:
		var shade = Color('666374b0') if shale else Color('b8754b99')
		mark(spot(),rng.randf_range(6,17),shade.darkened(rng.randf()*.3))
	for i in (12 if shale else 6):
		var p = spot()
		var r = rng.randf_range(.6,2.7)
		mark(p+Vector2(1,1),r,Color('372e2a'))
		mark(p,r*.8,Color('b4a79c') if shale else Color('c99468'))
	if rng.randf()<.18:
		var p = spot()*.5
		for i in 4:
			var q = p+Vector2(rng.randi_range(-4,4),-6)
			draw_line(p,q,Color('442e28'),1.6)
			p = q

func cliff(id: Vector2i):
	var base = Color('464047')
	for i in 8:
		mark(spot()*.85,rng.randf_range(5,13),base.darkened(rng.randf()*.3))
	for step in World.STEPS:
		if world.solid(id+step):
			continue
		var edge = Vector2(step)*18
		var side = Vector2(step).orthogonal()
		for i in 5:
			var p = edge+side*(i-2)*10
			var r = rng.randf_range(7,11)
			mark(p,r+2,INK)
			mark(p,r,Color('5f5353'))
			mark(p-Vector2(2,3),r*.73,Color('918077'))
			draw_line(p-side*r*.6,p+side*r*.6,Color('574943'),1.4)

func outcrop(crystal: bool):
	for i in 6:
		var p = spot()*.66
		var tip = p+Vector2(rng.randi_range(-6,6),-rng.randf_range(7,21) if crystal else -6)
		if not crystal and owner.stone_age:
			mark(p+Vector2(2,3),8,INK)
			mark(p,7,Color('77685e'))
			mark(p-Vector2(2,2),4,Color('c5b49c'))
			continue
		var side = Vector2(5,0)
		draw_line(p,p+Vector2(8,3),Color('251f2499'),7)
		draw_colored_polygon(PackedVector2Array([p-side,tip,p+side]),Color('345366') if crystal else Color('493b39'))
		draw_colored_polygon(PackedVector2Array([p-side,tip,p]),Color('92c2c7') if crystal else Color('978072'))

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
		mark(spot(),rng.randf_range(1,6),Color(.21,.12,.04,.19))
	for step in World.STEPS:
		var other = id+step
		if world.solid(other) or not world.human(world.ground(other)):
			var edge = Vector2(step)*19
			var axis = Vector2(step).orthogonal()*24
			draw_line(edge-axis,edge+axis,INK,5)
			draw_line(edge-axis,edge+axis,Color('cf9949'),2)
			draw_line(edge-axis*.8,edge-axis*.45,RUST,5)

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
	draw_rect(Rect2(10,9,6,6),INK)
	draw_polyline(PackedVector2Array([Vector2(7,-15),Vector2(0,-7),Vector2(4,-6),Vector2(-6,5)]),INK,2)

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
	draw_line(Vector2(-15,-14),Vector2(-9,-6),RUST,3)
