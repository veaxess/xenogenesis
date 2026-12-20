extends SceneTree

const World = preload('res://src/world/world.gd')

func _initialize():
	run.call_deferred()

func run():
	var passed = check()
	await create_timer(.25).timeout
	quit(0 if passed else 1)

func check():
	var first = World.new(42)
	var replay = World.new(42)
	assert(first.walls == replay.walls and first.batteries == replay.batteries)
	for value in 24:
		var world = World.new(value)
		assert(world.walls != first.walls)
		var visited = {World.START:true}
		var pending = [World.START]
		while not pending.is_empty():
			var id = pending.pop_back()
			for step in World.STEPS:
				var neighbor = id+step
				if not world.solid(neighbor) and not visited.has(neighbor):
					visited[neighbor] = true
					pending.append(neighbor)
		assert(visited.size() == world.walls.count(0),'Disconnected seed %d' % value)
		var ruins = world.terrain.count(World.CONCRETE)+world.terrain.count(World.CERAMIC)
		assert(ruins == roundi(visited.size()*.10))
		for id in world.props:
			assert(visited.has(id))
		for kind in [World.GRASS,World.SOIL,World.CONCRETE,World.CERAMIC]:
			assert(world.terrain.has(kind))
		assert(world.batteries.size()==64)
		for p in world.batteries:
			assert(visited.has(world.tile(p)) and world.walkable(p,14))
		var start = world.center(World.START)
		var enemy = world.stalker_spawn(start)
		assert(start.distance_to(enemy)>348 and world.walkable(enemy,10))
		assert(not world.grid.get_id_path(World.START,world.tile(enemy)).is_empty())
	print('24 generated maps passed')
	var game = load('res://scenes/level.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.state = game.RUNNING
	game.queue_free()
	var audio = game.sound
	assert(audio.ambience.playing)
	for clip in audio.surfaces.values()+[audio.growl,audio.cry,audio.ambience.stream]:
		var pcm = clip.data
		var peak = 0
		for i in range(0,pcm.size(),2):
			peak = maxi(peak,absi(pcm.decode_s16(i)))
		assert(peak > 100 and peak < 32767)
	audio.update_steps(0,World.GRASS)
	assert(not audio.footsteps.playing)
	audio.update_steps(24,World.GRASS)
	assert(audio.footsteps.playing and audio.footsteps.stream == audio.surfaces[World.GRASS])
	assert(not game.world.walkable(Vector2.ZERO,14))
	assert(not game.world.clear_path(game.player,Vector2.ZERO))
	var origin = game.player
	var second = preload('res://src/aliens/stalker.gd').new()
	second.setup(game.world,game.director,game.explorer,origin,origin+Vector2.RIGHT*96)
	second.senses.remember(origin)
	assert(second.navigation != game.stalker.navigation)
	assert(second.senses != game.stalker.senses and not game.stalker.senses.last_known.is_finite())
	second.free()
	assert(game.stalker.behavior == game.stalker.PATROL and game.stalker.destination.distance_to(origin)>100)
	assert(not game.stalker.senses.last_known.is_finite())
	var director = preload('res://src/ai/director.gd').new()
	director.tick(7,100,true)
	assert(director.cooldown > 0 and not director.suggest(game.world,origin).is_finite())
	director.tick(9,600,false)
	assert(director.suggest(game.world,origin).distance_to(origin)>100)
	game.light_on = false
	game.stalker.position = origin+Vector2(180,0)
	game.stalker.facing = 0
	game.stalker.destination = origin+Vector2(192,0)
	game.chase(.016)
	assert(not game.stalker.senses.confirmed)
	assert(not game.stalker.senses.hear_step(game.world,game.stalker.position,origin,World.GRASS))
	game.chase(.016,Vector2.ZERO,World.CERAMIC)
	assert(game.stalker.behavior == game.stalker.INVESTIGATE and game.stalker.destination == origin)
	assert(not game.stalker.senses.confirmed)
	game.stalker.facing = PI
	for i in 12:
		game.chase(1.0/60)
	assert(game.stalker.behavior == game.stalker.INVESTIGATE)
	game.light_on = true
	game.aim = Vector2.LEFT
	for i in 12:
		game.chase(1.0/60)
	assert(game.stalker.behavior == game.stalker.HUNT and game.stalker.senses.last_known == origin)
	var wall = game.world.index(World.START+Vector2i.RIGHT*2)
	game.world.walls[wall] = 255
	game.world.grid.set_point_solid(World.START+Vector2i.RIGHT*2)
	game.player += Vector2(0,48)
	game.aim = game.player.direction_to(game.stalker.position)
	for i in 6:
		game.chase(1.0/60)
	assert(not game.stalker.senses.confirmed and game.stalker.behavior == game.stalker.SEARCH)
	assert(game.stalker.destination == origin and game.stalker.exposure == 0)
	game.stalker.senses.observe(7,Vector2.ZERO,0,false,false,false)
	assert(not game.stalker.senses.last_known.is_finite())
	game.player = origin
	game.aim = Vector2.RIGHT
	game.stalker.position = game.player+Vector2(61.75,0)
	game.stalker.backpedal(1.0/60,game.player)
	assert(game.stalker.position.y != game.player.y and game.world.walkable(game.stalker.position,10))
	game.world.walls[wall] = 0
	game.world.grid.set_point_solid(World.START+Vector2i.RIGHT*2,false)
	game.stalker.position = game.player+Vector2(84,0)
	var initial = game.stalker.position
	for i in 12:
		game.chase(1.0/60)
	assert(game.stalker.position.distance_to(game.player)>84 and game.stalker.behavior==game.stalker.HUNT)
	game.light_on = false
	for i in 8:
		game.chase(1.0/60)
	assert(game.stalker.exposure == 0 and game.stalker.behavior==game.stalker.HUNT)
	game.light_on = true
	game.stalker.position = initial
	for i in 45:
		game.aim = game.player.direction_to(game.stalker.position)
		game.chase(1.0/60)
	assert(game.stalker.behavior==game.stalker.RETREAT)
	audio.update_stalker(.016,game,initial,game.stalker.HUNT)
	assert(audio.voice.stream == audio.cry and audio.voice.global_position == game.stalker.position)
	assert(audio.claws.playing)
	game.light_on = false
	var prowled = false
	for i in 720:
		var previous = game.stalker.position
		game.chase(1.0/60)
		assert(previous.distance_to(game.stalker.position)<=218.0/60+.001)
		assert(game.world.walkable(game.stalker.position,10))
		if game.stalker.behavior == game.stalker.PROWL:
			prowled = true
		if game.stalker.behavior == game.stalker.PATROL or game.stalker.behavior == game.stalker.HUNT:
			break
	assert(prowled and (game.stalker.behavior == game.stalker.PATROL or game.stalker.senses.confirmed))
	# Follow it through the beam, then dodge the committed strike.
	game.light_on = true
	game.player = game.world.center(World.START)-Vector2(144,0)
	game.stalker.position = game.player+Vector2(160,0)
	game.aim = Vector2.RIGHT
	for i in 55:
		var step = Vector2.RIGHT*156/60
		game.player += step
		game.chase(1.0/60,step)
		if game.stalker.behavior == game.stalker.BRACE:
			break
	assert(game.stalker.behavior == game.stalker.BRACE)
	var locked = game.stalker.lunge_dir
	for i in 38:
		game.player += Vector2.DOWN*156/60
		game.chase(1.0/60,Vector2.DOWN*156/60)
	assert(game.stalker.behavior == game.stalker.LUNGE and game.stalker.lunge_dir == locked)
	for i in 45:
		game.chase(1.0/60)
	assert(game.state == game.RUNNING and game.stalker.position.x < game.player.x)
	var count = game.cells.size()
	game.charge = 0
	game.player = game.cells[0]
	game._physics_process(.016)
	assert(game.charge==game.CELL_POWER and game.light_on and game.cells.size()==count-1)
	game._physics_process(.1)
	assert(game.charge<game.CELL_POWER)
	var start = game.player
	Input.action_press('ui_right')
	Input.action_press('ui_up')
	game._physics_process(.016)
	assert(game.player == start and game.aim.is_equal_approx(Vector2(1,-1).normalized()))
	Input.action_release('ui_right')
	Input.action_release('ui_up')
	var toggle = InputEventKey.new()
	toggle.keycode = KEY_F
	toggle.pressed = true
	game._unhandled_input(toggle)
	assert(not game.light_on)
	var suit = game.explorer
	assert(suit.speed(true,true) == suit.CROUCH)
	assert(not game.stalker.senses.hear_step(game.world,origin,origin+Vector2(120,0),World.CERAMIC,suit.noise()))
	assert(suit.speed(false,true) == suit.SPRINT)
	assert(game.stalker.senses.hear_step(game.world,origin,origin+Vector2(200,0),World.GRASS,suit.noise()))
	suit.tick(.1,0,false)
	assert(suit.stamina == 100 and not suit.sprinting)
	suit.speed(false,true)
	suit.tick(5.0,1200,false)
	assert(suit.exhausted and suit.speed(false,true) == suit.WALK)
	suit.tick(1.2,0,false)
	suit.tick(2.0,0,false)
	assert(not suit.exhausted and suit.stamina>=30)
	game.player = origin
	game.stalker.position = origin+Vector2(20,0)
	game.stalker.behavior = game.stalker.HUNT
	game.chase(.016)
	assert(game.state == game.RUNNING and suit.health == 72 and game.stalker.behavior == game.stalker.RETREAT)
	assert(not suit.hit(true) and suit.speed(false,false)<suit.WALK)
	suit.tick(.5,0,true)
	assert(suit.bleeding>0 and suit.patch>0 and suit.health<72)
	suit.tick(.1,3,true)
	assert(suit.patch==0)
	var path = 'user://test-%d.save' % Time.get_ticks_usec()
	var saved_seed = game.world.world_seed
	var saved_health = suit.health
	var saved_enemy = game.stalker.position
	var saved_facing = game.stalker.facing
	var saved_memory = game.stalker.senses.last_known
	var saved_cells = game.cells.duplicate()
	var saved_rng = game.world.rng.state
	assert(game.Expedition.save(game,path)==OK)
	game.stalker.facing = -2.0
	game.stalker.senses.last_known = Vector2.INF
	assert(game.Expedition.restore(game,path))
	assert(game.stalker.facing == saved_facing and game.stalker.senses.last_known == saved_memory)
	assert(game.stalker.navigation.world == game.world and game.stalker.director == game.director)

	# Recreate the 0.1 wire format before testing the old directory import.
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	assert(data.version == 2)
	data.version = 1
	data.level.stalker = data.stalker.position
	data.level.stalker_angle = data.stalker.facing
	for key in ['behavior','phase_left','destination','flank','exposure','pursuit','lunge_dir','scan_left']:
		data.level[key] = data.stalker[key]
	data.erase('stalker')
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	game.world.rng.seed = 0
	game.stalker.position = Vector2.ZERO
	suit.health = 100
	var sandbox = ProjectSettings.globalize_path(path+'.migration')
	var old_dir = sandbox.path_join('Lights Out')
	var new_dir = sandbox.path_join('Xenogenesis')
	DirAccess.make_dir_recursive_absolute(old_dir)
	DirAccess.make_dir_recursive_absolute(new_dir)
	var original = old_dir.path_join('expedition.save')
	var migrated = new_dir.path_join('expedition.save')
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path),original)
	game.Expedition.import_legacy_saves(new_dir)
	assert(FileAccess.file_exists(original) and FileAccess.file_exists(migrated))
	var restored = game.Expedition.restore(game,migrated)
	assert(FileAccess.open(migrated,FileAccess.READ).get_var().version == 1)
	assert(game.stalker.facing == saved_facing and game.stalker.senses.last_known == saved_memory)
	var score = ConfigFile.new()
	score.set_value('score','best',10)
	score.save(old_dir.path_join('scores.cfg'))
	game.Expedition.import_legacy_saves(new_dir)
	assert(score.load(new_dir.path_join('scores.cfg')) == OK)
	score.set_value('score','best',99)
	score.save(new_dir.path_join('scores.cfg'))
	game.Expedition.import_legacy_saves(new_dir)
	assert(score.load(new_dir.path_join('scores.cfg')) == OK and score.get_value('score','best') == 99)
	for folder in [old_dir,new_dir]:
		DirAccess.remove_absolute(folder.path_join('scores.cfg'))
		DirAccess.remove_absolute(folder.path_join('expedition.save'))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(sandbox)
	assert(restored and game.world.world_seed == saved_seed and game.world.rng.state == saved_rng)
	assert(game.stalker.position == saved_enemy and game.cells == saved_cells and game.stalker.behavior == game.stalker.RETREAT)
	assert(suit.health == saved_health and suit.bleeding > 0)
	suit.tick(2.5,0,true)
	assert(suit.bleeding == 0 and suit.limp == 0 and suit.health>saved_health)
	assert(suit.hit(true) and suit.health<40)
	var pause = InputEventKey.new()
	pause.keycode = KEY_ESCAPE
	pause.pressed = true
	game._unhandled_input(pause)
	var paused_time = game.elapsed
	game._physics_process(1.0)
	assert(game.state==game.PAUSED and game.elapsed==paused_time)
	game._unhandled_input(pause)
	assert(game.state==game.RUNNING)
	print('Explorer, stealth, Stalker isolation, pause and v1/v2 saves passed')
	return true
