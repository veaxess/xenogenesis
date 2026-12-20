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
var stalker: Vector2
var cells: Array[Vector2] = []
var charge := CAPACITY
var light_on := true
var elapsed := 0.0
var best := 0
var exposure := 0.0
var stalker_angle := 0.0
enum { PATROL, INVESTIGATE, SEARCH, HUNT, RETREAT, PROWL, BRACE, LUNGE }
var senses = preload('res://src/ai/senses.gd').new()
var director = preload('res://src/ai/director.gd').new()
var scan_left := 0.0
var pursuit := 0.0
var lunge_dir := Vector2.ZERO
const REPEL_TIME = .65
var behavior = PATROL
var phase_left := 0.0
var destination: Vector2
var flank := 1.0
var danger := 0.0
var depleted := {}
var route_start := Vector2i(-1,-1)
var route_end := Vector2i(-1,-1)
var route := PackedVector2Array()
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
	route_start = Vector2i(-1,-1)
	$Landscape.focus = Vector2i(-1,-1)
	player = world.center(World.START)
	stalker = world.stalker_spawn(player)
	destination = director.suggest(world,player)
	stalker_angle = stalker.angle_to_point(destination)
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
	var previous = stalker
	var old_behavior = behavior
	chase(dt,player-previous_player,footstep)
	sound.update_stalker(dt,self,previous,old_behavior)

func finish_run():
	state = DEAD
	best = maxi(best,int(elapsed))
	var save = ConfigFile.new()
	save.set_value('score','best',best)
	save.save('user://scores.cfg')

func chase(dt, player_step := Vector2.ZERO, footstep := -1):
	var previous = stalker
	update_behavior(dt,player_step,footstep)
	var heading = stalker_angle
	if behavior == BRACE or behavior == LUNGE:
		heading = lunge_dir.angle()
	elif exposure > 0 and senses.confirmed:
		heading = stalker.angle_to_point(senses.last_known)
	elif behavior == SEARCH and scan_left > 0:
		heading += dt*3.6*flank
	elif previous != stalker:
		heading = previous.angle_to_point(stalker)
	stalker_angle = rotate_toward(stalker_angle,heading,9*dt)

