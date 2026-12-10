extends Node
## Sons generes en direct (pas de fichiers audio) :
## moteur turbopropulseur, vent selon la vitesse, turbulence, alarme de decrochage.

const RATE := 22050.0

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var enabled := true

# Etat lisse
var throttle := 0.0
var speed := 0.0
var turb := 0.0
var stall := false

var _thr := 0.0
var _spd := 0.0
var _turb := 0.0
var _ph_prop := 0.0
var _ph_whine := 0.0
var _ph_horn := 0.0
var _lp_wind := 0.0
var _lp_rumble := 0.0
var _t := 0.0

func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.2
	player = AudioStreamPlayer.new()
	player.stream = gen
	player.volume_db = 0.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback()

func set_enabled(v: bool) -> void:
	enabled = v
	player.volume_db = 0.0 if v else -80.0

func _process(_delta: float) -> void:
	if playback == null:
		return
	var n := playback.get_frames_available()
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		# Lissage des parametres (pas de sauts)
		_thr += (throttle - _thr) * 0.0004
		_spd += (speed - _spd) * 0.0004
		_turb += (turb - _turb) * 0.001
		_t += 1.0 / RATE

		# Helices : frequence de passage des pales (grave, pulse)
		var f_prop := 38.0 + _thr * 62.0 + _spd * 0.15
		_ph_prop = fmod(_ph_prop + f_prop / RATE, 1.0)
		var saw := _ph_prop * 2.0 - 1.0
		var prop := (saw * 0.55 + sin(_ph_prop * TAU) * 0.45) * (0.35 + _thr * 0.65)

		# Sifflement de la turbine (aigu, discret)
		var f_whine := 650.0 + _thr * 900.0
		_ph_whine = fmod(_ph_whine + f_whine / RATE, 1.0)
		var whine := sin(_ph_whine * TAU) * (0.05 + _thr * 0.07)

		# Vent : bruit filtre, plus fort avec la vitesse
		var noise := randf_range(-1.0, 1.0)
		_lp_wind += (noise - _lp_wind) * (0.05 + clampf(_spd / 120.0, 0.0, 1.0) * 0.15)
		var wind: float = _lp_wind * clampf(_spd / 110.0, 0.0, 1.0) * 0.9

		# Grondement de turbulence (tres grave)
		_lp_rumble += (noise - _lp_rumble) * 0.01
		var rumble: float = _lp_rumble * _turb * 3.0

		# Alarme de decrochage (bip intermittent)
		var horn := 0.0
		if stall and fmod(_t, 0.5) < 0.3:
			_ph_horn = fmod(_ph_horn + 820.0 / RATE, 1.0)
			horn = (0.25 if _ph_horn < 0.5 else -0.25)

		var s: float = clamp((prop * 0.45 + whine + wind + rumble + horn) * 2.2, -1.0, 1.0)
		buf[i] = Vector2(s, s)
	playback.push_buffer(buf)
