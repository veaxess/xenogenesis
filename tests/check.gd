extends SceneTree

const World = preload('res://src/world/world.gd')

func _initialize():
	run.call_deferred()

func run():
	var passed = check()
	await create_timer(.35).timeout
	quit(0 if passed else 1)

func check():
	var first = World.new(42)
	var replay = World.new(42)
	assert(first.walls == replay.walls and first.batteries == replay.batteries)
	for value in 24:
		var world = World.new(value)
		assert(world.extent == 256 and world.walls != first.walls)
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
		assert(visited.size() > world.extent*world.extent*.75)
		assert(world.props[World.START+Vector2i(-2,0)] == World.RELAY)
		for id in world.props:
			assert(visited.has(id))
		for kind in [World.SHALE,World.SOIL,World.CONCRETE,World.CERAMIC]:
			assert(world.terrain.has(kind))
		assert(world.batteries.size()==256)
		for p in world.batteries:
			assert(visited.has(world.tile(p)) and world.walkable(p,14))
	print('24 open worlds connected')
	var game = load('res://scenes/level.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.state = game.RUNNING
	game.queue_free()
	assert(not game.has_node('Stalker') and game.sound.ambience.playing)
	assert(not game.light_on and game.local_hours() == 8 and game.daylight() == 1)
	assert(not game.world.walkable(Vector2.ZERO,14))
	for clip in game.sound.surfaces.values()+[game.sound.ambience.stream]:
		var pcm = clip.data
		var peak = 0
		for i in range(0,pcm.size(),2):
			peak = maxi(peak,absi(pcm.decode_s16(i)))
		assert(peak > 100 and peak < 32767)
	game.elapsed = game.DAY_SECONDS*10/24
	assert(game.daylight()>0 and game.daylight()<1)
	game.elapsed = game.DAY_SECONDS*16/24
	assert(game.daylight()==0)
	game.elapsed = game.DAY_SECONDS
	assert(game.daylight()==1 and game.local_hours()==32)
	var start = game.player
	Input.action_press('ui_right')
	Input.action_press('ui_up')
	game._physics_process(.016)
	assert(game.player == start and game.aim.is_equal_approx(Vector2(1,-1).normalized()))
	Input.action_release('ui_right')
	Input.action_release('ui_up')
	var key = InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	game._unhandled_input(key)
	assert(game.light_on)
	game.charge = 0
	game.player = game.cells[0]
	game._physics_process(.016)
	assert(game.charge==game.CELL_POWER and game.light_on and game.cells.size()==255)
	var suit = game.explorer
	assert(suit.speed(true,true) == suit.CROUCH)
	assert(suit.speed(false,true) == suit.SPRINT)
	suit.tick(.1,0,false)
	assert(suit.stamina == 100 and not suit.sprinting)
	suit.speed(false,true)
	suit.tick(5.0,1200,false)
	assert(suit.exhausted and suit.speed(false,true) == suit.WALK)
	suit.tick(1.2,0,false)
	suit.tick(2,0,false)
	assert(not suit.exhausted and suit.stamina>=30)
	var bank = World.START+Vector2i(-2,0)
	var hatch = World.START+Vector2i(-4,-1)
	var sign_tile = World.START+Vector2i(-4,1)
	game.player = start+Vector2.LEFT*World.TILE
	game.light_on = false
	game._physics_process(3.0)
	assert(game.charge == game.CELL_POWER and game.scrap == 0)
	game.salvage(1,true)
	assert(game.salvage_progress == 1 and game.nearby_wreck == bank)
	game.salvage(.1,false)
	assert(game.salvage_progress == 0 and game.salvaged.is_empty())
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.scrap == 5 and not game.world.props.has(bank))
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.scrap == 5)
	game.player = game.world.center(hatch)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.scrap == 8)
	game.player = game.world.center(sign_tile)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.scrap == 9)
	game.elapsed = 240
	key.keycode = KEY_ESCAPE
	game._unhandled_input(key)
	game._physics_process(1.0)
	assert(game.state==game.PAUSED and game.elapsed==240)
	game._unhandled_input(key)
	assert(game.state==game.RUNNING)
	var path = 'user://test-%d.save' % Time.get_ticks_usec()
	var saved_seed = game.world.world_seed
	var saved_cells = game.cells.duplicate()
	assert(game.Expedition.save(game,path)==OK)
	game.salvaged.clear()
	game.scrap = 0
	game.elapsed = 0
	assert(game.Expedition.restore(game,path))
	assert(game.world.world_seed == saved_seed and game.cells == saved_cells)
	assert(game.scrap==9 and game.elapsed==240 and game.daylight()==0)
	for id in [bank,hatch,sign_tile]:
		assert(game.salvaged.has(id) and not game.world.props.has(id))
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	assert(data.version == 4 and not data.has('stalker'))
	data.version = 3
	data.level.erase('scrap')
	data.level.erase('salvaged')
	data.level.repaired = {bank:true}
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	assert(game.Expedition.restore(game,path))
	assert(game.world.extent==256 and game.scrap==0 and game.salvaged.is_empty())
	game.player = game.world.center(bank)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.scrap==5 and FileAccess.open(path,FileAccess.READ).get_var().version==3)
	var old = World.new(42,true)
	data.seed = 42
	data.level.player = old.center(old.start_tile)
	data.level.depleted = {old.batteries[0]:300.0}
	data.level.erase('legacy_map')
	data.level.erase('repaired')
	data.explorer.bleeding = 10.0
	for version in [1,2]:
		data.version = version
		FileAccess.open(path,FileAccess.WRITE).store_var(data)
		assert(game.Expedition.restore(game,path))
		assert(game.world.extent==128 and game.world.walls==old.walls and game.cells.size()==63)
		assert(game.explorer.bleeding==0 and game.salvaged.is_empty() and game.scrap==0)
		assert(FileAccess.open(path,FileAccess.READ).get_var().version == version)
	assert(game.Expedition.save(game,path)==OK and game.Expedition.restore(game,path))
	assert(game.world.extent==128 and game.cells.size()==63)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print('Clock, controls, salvage and v1–v4 expeditions passed')
	return true
