extends AudioStreamPlayer

const World = preload('res://src/world/world.gd')
const RATE = 16000
var rng := RandomNumberGenerator.new()
var footsteps := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var surfaces := {}
var stride := 25.0

func _ready():
	rng.seed = 731
	add_child(footsteps)
	add_child(ambience)
	stream = make_clip(.3, pickup)
	for kind in [World.CONCRETE,World.SHALE,World.CERAMIC,World.SOIL]:
		surfaces[kind] = make_clip(.28,footfall.bind(kind))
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
		World.SHALE:
			return .085*sole*weight+.17*grit*exp(-12*t)*(.7+.3*sin(146*t))
		World.SOIL:
			return weight*(.15*sole+.085*grit)
		World.CERAMIC:
			return weight*(.14*sole+.07*grit+.052*sin(TAU*812*t))
	return weight*(.19*sole+.14*grit)

var air := 0.0
var distant := 0.0
func wind(t: float) -> float:
	# Two low-pass stages soften gusts; the long swells leave gaps for footsteps.
	air = lerpf(air,rng.randf_range(-1,1),.055)
	distant = lerpf(distant,air,.041)
	var cycle = TAU*t/12
	var gust = .6+.23*sin(2*cycle)+.15*sin(5*cycle)
	return .32*distant*gust*smoothstep(0,.5,minf(t,12-t))
