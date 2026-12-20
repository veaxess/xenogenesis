extends AudioStreamPlayer

const World = preload('res://src/world/world.gd')
const RATE = 16000
var rng := RandomNumberGenerator.new()
var footsteps := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var claws := AudioStreamPlayer2D.new()
var voice := AudioStreamPlayer2D.new()
var surfaces := {}
var growl: AudioStreamWAV
var cry: AudioStreamWAV
var stride := 25.0
var monster_stride := 0.0
var breath_delay := 1.5

func _ready():
	rng.seed = 731
	add_child(footsteps)
	add_child(ambience)
	for source in [claws,voice]:
		add_child(source)
		source.max_distance = 730
		source.panning_strength = 1.5
	stream = make_clip(.3, pickup)
	for kind in [World.CONCRETE,World.GRASS,World.CERAMIC,World.SOIL]:
		surfaces[kind] = make_clip(.28,footfall.bind(kind))
	claws.stream = make_clip(.32,footfall.bind(World.CONCRETE))
	claws.max_polyphony = 3
	growl = make_clip(1.35,vocal.bind(false))
	cry = make_clip(.8,vocal.bind(true))
	ambience.stream = make_clip(12.0,wind,true)
	ambience.play()
	rng.randomize()

func update_steps(distance: float, ground: int, noise := 1.0) -> bool:
	stride += distance
	if stride >= 46:
		stride -= 46
		footsteps.stream = surfaces[ground]
		footsteps.volume_db = linear_to_db(noise)
		footsteps.pitch_scale = rng.randf_range(.92,1.08)
		footsteps.play()
		return true
	return false

func update_stalker(dt: float, game, previous: Vector2, old_behavior: int):
	var distance = game.stalker.position.distance_to(game.player)
	var muffled = distance < voice.max_distance and not game.world.clear_path(game.player,game.stalker.position)
	for source in [claws,voice]:
		source.global_position = game.stalker.position
		source.volume_db = -7 if muffled else 0
	monster_stride += previous.distance_to(game.stalker.position)
	if monster_stride >= 42:
		monster_stride -= 42
		claws.pitch_scale = rng.randf_range(.56,.69)
		claws.play()
	breath_delay -= dt
	var recoiling = game.stalker.behavior == game.stalker.RETREAT and old_behavior != game.stalker.RETREAT
	var warning = game.stalker.behavior == game.stalker.BRACE and old_behavior != game.stalker.BRACE
	if warning or recoiling or game.state == game.DEAD or (distance < 510 and breath_delay <= 0):
		voice.stream = cry if recoiling else growl
		voice.pitch_scale = 1.45 if warning else rng.randf_range(.89,1.06)
		voice.play()
		breath_delay = rng.randf_range(2.8,5.4)

# Bake the samples once, rather than generating noise in the frame loop.
func make_clip(seconds: float, waveform: Callable, repeat := false) -> AudioStreamWAV:
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	var frames = int(seconds*RATE)
	var samples = PackedByteArray()
	samples.resize(frames*2)
	for i in frames:
		var t = float(i)/RATE
		var fade = smoothstep(0,.004,t)*smoothstep(0,.025,seconds-t)
		var value: float = waveform.call(t)
		samples.encode_s16(i*2,int(clampf(value*fade,-1,1)*32767))
	clip.data = samples
	if repeat:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = frames
	return clip

func pickup(t: float) -> float:
	return .09*exp(-18*t)*sin(TAU*740*t)

var grit := 0.0
func footfall(t: float, kind: int) -> float:
	var toe = maxf(t-.069,0)
	var weight = exp(-28*t)+.55*smoothstep(0,.008,toe)*exp(-26*toe)
	var sole = sin(TAU*88*t+3.1*(1-exp(-55*t)))
	grit = lerpf(grit,rng.randf_range(-1,1),.34)
	match kind:
		World.GRASS:
			return .085*sole*weight+.17*grit*exp(-12*t)*(.7+.3*sin(146*t))
		World.SOIL:
			return weight*(.15*sole+.085*grit)
		World.CERAMIC:
			return weight*(.14*sole+.07*grit+.052*sin(TAU*812*t))
	return weight*(.19*sole+.14*grit)

func vocal(t: float, hurt: bool) -> float:
	var envelope = smoothstep(0,.12,t)*smoothstep(0,.48,(.8 if hurt else 1.35)-t)
	var phase = TAU*(t*(144-64*t) if hurt else 59*t)+.52*sin(24*t)+.15*sin(119*t)
	var throat = sin(phase)+.6*sin(2*phase)+.33*sin(5*phase)+.21*sin(7*phase)
	return .17*envelope*throat*(.78+.22*sin(89*t+sin(34*t)))

var air := 0.0
var distant := 0.0
func wind(t: float) -> float:
	# Two low-pass stages soften gusts; the long swells leave gaps for footsteps.
	air = lerpf(air,rng.randf_range(-1,1),.055)
	distant = lerpf(distant,air,.041)
	var cycle = TAU*t/12
	var gust = .6+.23*sin(2*cycle)+.15*sin(5*cycle)
	var moan = sin(TAU*158*t+3*sin(cycle))*.014*pow(maxf(0,sin(cycle)),3)
	return (.32*distant*gust+moan)*smoothstep(0,.5,minf(t,12-t))
