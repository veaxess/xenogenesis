extends RefCounted

const PATH = 'user://expedition.save'
const VERSION = 6
const Inventory = preload('res://src/player/inventory.gd')
# Save the simulation, not nodes, render resources, or derived navigation caches.
const FIELDS = {
	'level': ['player','aim','charge','light_on','elapsed','depleted','legacy_map','stone_age','salvaged'],
	'inventory': ['slots','caches'],
	'explorer': ['health','stamina','exhausted','regen_delay','protection','bleeding','limp','crouching'],
	'sound': ['stride']
}

const Legacy = preload("res://src/persistence/legacy.gd")

static func import_legacy_saves(current := OS.get_user_data_dir()):
	Legacy.import_legacy_saves(current)

static func component(game, section: String) -> Object:
	return game if section == 'level' else game.get(section)

static func save(game, path := PATH) -> Error:
	var data = {'version':VERSION,'seed':game.world.world_seed,'rng':game.world.rng.state}
	for section in FIELDS:
		var source = component(game,section)
		data[section] = {}
		for field in FIELDS[section]:
			data[section][field] = source.get(field)
	var file = FileAccess.open(path+'.tmp',FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_var(data)
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))

static func restore(game, path := PATH) -> bool:
	var file = FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var data = file.get_var()
	if not data is Dictionary:
		return false
	if data.get('version') in [1,2,3,4]:
		Legacy.upgrade_expedition(data)
	if data.get('version') == 5 and data.get('level') is Dictionary:
		data.level.stone_age = false
		data.version = VERSION
	if data.get('version') != VERSION:
		return false
	if not data.get('seed') is int or not data.get('rng') is int:
		return false
	for section in FIELDS:
		if not data.get(section) is Dictionary:
			return false
		var target = component(game,section)
		for field in FIELDS[section]:
			if typeof(data[section].get(field)) != typeof(target.get(field)):
				return false
	if not Inventory.valid(data.inventory):
		return false
	game.stone_age = data.level.stone_age
	game.legacy_map = data.level.legacy_map
	game.setup_world(data.seed)
	game.world.rng.state = data.rng
	for section in FIELDS:
		var target = component(game,section)
		for field in FIELDS[section]:
			target.set(field,data[section][field])
	for id in game.salvaged:
		game.world.props.erase(id)
	for cell in game.depleted:
		game.cells.erase(cell)
	return true
