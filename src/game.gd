extends Node2D

const World = preload('res://src/world/world.gd')
const REACH = 348.0
const CUTOFF = .915
const CAPACITY = 24.0
const CELL_POWER = 7.0
const CELL_RESPAWN = 90.0
var world: World

const Expedition = preload('res://src/persistence/expedition.gd')
const Inventory = preload('res://src/player/inventory.gd')
enum { TITLE, RUNNING, DEAD, PAUSED, PACK }
var save_available := false
var save_message := ''
@onready var explorer = $Explorer
var state = TITLE
var player: Vector2
var aim := Vector2.LEFT
const DAY_SECONDS = 360.0
const SALVAGE_TIME = 2.0
const NO_TARGET = Vector2i(-1,-1)
const OUTCROPS = {
	World.SCREE: {'label':'Loose stones','loot':{'stone':2}},
	World.CRYSTALS: {'label':'Blue outcrop','loot':{'glowstone':1}},
}
const WRECKS = {
	World.RELAY: {'label':'Solar bank','loot':{'metal':2,'wire':2,'board':1,'glass':1}},
	World.HATCH: {'label':'Hatch','loot':{'metal':3,'polymer':2}},
	World.SURVEY_SIGN: {'label':'Survey sign','loot':{'metal':1}},
}
var stone_age := true
var resources: Dictionary
var needs_pick := false
var legacy_map := false
var salvaged := {}
var inventory := Inventory.new()
var cursor := 0
var selected := -1
var pack_full := false
var nearby_wreck := NO_TARGET
var salvage_progress := 0.0
var feedback := ''
var pickup_until := 0.0
var cells: Array[Vector2] = []
var charge := CAPACITY
var light_on := false
var elapsed := 0.0
var best := 0

var depleted := {}
@onready var camera: Camera2D = $Camera2D
@onready var night = $Screen/Night.material
@onready var sound = $Sound

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Expedition.import_legacy_saves()
	var save = ConfigFile.new()
	if save.load('user://scores.cfg') == OK:
		best = save.get_value('score','best',0)
	save_available = FileAccess.file_exists(Expedition.PATH)
	setup_world(randi())

func local_hours() -> float:
	return 8.0+24.0*elapsed/DAY_SECONDS

func solar_height() -> float:
	return -cos(TAU*local_hours()/24.0)

func daylight() -> float:
	return smoothstep(-.2,.3,solar_height())

func setup_world(world_seed: int):
	world = World.new(world_seed,legacy_map,stone_age)
	resources = OUTCROPS if stone_age else WRECKS
	explorer.stone_age = stone_age
	charge = 0.0 if stone_age else CAPACITY
	light_on = false
	depleted = {}
	needs_pick = false
	$Landscape.focus = Vector2i(-1,-1)
	player = world.center(world.start_tile)
	nearby_wreck = NO_TARGET
	salvage_progress = 0.0
	pickup_until = 0.0
	salvaged = {}
	inventory = Inventory.new()
	cursor = 0
	selected = -1
	pack_full = false
	cells = world.batteries.duplicate()
	$Landscape.world = world
	$Landscape.follow(player)
	var mask = Image.create_from_data(world.extent,world.extent,false,Image.FORMAT_R8,world.walls)
	night.set_shader_parameter('walls',ImageTexture.create_from_image(mask))
	night.set_shader_parameter('tile_size',float(World.TILE))
	night.set_shader_parameter('reach',REACH)
	night.set_shader_parameter('cutoff',CUTOFF)