func update_behavior(dt: float, player_step: Vector2, footstep: int):
	var distance = player.distance_to(stalker)
	danger = clampf(1-distance/320,0,1)
	var clear = distance < 490 and world.clear_path(player,stalker)
	var lit = light_on and distance < REACH and clear and aim.dot(player.direction_to(stalker))>CUTOFF
	director.tick(dt,distance,lit or (clear and distance < 138))
	senses.observe(dt,player-stalker,stalker_angle,clear,light_on,lit)
	var heard = false
	if senses.confirmed:
		senses.remember(player)
	elif footstep >= 0:
		heard = senses.hear_step(world,stalker,player,footstep,explorer.noise())
	if distance < 25 and clear and explorer.hit(behavior == LUNGE):
		if explorer.health <= 0:
			finish_run()
			return
		behavior = RETREAT
		destination = choose_destination(true)
		phase_left = 1.4
		exposure = 0
		pursuit = 0
		return
	phase_left -= dt
	if behavior == BRACE:
		if phase_left <= 0:
			behavior = LUNGE
			phase_left = .68
		return
	if behavior == LUNGE:
		var next = stalker+lunge_dir*490*dt
		if phase_left <= 0 or not world.clear_path(stalker,next,10):
			begin_prowl()
		else:
			stalker = next
		return

	# Measure the player's advance, not distance closed by the Stalker's own movement.
	if senses.confirmed and (lit or exposure > 0 or behavior == RETREAT or behavior == PROWL):
		var advance = player_step.dot(player.direction_to(stalker))
		pursuit = clampf(pursuit+advance-12*dt,0,96)
	else:
		pursuit = maxf(0,pursuit-60*dt)
	if pursuit >= 96 and distance < 290 and senses.confirmed:
		behavior = BRACE
		phase_left = .6
		lunge_dir = stalker.direction_to(player)
		exposure = 0
		pursuit = 0
		return
	if lit and behavior != RETREAT:
		behavior = HUNT
		exposure += dt
		if exposure < REPEL_TIME:
			backpedal(dt)
			return
		destination = choose_destination(true)
		behavior = RETREAT
		phase_left = 2.1
		exposure = 0

	elif not lit:
		exposure = maxf(0,exposure-dt*2)

	if behavior == RETREAT:
		if phase_left <= 0 or stalker.distance_to(destination)<12:
			begin_prowl()
		else:
			move_stalker(destination,205,dt)
		return

	if senses.confirmed:
		behavior = HUNT
	elif heard:
		behavior = INVESTIGATE
		destination = senses.last_known
	elif behavior == HUNT:
		behavior = SEARCH
		destination = senses.last_known
		scan_left = 0

	if behavior in [SEARCH,INVESTIGATE] and senses.memory <= 0:
		begin_prowl()
	match behavior:
		HUNT:
			var burst = 36 if distance < 175 else 0
			move_stalker(senses.last_known,minf(218,118+elapsed*1.1+burst),dt)
		INVESTIGATE, SEARCH:
			search_area(dt)
		PROWL:
			if phase_left <= 0:
				behavior = PATROL
			elif stalker.distance_to(destination)<12:
				destination = choose_destination(false)
			move_stalker(destination,79,dt)
		PATROL:
			var hint = director.suggest(world,player)
			if hint.is_finite():
				destination = hint
			elif stalker.distance_to(destination)<12:
				destination = random_waypoint(stalker,6)
			move_stalker(destination,110,dt)

func random_waypoint(origin: Vector2, steps: int) -> Vector2:
	var options = world.walking_ring(origin,steps)
	return world.center(options[world.rng.randi_range(0,options.size()-1)])

func search_area(dt: float):
	if stalker.distance_to(destination) > 12:
		move_stalker(destination,125,dt)
		return
	behavior = SEARCH
	if scan_left <= 0:
		scan_left = .85
		flank *= -1
	scan_left -= dt
	if scan_left <= 0:
		destination = random_waypoint(senses.last_known,3 if senses.memory > 3 else 2)

func backpedal(dt: float):
	var away = player.direction_to(stalker)
	for turn in [0,1,-1,2,-2,3,-3,4]:
		var step = away.rotated(turn*PI*.25*flank)*92*dt
		if world.clear_path(stalker,stalker+step,10):
			stalker += step
			return

func begin_prowl():
	behavior = PROWL
	phase_left = world.rng.randf_range(4,8)
	flank = -1.0 if world.rng.randf()<.5 else 1.0
	destination = choose_destination(false)

func choose_destination(retreat: bool) -> Vector2:
	var best_point = stalker
	var best_score = -INF
	if not senses.last_known.is_finite():
		return random_waypoint(stalker,7)
	var reference = senses.last_known
	var away = reference.direction_to(stalker)
	var sideways = away.orthogonal()*flank
	for id in world.walking_ring(stalker,9 if retreat else 6):
		var point = world.center(id)
		var offset = point-stalker
		var distance = point.distance_to(reference)
		var score = world.rng.randf_range(0,40)
		if retreat:
			score += distance + offset.dot(away)*.6
		else:
			score += offset.dot(sideways)*.7 - absf(distance-355)
		# Prefer cover without sending a distant monster to an unrelated room.
		if distance < 550 and not world.clear_path(reference,point):
			score += 95
		if score > best_score:
			best_score = score
			best_point = point
	return best_point

