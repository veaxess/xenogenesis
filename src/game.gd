extends Node2D

const World = preload('res://src/world/world.gd')
const REACH = 348.0
const CUTOFF = .915
const CAPACITY = 24.0
const CELL_POWER = 7.0
const CELL_RESPAWN = 90.0
var world: World

const Expedition = preload('res://src/persistence/expedition.gd')
enum { TITLE, RUNNING, DEAD, PAUSED }
var save_available := false
var save_message := ''
@onready var explorer = $Explorer
var state = TITLE
var player: Vector2
var aim := Vector2.LEFT
@onready var stalker = $Stalker
var cells: Array[Vector2] = []
var charge := CAPACITY
var light_on := true
var elapsed := 0.0
var best := 0
const Director = preload("res://src/ai/director.gd")
var director: Director
var danger := 0.0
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

func setup_world(world_seed: int):
	world = World.new(world_seed)
	$Landscape.focus = Vector2i(-1,-1)
	player = world.center(World.START)
	director = Director.new()
	stalker.setup(world,director,explorer,world.stalker_spawn(player),director.suggest(world,player))
	cells = world.batteries.duplicate()
	$Landscape.world = world
	$Landscape.follow(player)
	var mask = Image.create_from_data(World.SIZE,World.SIZE,false,Image.FORMAT_R8,world.walls)
	night.set_shader_parameter('walls',ImageTexture.create_from_image(mask))
	night.set_shader_parameter('tile_size',float(World.TILE))
	night.set_shader_parameter('reach',REACH)
	night.set_shader_parameter('cutoff',CUTOFF)


func _unhandled_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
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
	if state == RUNNING and charge > 0 and event.keycode == KEY_F:
		light_on = not light_on

func _process(_delta):
	$Landscape.follow(player)
	explorer.position = player
	explorer.rotation = aim.angle()
	explorer.light_on = light_on
	explorer.queue_redraw()
	stalker.elapsed = elapsed
	stalker.queue_redraw()
	camera.position = player
	camera.force_update_scroll()
	night.set_shader_parameter('view_size',get_viewport_rect().size / camera.zoom)

	night.set_shader_parameter('origin',player)
	night.set_shader_parameter('aim',aim)
	night.set_shader_parameter('power',1.0 if light_on else 0.0)
	night.set_shader_parameter('fear',danger)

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
	explorer.tick(dt,distance,Input.is_physical_key_pressed(KEY_E))
	if explorer.health <= 0:
		finish_run()
		return
	var footstep = -1
	if player != previous_player:
		var ground = world.ground(world.tile(player))
		if sound.update_steps(distance,ground,explorer.noise()):
			footstep = ground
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
	var previous = stalker.position
	var old_behavior = stalker.behavior
	chase(dt,player-previous_player,footstep)
	sound.update_stalker(dt,self,previous,old_behavior)

func finish_run():
	state = DEAD
	best = maxi(best,int(elapsed))
	var save = ConfigFile.new()
	save.set_value('score','best',best)
	save.save('user://scores.cfg')

func chase(dt, player_step := Vector2.ZERO, footstep := -1):
	var distance = player.distance_to(stalker.position)
	danger = clampf(1-distance/320,0,1)
	var clear = distance < 490 and world.clear_path(player,stalker.position)
	var lit = light_on and distance < REACH and clear and aim.dot(player.direction_to(stalker.position))>CUTOFF
	director.tick(dt,distance,lit or (clear and distance < 138))
	stalker.elapsed = elapsed
	stalker.tick(dt,player,player_step,footstep,light_on,lit,clear)
	if explorer.health <= 0:
		finish_run()

func _draw():
	# Draw world markers before the darkness pass so they cannot reveal hidden objects.
	for p in cells:
		if player.distance_to(p)>REACH+24:
			continue
		draw_circle(p,18+sin(elapsed*4)*2,Color(1,.76,.25,.12))
		draw_rect(Rect2(p-Vector2(6,10),Vector2(12,20)),Color('241c14'))
		draw_rect(Rect2(p-Vector2(4,8),Vector2(8,16)),Color('ffca61'))
		draw_rect(Rect2(p-Vector2(2,12),Vector2(4,3)),Color('f6e8c6'))
		draw_rect(Rect2(p-Vector2(3,4),Vector2(6,2)),Color.BLACK)
		draw_rect(Rect2(p-Vector2(1,6),Vector2(2,6)),Color.BLACK)