func _unhandled_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if state == PACK:
		pack_input(event.keycode)
		return
	if state == RUNNING:
		if event.keycode == KEY_TAB or KEY_1 <= event.keycode and event.keycode <= KEY_5:
			state = PACK
			salvage_progress = 0
			if event.keycode != KEY_TAB:
				cursor = event.keycode-KEY_1
			return
		if stone_age and event.keycode == KEY_C:
			feedback = inventory.knap_pick()
			pickup_until = elapsed+2.5
			salvage_progress = 0
			refresh_capacity()
			return
		if event.keycode == KEY_R:
			var tile = world.tile(player)
			if inventory.caches.has(tile):
				var loot = inventory.retrieve(tile)
				feedback = 'No stack fits   /   Tab to manage pack' if loot.is_empty() else 'Recovered   /   '+Inventory.describe(loot)
				pickup_until = elapsed+1.5
				if not loot.is_empty():
					sound.play()
				refresh_capacity()
			return
	if event.keycode == KEY_ESCAPE and state in [RUNNING,PAUSED]:
		state = PAUSED if state == RUNNING else RUNNING
		save_message = ''
		return
	if state == PAUSED:
		if event.keycode == KEY_ENTER:
			if Expedition.save(self) == OK:
				get_tree().reload_current_scene()
			else:
				save_message = 'Could not save. Your session is still open.'
		return
	if state == TITLE and event.keycode == KEY_C and save_available:
		if Expedition.restore(self):
			state = RUNNING
		else:
			save_message = 'Could not load this expedition.'
		return
	if event.is_action_pressed('ui_accept'):
		if state == DEAD:
			get_tree().reload_current_scene()
		elif state == TITLE:
			state = RUNNING
	if state == RUNNING and not stone_age and charge > 0 and event.keycode == KEY_F:
		light_on = not light_on

func pack_input(key: Key):
	var width = Inventory.COLUMNS
	var count = inventory.slots.size()
	match key:
		KEY_TAB, KEY_ESCAPE:
			if key == KEY_TAB or selected == -1:
				state = RUNNING
				refresh_capacity()
			selected = -1
		KEY_LEFT, KEY_A: cursor = posmod(cursor-1,count)
		KEY_RIGHT, KEY_D: cursor = (cursor+1)%count
		KEY_UP, KEY_W: cursor = posmod(cursor-width,count)
		KEY_DOWN, KEY_S: cursor = (cursor+width)%count
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: cursor = key-KEY_1
		KEY_ENTER, KEY_SPACE:
			if selected >= 0:
				inventory.move_stack(selected,cursor)
				selected = -1
			elif not inventory.slots[cursor].is_empty():
				selected = cursor
		KEY_X:
			if selected == -1 and not inventory.slots[cursor].is_empty():
				inventory.drop(cursor,world.tile(player))
				pickup_until = 0.0

func refresh_capacity():
	var kind = world.props.get(nearby_wreck,-1)
	needs_pick = stone_age and kind == World.CRYSTALS and not inventory.has_item('pick')
	pack_full = kind != -1 and not inventory.add(resources[kind].loot,true)
	if pack_full or needs_pick:
		salvage_progress = 0

func _process(_delta):
	$Landscape.follow(player)
	explorer.position = player
	explorer.rotation = aim.angle()
	explorer.light_on = light_on
	explorer.has_pick = stone_age and inventory.has_item('pick')
	explorer.queue_redraw()

	camera.position = player
	camera.force_update_scroll()
	night.set_shader_parameter('view_size',get_viewport_rect().size / camera.zoom)

	night.set_shader_parameter('origin',player)
	night.set_shader_parameter('aim',aim)
	night.set_shader_parameter('power',1.0 if light_on else 0.0)
	night.set_shader_parameter('glow',1.0 if stone_age and inventory.has_item('glowstone') else 0.0)
	night.set_shader_parameter('solar_height',solar_height())
	night.set_shader_parameter('daylight',daylight())


	queue_redraw()
	$Screen/HUD.queue_redraw()

