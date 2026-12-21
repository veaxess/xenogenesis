extends RefCounted

const Inventory = preload('res://src/player/inventory.gd')
const World = preload('res://src/world/world.gd')

# Both early formats used the smaller terrain generator. Discard creature state
# and resolve old combat wounds so a returning engineer cannot bleed out.
static func upgrade_expedition(data: Dictionary):
	if not data.get('level') is Dictionary or not data.get('explorer') is Dictionary:
		return
	if data.version <= 2:
		data.level.legacy_map = true
		for field in ['bleeding','limp','protection']:
			data.explorer[field] = 0.0
	if data.version < 4:
		data.level.erase('repaired')
		data.level.salvaged = {}
		data.level.scrap = 0
	var count = data.level.get('scrap')
	if not count is int or count < 0 or not data.level.get('player') is Vector2:
		return
	# A v4 wreck yielded at most five units. Bound the conversion before allocating stacks.
	if not data.level.get('salvaged') is Dictionary or count > 5*data.level.salvaged.size():
		return
	var pack = Inventory.new()
	var carried = mini(count,Inventory.LIMIT/Inventory.ITEMS.metal.grams)
	pack.add({'metal':carried})
	count -= carried
	var tile = Vector2i((data.level.player/World.TILE).floor())
	while count > 0:
		var amount = mini(count,Inventory.ITEMS.metal.stack)
		pack.caches.get_or_add(tile,[]).append({'id':'metal','qty':amount})
		count -= amount
	data.inventory = {'slots':pack.slots,'caches':pack.caches}
	data.level.erase('scrap')
	data.version = 5

# Changing the project name also changes Godot's default user:// directory.
static func import_legacy_saves(current := OS.get_user_data_dir()):
	var legacy = current.get_base_dir().path_join('Lights Out')
	for name in ['expedition.save','scores.cfg']:
		var source = legacy.path_join(name)
		var target = current.path_join(name)
		if not FileAccess.file_exists(source) or FileAccess.file_exists(target):
			continue
		var temporary = target+'.importing'
		var error = DirAccess.copy_absolute(source,temporary)
		if error == OK:
			error = DirAccess.rename_absolute(temporary,target)
		if error != OK:
			push_warning('Could not import %s: %s' % [name,error_string(error)])
