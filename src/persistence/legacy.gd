extends RefCounted

# Both early formats used the smaller terrain generator. Discard creature state
# and resolve old combat wounds so a returning engineer cannot bleed out.
static func upgrade_expedition(data: Dictionary):
	if not data.get('level') is Dictionary or not data.get('explorer') is Dictionary:
		return
	if data.version <= 2:
		data.level.legacy_map = true
		for field in ['bleeding','limp','protection']:
			data.explorer[field] = 0.0
	# Previously powered banks return as wreckage, available to salvage once.
	data.level.erase('repaired')
	data.level.salvaged = {}
	data.level.scrap = 0
	data.version = 4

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
