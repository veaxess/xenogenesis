extends Node2D

const World = preload('res://src/world/world.gd')
const Navigation = preload("res://src/ai/navigation.gd")
const Director = preload("res://src/ai/director.gd")
const Explorer = preload("res://src/player/explorer.gd")

var world: World
var navigation: Navigation
var director: Director
var explorer: Explorer
var elapsed := 0.0
var exposure := 0.0
# Node2D rounds rotation to single precision; keep the sensor angle unrounded.
var facing := 0.0:
	set(value):
		facing = value
		rotation = value

# These IDs are persisted in expedition saves.
enum { PATROL = 0, INVESTIGATE = 1, SEARCH = 2, HUNT = 3, RETREAT = 4, PROWL = 5, BRACE = 6, LUNGE = 7 }
var senses = preload('res://src/ai/senses.gd').new()
var scan_left := 0.0
var pursuit := 0.0
var lunge_dir := Vector2.ZERO
const REPEL_TIME = .65
var behavior = PATROL
var phase_left := 0.0
var destination: Vector2
var flank := 1.0

func setup(map: World, pacing: Director, suit: Explorer, spawn: Vector2, hint: Vector2):
	world = map
	director = pacing
	explorer = suit
	navigation = Navigation.new(map)
	position = spawn
	destination = hint
	facing = position.angle_to_point(destination)

func tick(dt: float, player: Vector2, player_step: Vector2, footstep: int, light_on: bool, lit: bool, clear: bool):
	var previous = position
	update_behavior(dt,player,player_step,footstep,light_on,lit,clear)
	var heading = facing
	if behavior == BRACE or behavior == LUNGE:
		heading = lunge_dir.angle()
	elif exposure > 0 and senses.confirmed:
		heading = position.angle_to_point(senses.last_known)
	elif behavior == SEARCH and scan_left > 0:
		heading += dt*3.6*flank
	elif previous != position:
		heading = previous.angle_to_point(position)
	facing = rotate_toward(facing,heading,9*dt)

func update_behavior(dt: float, player: Vector2, player_step: Vector2, footstep: int, light_on: bool, lit: bool, clear: bool):
	var distance = player.distance_to(position)
	senses.observe(dt,player-position,facing,clear,light_on,lit)
	var heard = false
	if senses.confirmed:
		senses.remember(player)
	elif footstep >= 0:
		heard = senses.hear_step(world,position,player,footstep,explorer.noise())
	if distance < 25 and clear and explorer.hit(behavior == LUNGE):
		if explorer.health <= 0:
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
		var next = position+lunge_dir*490*dt
		if phase_left <= 0 or not world.clear_path(position,next,10):
			begin_prowl()
		else:
			position = next
		return

	# Measure the player's advance, not distance closed by the Stalker's own movement.
	if senses.confirmed and (lit or exposure > 0 or behavior == RETREAT or behavior == PROWL):
		var advance = player_step.dot(player.direction_to(position))
		pursuit = clampf(pursuit+advance-12*dt,0,96)
	else:
		pursuit = maxf(0,pursuit-60*dt)
	if pursuit >= 96 and distance < 290 and senses.confirmed:
		behavior = BRACE
		phase_left = .6
		lunge_dir = position.direction_to(player)
		exposure = 0
		pursuit = 0
		return
	if lit and behavior != RETREAT:
		behavior = HUNT
		exposure += dt
		if exposure < REPEL_TIME:
			backpedal(dt,player)
			return
		destination = choose_destination(true)
		behavior = RETREAT
		phase_left = 2.1
		exposure = 0

	elif not lit:
		exposure = maxf(0,exposure-dt*2)

	if behavior == RETREAT:
		if phase_left <= 0 or position.distance_to(destination)<12:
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
			elif position.distance_to(destination)<12:
				destination = choose_destination(false)
			move_stalker(destination,79,dt)
		PATROL:
			var hint = director.suggest(world,player)
			if hint.is_finite():
				destination = hint
			elif position.distance_to(destination)<12:
				destination = navigation.random_waypoint(position,6)
			move_stalker(destination,110,dt)

func search_area(dt: float):
	if position.distance_to(destination) > 12:
		move_stalker(destination,125,dt)
		return
	behavior = SEARCH
	if scan_left <= 0:
		scan_left = .85
		flank *= -1
	scan_left -= dt
	if scan_left <= 0:
		destination = navigation.random_waypoint(senses.last_known,3 if senses.memory > 3 else 2)

func backpedal(dt: float, player: Vector2):
	var away = player.direction_to(position)
	for turn in [0,1,-1,2,-2,3,-3,4]:
		var step = away.rotated(turn*PI*.25*flank)*92*dt
		if world.clear_path(position,position+step,10):
			position += step
			return

func begin_prowl():
	behavior = PROWL
	phase_left = world.rng.randf_range(4,8)
	flank = -1.0 if world.rng.randf()<.5 else 1.0
	destination = choose_destination(false)

func choose_destination(retreat: bool) -> Vector2:
	var best_point = position
	var best_score = -INF
	if not senses.last_known.is_finite():
		return navigation.random_waypoint(position,7)
	var reference = senses.last_known
	var away = reference.direction_to(position)
	var sideways = away.orthogonal()*flank
	for id in world.walking_ring(position,9 if retreat else 6):
		var point = world.center(id)
		var offset = point-position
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
	position = navigation.advance(position,goal,speed,dt)

func _draw():
	var guard = smoothstep(0,.23,exposure)
	var flinch = sin(PI*minf(exposure/.18,1.0))
	var braced = behavior == BRACE
	var stride = 0.0 if braced else sin(elapsed*(24 if behavior == RETREAT else 15))
	var shell = Color('17212a')
	var ridge = Color('486567')
	var glow = Color('ff572b') if braced else Color('83ead5')
	var flare = smoothstep(0,.25,.6-phase_left) if braced else 0.0
	var head = Vector2(12-6*guard-4*flinch-5*flare,3*guard)
	draw_set_transform(Vector2.ZERO,.22*flinch)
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
