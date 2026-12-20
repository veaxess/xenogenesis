extends RefCounted

# Version 1 kept the Stalker's simulation fields directly on the level.
static func upgrade_v1(data: Dictionary):
	if not data.get('level') is Dictionary:
		return
	var level: Dictionary = data.level
	var actor = {'position': level.get('stalker'), 'facing': level.get('stalker_angle')}
	for field in ['behavior','phase_left','destination','flank','exposure','pursuit','lunge_dir','scan_left']:
		actor[field] = level.get(field)
	data.stalker = actor
	data.version = 2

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