func move_stalker(goal: Vector2, speed: float, dt: float):
	var target = goal
	if stalker.distance_to(goal) > REACH or not world.clear_path(stalker,goal,10):
		var start = world.tile(stalker)
		var end = world.tile(goal)
		if start != route_start or end != route_end:
			route = world.grid.get_point_path(start,end)
			route_start = start
			route_end = end
		target = stalker
		for i in range(mini(5,route.size()-1),-1,-1):
			if world.clear_path(stalker,route[i],10):
				target = route[i]
				break
	stalker = stalker.move_toward(target,speed*dt)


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

	draw_stalker()

func draw_stalker():
	var guard = smoothstep(0,.23,exposure)
	var flinch = sin(PI*minf(exposure/.18,1.0))
	var braced = behavior == BRACE
	var stride = 0.0 if braced else sin(elapsed*(24 if behavior == RETREAT else 15))
	var shell = Color('17212a')
	var ridge = Color('486567')
	var glow =  Color('ff572b') if braced else Color('83ead5')
	var flare = smoothstep(0,.25,.6-phase_left) if braced else 0.0
	var head = Vector2(12-6*guard-4*flinch-5*flare,3*guard)
	draw_set_transform(stalker,stalker_angle+.22*flinch)
	draw_circle(Vector2.ZERO,18,Color(0,0,0,.38))
	for side in [-1,1]:
		var knee = Vector2(-8+side*stride*5,side*17)
		var foot = Vector2(-25-side*stride*5,side*10)
		draw_line(Vector2(-8,0),knee,shell,6)
		draw_line(knee,foot,shell,5)
		draw_line(knee,foot,ridge,1.5)
		draw_line(foot,foot+Vector2(-5,side*3),Color('b0a898'),2)
		# The frill folds over its light-sensitive eyes and flares before a strike.
		var root = Vector2(3,side*6)
		for i in 4:
			var spine = Vector2(-15+i*5,side*(12+i*2+flare*12))
			spine = spine.lerp(head+Vector2(i*3-1,side*6),guard)
			draw_line(root,spine,Color('302239'),6)
			draw_line(root,spine,ridge.lerp(glow,flare),2)
			draw_circle(spine,1.4+flare,glow)
	for i in 6:
		var segment = Vector2(-24+i*5,sin(elapsed*6-i*.7)*(5-i)*.75)
		draw_circle(segment,4+i*1.55,Color('0a1018'))
		draw_circle(segment,2.5+i*1.45,shell)
		draw_arc(segment,2+i*1.25,2,4.28,10,ridge,1.5)
		draw_circle(segment,1.2,glow)
	draw_circle(head,11,Color('091117'))
	draw_circle(head,9,Color('34414a'))
	for side in [-1,1]:
		for i in 3:
			var eye = head+Vector2(7-i*5,side*(3+i*1.8))
			draw_circle(eye,3-i*.4,Color('050909'))
			draw_circle(eye,(2.3-i*.4)*(1-guard*.95),glow if braced else Color('ffbd58'))
		var jaw = head+Vector2(6,side*7)
		draw_line(jaw,jaw+Vector2(8,side*(flare*7-4)),Color('d1c39c'),2)
		var elbow = Vector2(-9+stride*side*4,side*26).lerp(Vector2(6,side*20),guard)
		var hand = Vector2(20+stride*side*5,side*19).lerp(head+Vector2(6,side*3),guard)
		if braced:
			elbow = Vector2(-16,side*19)
			hand = Vector2(3,side*32)
		elif behavior == LUNGE:
			elbow = Vector2(12,side*17)
			hand = Vector2(32,side*9)
		draw_line(Vector2(0,side*8),elbow,shell,7)
		draw_line(elbow,hand,Color('101721'),6)
		draw_line(elbow,hand,ridge,2)
		draw_circle(elbow,2,glow)
		for finger in [-1,1]:
			var claw = hand+Vector2(6,finger*3).rotated(-side*guard*1.3)
			draw_line(hand,claw,shell,3)
			draw_line(claw,claw+Vector2(3,-side*4),Color('d1c39c'),1.6)
