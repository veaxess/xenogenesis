extends SceneTree

const World = preload('res://src/world/world.gd')

func _initialize():
	run.call_deferred()

func run():
	var passed = check()
	await create_timer(.35).timeout
	quit(0 if passed else 1)

func check_inventory():
	var pack = preload('res://src/player/inventory.gd').new()
	assert(not pack.add({'metal':-1}) and not pack.add({'unknown':2}))
	assert(pack.add({'metal':12}) and pack.slots[1].qty == 2)
	pack.move_stack(0,1)
	assert(pack.slots[0].qty == 2 and pack.slots[1].qty == 10)
	assert(pack.add({'metal':35}))
	var before = pack.slots.duplicate(true)
	assert(not pack.add({'wire':1,'metal':1}) and pack.slots == before)
	assert(pack.add({'metal':1}) and pack.mass(pack.slots) == pack.LIMIT)
	var tile = Vector2i(7,9)
	pack.drop(0,tile)
	assert(pack.slots[0].is_empty() and pack.retrieve(tile) == {'metal':10})
	assert(pack.caches.is_empty() and pack.retrieve(tile).is_empty())
	pack = preload('res://src/player/inventory.gd').new()
	assert(pack.add({'board':6*pack.slots.size()}))
	assert(not pack.add({'wire':1}))
	pack.drop(0,tile)
	assert(pack.add({'wire':1}) and pack.retrieve(tile).is_empty())
	assert(pack.caches[tile][0] == {'id':'board','qty':6})
	assert(not pack.valid_stack({'id':'board','qty':7}))
	assert(not pack.valid_stack({'id':'unknown','qty':1}))

func check():
	check_inventory()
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
	assert(game.charge == game.CELL_POWER and game.inventory.mass(game.inventory.slots) == 0)
	game.salvage(1,true)
	assert(game.salvage_progress == 1 and game.nearby_wreck == bank)
	game.salvage(.1,false)
	assert(game.salvage_progress == 0 and game.salvaged.is_empty())
	assert(game.inventory.add({'metal':48}))
	game.refresh_capacity()
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.pack_full and game.world.props.has(bank) and game.salvaged.is_empty())
	game.inventory = game.Inventory.new()
	game.refresh_capacity()
	game.salvage(game.SALVAGE_TIME,true)
	assert(not game.world.props.has(bank) and game.inventory.slots[0] == {'id':'metal','qty':2})
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.inventory.mass(game.inventory.slots) == 1650)
	game.player = game.world.center(hatch)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.inventory.slots[4] == {'id':'polymer','qty':2})
	game.player = game.world.center(sign_tile)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.inventory.slots[0].qty == 6)
	game.elapsed = 240
	for code in [KEY_5,KEY_ENTER,KEY_ESCAPE]:
		key.keycode = code
		game._unhandled_input(key)
	assert(game.cursor == 4 and game.selected == -1 and game.state == game.PACK)
	for code in [KEY_1,KEY_ENTER,KEY_RIGHT,KEY_ENTER,KEY_X]:
		key.keycode = code
		game._unhandled_input(key)
	game._physics_process(1.0)
	assert(game.state == game.PACK and game.elapsed == 240)
	assert(game.inventory.slots[0].id == 'wire' and game.inventory.slots[1].is_empty())
	assert(game.inventory.caches[sign_tile][0] == {'id':'metal','qty':6})
	key.keycode = KEY_TAB
	game._unhandled_input(key)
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
	game.inventory = game.Inventory.new()
	game.elapsed = 0
	assert(game.Expedition.restore(game,path))
	assert(game.world.world_seed == saved_seed and game.cells == saved_cells)
	assert(game.inventory.slots[0].id=='wire' and game.elapsed==240 and game.daylight()==0)
	key.keycode = KEY_R
	game._unhandled_input(key)
	assert(game.inventory.slots[1].qty==6 and game.inventory.caches.is_empty())
	for id in [bank,hatch,sign_tile]:
		assert(game.salvaged.has(id) and not game.world.props.has(id))
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	assert(data.version == 5 and not data.has('stalker'))
	data.inventory.slots[0].qty = -1
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	assert(not game.Expedition.restore(game,path))
	data.erase('inventory')
	data.version = 4
	data.level.scrap = 9
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	assert(game.Expedition.restore(game,path))
	assert(game.inventory.slots[0] == {'id':'metal','qty':9} and not game.world.props.has(bank))
	data.level.scrap = 60
	for i in 12:
		data.level.salvaged[Vector2i(i,1)] = true
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	assert(game.Expedition.restore(game,path))
	assert(game.inventory.mass(game.inventory.slots)==24000 and game.inventory.mass(game.inventory.caches[sign_tile])==6000)
	data.version = 3
	data.level.erase('scrap')
	data.level.erase('salvaged')
	data.level.repaired = {bank:true}
	FileAccess.open(path,FileAccess.WRITE).store_var(data)
	assert(game.Expedition.restore(game,path))
	assert(game.world.extent==256 and game.inventory.slots[0].is_empty() and game.salvaged.is_empty())
	game.player = game.world.center(bank)
	game.salvage(game.SALVAGE_TIME,true)
	assert(game.inventory.slots[0].qty==2 and FileAccess.open(path,FileAccess.READ).get_var().version==3)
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
		assert(game.explorer.bleeding==0 and game.salvaged.is_empty() and game.inventory.slots[0].is_empty())
		assert(FileAccess.open(path,FileAccess.READ).get_var().version == version)
	assert(game.Expedition.save(game,path)==OK and game.Expedition.restore(game,path))
	assert(game.world.extent==128 and game.cells.size()==63)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print('Clock, controls, inventory, salvage and v1–v5 expeditions passed')
	return true