func _physics_process(dt):
	if state != RUNNING:
		return
	elapsed += dt
	var direction = Vector2(
		int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var facing = Input.get_vector('ui_left','ui_right','ui_up','ui_down')
	if facing != Vector2.ZERO:
		aim = facing.normalized()
	elif direction != Vector2.ZERO:
		aim = direction
	var previous_player = player
	var pace = explorer.speed(Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	var movement = direction*pace*dt
	for step in [Vector2(movement.x,0),Vector2(0,movement.y)]:
		if world.walkable(player+step,14):
			player += step
	var distance = player.distance_to(previous_player)
	explorer.tick(dt,distance,false)
	if explorer.health <= 0:
		finish_run()
		return
	if distance > 0:
		var ground = world.ground(world.tile(player))
		sound.update_steps(distance,ground,explorer.noise())
	if light_on:
		charge = maxf(0,charge-dt)
		light_on = charge > 0
	for cell in cells:
		if player.distance_to(cell)<24 and charge < CAPACITY-1:
			cells.erase(cell)
			depleted[cell] = elapsed+CELL_RESPAWN
			if charge == 0:
				light_on = true
			charge = minf(CAPACITY,charge+CELL_POWER)
			sound.play()
			break
	for cell in depleted.keys():
		if elapsed >= depleted[cell] and player.distance_to(cell)>REACH+24:
			cells.append(cell)
			depleted.erase(cell)
	salvage(dt, distance == 0 and Input.is_physical_key_pressed(KEY_E))

func salvage(dt: float, working: bool):
	var here = world.tile(player)
	var closest = NO_TARGET
	var reach = 74.0
	for y in range(-2,3):
		for x in range(-2,3):
			var id = here+Vector2i(x,y)
			if not resources.has(world.props.get(id,-1)):
				continue
			var point = world.center(id)
			var distance = player.distance_to(point)
			if distance < reach and world.clear_path(player,point):
				closest = id
				reach = distance
	if not working:
		salvage_progress = 0
	if nearby_wreck != closest:
		salvage_progress = 0
		nearby_wreck = closest
		refresh_capacity()
	if closest == NO_TARGET or not working or pack_full or needs_pick:
		return
	salvage_progress += dt
	if salvage_progress < SALVAGE_TIME:
		return
	var loot = resources[world.props[closest]].loot
	if not inventory.add(loot):
		refresh_capacity()
		return
	feedback = 'Recovered   /   '+Inventory.describe(loot)
	if loot.has('stone') and not inventory.has_item('pick'):
		feedback += '   /   C  knap a stone pick'
	pickup_until = elapsed+1.5
	salvaged[closest] = true
	world.props.erase(closest)
	nearby_wreck = NO_TARGET
	salvage_progress = 0
	$Landscape.queue_redraw()
	sound.play()

func finish_run():
	state = DEAD
	best = maxi(best,int(elapsed))
	var save = ConfigFile.new()
	save.set_value('score','best',best)
	save.save('user://scores.cfg')


func _draw():
	# Draw world markers before the darkness pass so they cannot reveal hidden objects.
	for tile in inventory.caches:
		var point = world.center(tile)
		if player.distance_to(point) < 620:
			if stone_age:
				draw_circle(point,13,Color('38291d'))
				draw_circle(point,11,Color('a67347'))
				draw_line(point-Vector2(8,8),point+Vector2(8,8),Color('edd19a'),3)
				draw_line(point-Vector2(-8,8),point+Vector2(-8,8),Color('edd19a'),3)
				continue
			draw_rect(Rect2(point-Vector2(15,11),Vector2(30,22)),Color('171c20'))
			draw_rect(Rect2(point-Vector2(12,8),Vector2(24,16)),Color('568877'))
			for x in [-8,6]:
				draw_rect(Rect2(point+Vector2(x,-10),Vector2(3,20)),Color('b7efd2'))
	for p in cells:
		if player.distance_to(p)>620:
			continue
		draw_circle(p,18+sin(elapsed*4)*2,Color(1,.76,.25,.12))
		draw_rect(Rect2(p-Vector2(6,10),Vector2(12,20)),Color('241c14'))
		draw_rect(Rect2(p-Vector2(4,8),Vector2(8,16)),Color('ffca61'))
		draw_rect(Rect2(p-Vector2(2,12),Vector2(4,3)),Color('f6e8c6'))
		draw_rect(Rect2(p-Vector2(3,4),Vector2(6,2)),Color.BLACK)
		draw_rect(Rect2(p-Vector2(1,6),Vector2(2,6)),Color.BLACK)
