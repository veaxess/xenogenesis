extends RefCounted

const PATH = 'user://expedition.save'
const VERSION = 1
# Save the simulation, not nodes, render resources, or derived navigation caches.
const FIELDS = {
	'level': ['player','aim','charge','light_on','elapsed','depleted','stalker','stalker_angle',
		'behavior','phase_left','destination','flank','exposure','pursuit','lunge_dir','scan_left','danger'],
	'explorer': ['health','stamina','exhausted','regen_delay','protection','bleeding','limp','crouching'],
	'senses': ['confidence','confirmed','last_known','memory'],
	'director': ['pressure','cooldown','hint_delay'],
	'sound': ['stride','monster_stride','breath_delay']
}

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

static func save(game, path := PATH) -> Error:
	var data = {'version':VERSION,'seed':game.world.world_seed,'rng':game.world.rng.state}
	for section in FIELDS:
		var source = game if section == 'level' else game.get(section)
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
	if not data is Dictionary or data.get('version') != VERSION:
		return false
	if not data.get('seed') is int or not data.get('rng') is int:
		return false
	for section in FIELDS:
		if not data.get(section) is Dictionary:
			return false
		var target = game if section == 'level' else game.get(section)
		for field in FIELDS[section]:
			if typeof(data[section].get(field)) != typeof(target.get(field)):
				return false
	game.setup_world(data.seed)
	game.world.rng.state = data.rng
	for section in FIELDS:
		var target = game if section == 'level' else game.get(section)
		for field in FIELDS[section]:
			target.set(field,data[section][field])
	for cell in game.depleted:
		game.cells.erase(cell)
	return true
