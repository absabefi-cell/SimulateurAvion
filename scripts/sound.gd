extends Node
## Sons du jeu, fabriques au demarrage en boucles audio (pas de fichiers) :
## moteur turbopropulseur, vent, turbulence, alarme de decrochage.
## Fonctionne dans le navigateur (mode "sample" du web) et sur Android.

const RATE := 22050
const ENGINE_BASE := 50.0   # frequence des pales dans la boucle

var enabled := true
var throttle := 0.0
var speed := 0.0
var turb := 0.0
var stall := false

var engine: AudioStreamPlayer
var wind: AudioStreamPlayer
var rumble: AudioStreamPlayer
var horn: AudioStreamPlayer
var _thr := 0.0
var _spd := 0.0
var _turb := 0.0

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = samples.size()
	return w

func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	return p

func _ready() -> void:
	var n := RATE  # 1 seconde : nombre entier de cycles, la boucle est parfaite
	# Moteur : helices (dent de scie + sinus) + sifflement de turbine
	var eng := PackedFloat32Array(); eng.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ph := fmod(t * ENGINE_BASE, 1.0)
		var prop := (ph * 2.0 - 1.0) * 0.5 + sin(TAU * ENGINE_BASE * t) * 0.4 + sin(TAU * ENGINE_BASE * 2.0 * t) * 0.15
		var whine := sin(TAU * 700.0 * t) * 0.12 + sin(TAU * 1400.0 * t) * 0.04
		eng[i] = prop * 0.75 + whine
	engine = _player(_make_wav(eng))

	# Vent : bruit filtre, avec fondu aux extremites pour une boucle sans clic
	var wn := PackedFloat32Array(); wn.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1, 1) - lp) * 0.12
		wn[i] = lp * 2.2
	_crossfade(wn)
	wind = _player(_make_wav(wn))

	# Turbulence : grondement tres grave
	var rb := PackedFloat32Array(); rb.resize(n)
	var lp2 := 0.0
	for i in n:
		lp2 += (randf_range(-1, 1) - lp2) * 0.015
		rb[i] = lp2 * 6.0
	_crossfade(rb)
	rumble = _player(_make_wav(rb))

	# Alarme de decrochage : bip 820 Hz, 0.3 s sur 0.5 s
	var hn := PackedFloat32Array(); hn.resize(RATE / 2)
	for i in hn.size():
		var t := float(i) / RATE
		hn[i] = (0.5 if fmod(t * 820.0, 1.0) < 0.5 else -0.5) if t < 0.3 else 0.0
	horn = _player(_make_wav(hn))


var started := false

## Demarre les sons (appele apres le premier toucher : exigence des navigateurs)
func start() -> void:
	if started:
		return
	started = true
	for p in [engine, wind, rumble, horn]:
		p.play()

func _crossfade(a: PackedFloat32Array) -> void:
	var k := 2000
	var n := a.size()
	for i in k:
		var w := float(i) / k
		a[i] = a[i] * w + a[n - k + i] * (1.0 - w)

func set_enabled(v: bool) -> void:
	enabled = v

func _db(x: float) -> float:
	return -80.0 if x < 0.001 else linear_to_db(x)

func _process(delta: float) -> void:
	if not started:
		return
	var k: float = clamp(delta * 3.0, 0.0, 1.0)
	_thr = lerp(_thr, throttle, k)
	_spd = lerp(_spd, speed, k)
	_turb = lerp(_turb, turb, k)
	var m := 1.0 if enabled else 0.0
	engine.pitch_scale = max(0.3, (38.0 + _thr * 62.0 + _spd * 0.15) / ENGINE_BASE)
	engine.volume_db = _db(m * (0.35 + _thr * 0.65))
	wind.volume_db = _db(m * clamp(_spd / 110.0, 0.0, 1.0) * 0.7)
	wind.pitch_scale = 0.8 + clamp(_spd / 120.0, 0.0, 1.0) * 0.6
	rumble.volume_db = _db(m * _turb)
	horn.volume_db = _db(m * (0.6 if stall else 0.0))
