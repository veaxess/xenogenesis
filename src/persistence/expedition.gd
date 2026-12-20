extends RefCounted

const PATH = 'user://expedition.save'
const VERSION = 2
# Save the simulation, not nodes, render resources, or derived navigation caches.
const FIELDS = {
	'level': ['player','aim','charge','light_on','elapsed','depleted','danger'],
	'stalker': ['position','facing','behavior','phase_left','destination','flank','exposure','pursuit','lunge_dir','scan_left'],
	'explorer': ['health','stamina','exhausted','regen_delay','protection','bleeding','limp','crouching'],
	'senses': ['confidence','confirmed','last_known','memory'],
	'director': ['pressure','cooldown','hint_delay'],
	'sound': ['stride','monster_stride','breath_delay']
}

const Legacy = preload("res://src/persistence/legacy.gd")

static func import_legacy_saves(current := OS.get_user_data_dir()):
	Legacy.import_legacy_saves(current)

static func component(game, section: String) -> Object:
	match section:
		'level': return game
		'senses': return game.stalker.senses
		_: return game.get(section)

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
	if data.get('version') == 1:
		Legacy.upgrade_v1(data)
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
	game.setup_world(data.seed)
	game.world.rng.state = data.rng
	for section in FIELDS:
		var target = component(game,section)
		for field in FIELDS[section]:
			target.set(field,data[section][field])
	for cell in game.depleted:
		game.cells.erase(cell)
	return true
