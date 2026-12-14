extends Node3D
## Casablanca Pilote : scene principale.
## Construit le monde, l'avion, les orages, les cameras et l'interface.

const PlaneScript := preload("res://scripts/plane.gd")
const StormScript := preload("res://scripts/storm.gd")
const RadarScript := preload("res://scripts/radar.gd")
const TouchScript := preload("res://scripts/touch_control.gd")
const SoundScript := preload("res://scripts/sound.gd")
const AccueilScript := preload("res://scripts/accueil.gd")
const VERSION := "0.3"

var plane: Node3D
var sound: Node
var btn_son: Button
var lbl_diag: Label
var start_overlay: Control
var started := false
var storms: Array = []
var cams: Array[Camera3D] = []
var cam_names := ["Poursuite", "Cockpit", "Pilote"]
var cam_idx := 0
var chase_cam: Camera3D
var welcome_cam: Camera3D
var accueil: Node3D
var has_flown := false       # l'avion a vole depuis le dernier depart
var welcome_state := 0       # 0 rien, 1 il marche vers l'avion, 2 il est arrive

var lbl_info: Label
var lbl_msg: Label
var lbl_warn: Label
var btn_cam: Button
var btn_gyro: Button
var radar: Control
var stick: Control
var lever: Control
var msg_timer := 0.0
var gyro_mode := 0          # 0 = non, 1 = oui, 2 = inverse
var gyro_base := Vector3.ZERO
var gyro_calib := 0.0
var gyro_wait := 0
const GYRO_SENS := 3.5      # m/s2 pour un coup de manche complet (environ 20 degres)

func _ready() -> void:
	randomize()
	_build_environment()
	_build_ground()
	_build_runway()
	plane = PlaneScript.new()
	add_child(plane)
	plane.message.connect(_show_msg)
	plane.reset_on_runway()
	sound = SoundScript.new()
	add_child(sound)
	accueil = AccueilScript.new()
	add_child(accueil)
	accueil.arrived.connect(_on_welcome_arrived)
	_build_storms()
	_build_cameras()
	_build_ui()
	_setup_web_gyro()
	_show_msg("Bienvenue commandant! Mets les gaz, puis tire le manche à 70 kt.", true)
	_build_start_overlay()

# ---------------------------------------------------------------- Monde
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.2, 0.42, 0.78)
	sm.sky_horizon_color = Color(0.68, 0.78, 0.9)
	sm.ground_horizon_color = Color(0.55, 0.6, 0.6)
	sm.ground_bottom_color = Color(0.25, 0.3, 0.25)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.77, 0.86)
	env.fog_density = 0.00004
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m

func _build_ground() -> void:
	var g := PlaneMesh.new()
	g.size = Vector2(80000, 80000)
	var gi := MeshInstance3D.new()
	gi.mesh = g
	gi.material_override = _mat(Color(0.33, 0.47, 0.25))
	gi.position.y = -0.05
	add_child(gi)
	# Champs, arbres et batiments pour sentir la vitesse
	var box := BoxMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = 2500
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.9
	box.material = bm
	for i in mm.instance_count:
		var p := Vector3(randf_range(-15000, 15000), 0, randf_range(-15000, 15000))
		if abs(p.x) < 200 and abs(p.z) < 2500:
			p.x += 600.0 * sign(p.x + 0.01)
		var tree := randf() < 0.7
		var s := Vector3(randf_range(8, 16), randf_range(8, 18), randf_range(8, 16)) if tree else Vector3(randf_range(15, 40), randf_range(6, 30), randf_range(15, 40))
		p.y = s.y * 0.5
		mm.set_instance_transform(i, Transform3D(Basis().scaled(s), p))
		mm.set_instance_color(i, Color(0.18, 0.32, 0.15) if tree else Color(0.75, 0.72, 0.68))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	# Grandes parcelles de champs
	var field := PlaneMesh.new()
	field.size = Vector2(1, 1)
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.use_colors = true
	fm.mesh = field
	fm.instance_count = 400
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	field.material = fmat
	var cols := [Color(0.55, 0.5, 0.28), Color(0.4, 0.55, 0.25), Color(0.5, 0.42, 0.3), Color(0.3, 0.42, 0.2)]
	for i in fm.instance_count:
		var p := Vector3(randf_range(-20000, 20000), -0.02, randf_range(-20000, 20000))
		var s := Vector3(randf_range(300, 900), 1, randf_range(300, 900))
		fm.set_instance_transform(i, Transform3D(Basis().scaled(s), p))
		fm.set_instance_color(i, cols[i % cols.size()])
	var fmi := MultiMeshInstance3D.new()
	fmi.multimesh = fm
	add_child(fmi)

func _build_runway() -> void:
	var rw := BoxMesh.new()
	rw.size = Vector3(45, 0.1, 3000)
	var ri := MeshInstance3D.new()
	ri.mesh = rw
	ri.material_override = _mat(Color(0.22, 0.22, 0.24))
	add_child(ri)
	var white := _mat(Color(0.95, 0.95, 0.95))
	var stripe := BoxMesh.new()
	stripe.size = Vector3(1.0, 0.02, 30)
	for i in 25:
		var si := MeshInstance3D.new()
		si.mesh = stripe
		si.material_override = white
		si.position = Vector3(0, 0.06, -1350 + i * 120)
		add_child(si)
	# Seuils (piano)
	var bar := BoxMesh.new()
	bar.size = Vector3(1.8, 0.02, 30)
	for z in [-1470.0, 1470.0]:
		for k in 8:
			var x := -18.0 + k * 5.0 + (2.0 if k >= 4 else 0.0)
			var bi := MeshInstance3D.new()
			bi.mesh = bar
			bi.material_override = white
			bi.position = Vector3(x, 0.06, z)
			add_child(bi)
	# Taxiway et aerogare
	var tw := BoxMesh.new()
	tw.size = Vector3(20, 0.08, 600)
	var ti := MeshInstance3D.new()
	ti.mesh = tw
	ti.material_override = _mat(Color(0.28, 0.28, 0.3))
	ti.position = Vector3(90, 0, 900)
	add_child(ti)
	var term := BoxMesh.new()
	term.size = Vector3(60, 14, 160)
	var tri := MeshInstance3D.new()
	tri.mesh = term
	tri.material_override = _mat(Color(0.85, 0.82, 0.75))
	tri.position = Vector3(160, 7, 900)
	add_child(tri)
	var tower := CylinderMesh.new()
	tower.top_radius = 5; tower.bottom_radius = 4; tower.height = 40
	var toi := MeshInstance3D.new()
	toi.mesh = tower
	toi.material_override = _mat(Color(0.9, 0.9, 0.9))
	toi.position = Vector3(150, 20, 700)
	add_child(toi)

func _build_storms() -> void:
	for i in 9:
		var s := StormScript.new()
		var ang := randf() * TAU
		var dist := randf_range(10000, 26000)
		s.setup(randf_range(1200, 2800), randf_range(0.35, 1.0))
		s.position = Vector3(cos(ang) * dist, 0, sin(ang) * dist)
		add_child(s)
		storms.append(s)
	# Un orage garanti devant la piste, pour le voir au radar des le decollage
	var front := StormScript.new()
	front.setup(2200, 0.95)
	front.position = Vector3(3000, 0, -16000)
	add_child(front)
	storms.append(front)

# ---------------------------------------------------------------- Cameras
func _build_cameras() -> void:
	chase_cam = Camera3D.new()
	chase_cam.far = 60000
	chase_cam.fov = 70
	add_child(chase_cam)
	cams.append(chase_cam)
	var cockpit := Camera3D.new()
	cockpit.position = Vector3(0.35, 2.62, -2.55)
	cockpit.rotation_degrees = Vector3(-3, 0, 0)
	cockpit.fov = 78
	cockpit.near = 0.05
	cockpit.far = 60000
	plane.add_child(cockpit)
	cams.append(cockpit)
	var face := Camera3D.new()
	var fpos := Vector3(0.7, 2.35, -5.0)
	face.transform = Transform3D(Basis.looking_at(Vector3(-0.4, 2.1, -2.9) - fpos, Vector3.UP), fpos)
	face.near = 0.05
	face.far = 60000
	face.fov = 55
	plane.add_child(face)
	cams.append(face)
	welcome_cam = Camera3D.new()
	welcome_cam.fov = 50
	welcome_cam.near = 0.05
	welcome_cam.far = 60000
	add_child(welcome_cam)
	_set_cam(0)

func _set_cam(i: int) -> void:
	cam_idx = i
	cams[i].make_current()
	if btn_cam:
		btn_cam.text = "Cam: " + cam_names[i]

# ---------------------------------------------------------------- Interface
func _btn(text: String, pos: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(170, 60)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)
	lbl_info = Label.new()
	lbl_info.add_theme_font_size_override("font_size", 22)
	panel.add_child(lbl_info)

	lbl_msg = Label.new()
	lbl_msg.set_anchors_preset(Control.PRESET_CENTER)
	lbl_msg.position.y = -150
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_msg.custom_minimum_size = Vector2(620, 0)
	lbl_msg.position.x = -310
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_msg.add_theme_font_size_override("font_size", 26)
	lbl_msg.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_msg.add_theme_constant_override("outline_size", 6)
	root.add_child(lbl_msg)

	lbl_warn = Label.new()
	lbl_warn.set_anchors_preset(Control.PRESET_CENTER)
	lbl_warn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_warn.add_theme_font_size_override("font_size", 34)
	lbl_warn.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	lbl_warn.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_warn.add_theme_constant_override("outline_size", 8)
	root.add_child(lbl_warn)

	lbl_diag = Label.new()
	lbl_diag.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_diag.position = Vector2(16, -30)
	lbl_diag.add_theme_font_size_override("font_size", 15)
	lbl_diag.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	root.add_child(lbl_diag)

	radar = RadarScript.new()
	radar.plane = plane
	radar.storms = storms
	radar.size = Vector2(300, 190)
	radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radar.position = Vector2(-316, 16)
	radar.size = Vector2(300, 190)
	root.add_child(radar)

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	right.position = Vector2(-450, -76)
	right.add_theme_constant_override("separation", 10)
	root.add_child(right)
	btn_cam = _btn("Cam", Vector2.ZERO, func(): _set_cam((cam_idx + 1) % cams.size()))
	right.add_child(btn_cam)
	right.add_child(_btn("Radar", Vector2.ZERO, func(): radar.visible = not radar.visible))
	btn_gyro = _btn("Gyro: non", Vector2.ZERO, _toggle_gyro)
	right.add_child(btn_gyro)
	right.add_child(_btn("Recommencer", Vector2.ZERO, _restart))
	btn_son = _btn("Son: oui", Vector2.ZERO, func():
		sound.set_enabled(not sound.enabled)
		btn_son.text = "Son: oui" if sound.enabled else "Son: non")
	right.add_child(btn_son)
	_set_cam(cam_idx)

	stick = TouchScript.new()
	stick.mode = "stick"
	stick.label = "Manche"
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position = Vector2(40, -260)
	stick.size = Vector2(220, 220)
	root.add_child(stick)

	lever = TouchScript.new()
	lever.mode = "lever"
	lever.label = "Gaz"
	lever.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lever.position = Vector2(-110, -280)
	lever.size = Vector2(70, 240)
	root.add_child(lever)

func _setup_web_gyro() -> void:
	if not OS.has_feature("web"):
		return
	# Dans le navigateur, on lit les capteurs nous-memes et on corrige selon l'orientation de l'ecran
	JavaScriptBridge.eval("""
		window.__gyro = {x: 0, y: 0, z: 0, ok: false, n: 0};
		window.__askMotion = function () {
			try {
				if (typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission === 'function') {
					DeviceMotionEvent.requestPermission();
				}
			} catch (e) {}
		};
		window.addEventListener('devicemotion', function (e) {
			var g = e.accelerationIncludingGravity;
			if (!g || g.x === null) return;
			window.__gyro.n++;
			var deg = (screen.orientation && screen.orientation.angle) || window.orientation || 0;
			var a = deg * Math.PI / 180;
			window.__gyro.x = g.x * Math.cos(a) - g.y * Math.sin(a);
			window.__gyro.y = g.x * Math.sin(a) + g.y * Math.cos(a);
			window.__gyro.z = g.z;
			window.__gyro.ok = true;
		});
	""", true)

## Gravite mesuree, dans le repere de l'ecran (x vers la droite, y vers le haut)
func _read_tilt() -> Vector3:
	if OS.has_feature("web"):
		return Vector3(float(JavaScriptBridge.eval("window.__gyro.x", true)), float(JavaScriptBridge.eval("window.__gyro.y", true)), float(JavaScriptBridge.eval("window.__gyro.z", true)))
	# Sur Android, Godot donne deja les valeurs tournees selon l'ecran, mais de signe oppose
	return -Input.get_accelerometer()

func _build_start_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var b := Button.new()
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.text = "CASABLANCA PILOTE  v%s\n\nTouche l'écran pour démarrer\n\nTiens le téléphone à l'horizontale :\nil sert de manche." % VERSION
	b.add_theme_font_size_override("font_size", 34)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.15, 0.92)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(_on_start)
	layer.add_child(b)
	start_overlay = b

func _on_start() -> void:
	if started:
		return
	started = true
	start_overlay.visible = false
	sound.start()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__askMotion && window.__askMotion()", true)
	# Sur telephone, le telephone lui-meme sert de manche (gyro actif par defaut)
	if DisplayServer.is_touchscreen_available():
		gyro_mode = 0
		_toggle_gyro()
		_show_msg("Le téléphone est ton manche! Tiens-le dans ta position normale... calibrage.", true)

func _restart() -> void:
	plane.reset_on_runway()
	_end_welcome()
	if gyro_mode > 0:
		gyro_calib = 0.6
		_show_msg("Calibrage du téléphone : tiens-le dans ta position normale.", true)

func _toggle_gyro() -> void:
	gyro_mode = (gyro_mode + 1) % 3
	btn_gyro.text = ["Gyro: non", "Gyro: oui", "Gyro: inversé"][gyro_mode]
	gyro_wait = 0
	if gyro_mode > 0:
		gyro_calib = 0.6
		_show_msg("Garde le téléphone dans ta position normale : calibrage...", true)

func _show_msg(t: String, good: bool) -> void:
	lbl_msg.text = t
	lbl_msg.add_theme_color_override("font_color", Color(0.7, 1, 0.7) if good else Color(1, 0.5, 0.4))
	msg_timer = 5.0

# ---------------------------------------------------------------- Boucle
func _process(delta: float) -> void:
	# Commandes : clavier + tactile + gyro
	var pitch := 0.0
	var roll := 0.0
	var yaw := 0.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pitch += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pitch -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): roll += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): roll -= 1.0
	if Input.is_key_pressed(KEY_E): yaw += 1.0
	if Input.is_key_pressed(KEY_Q): yaw -= 1.0
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_EQUAL):
		lever.set_lever(clamp(lever.value.y + delta * 0.5, 0.0, 1.0))
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_MINUS):
		lever.set_lever(clamp(lever.value.y - delta * 0.5, 0.0, 1.0))
	# Zone morte au centre du manche : les petits mouvements ne comptent pas
	var sv: Vector2 = stick.value
	if sv.length() < 0.15:
		sv = Vector2.ZERO
	else:
		sv = sv.normalized() * (sv.length() - 0.15) / 0.85
	pitch += sv.y
	roll += sv.x
	if gyro_mode > 0:
		var tilt := _read_tilt()
		if gyro_calib > 0.0:
			gyro_calib -= delta
			gyro_base = tilt
			if gyro_calib <= 0.0:
				if tilt.length() < 0.5:
					gyro_calib = 0.5  # pas encore de donnees du capteur : on reessaie
					gyro_wait += 1
					if gyro_wait > 8:
						gyro_calib = 0.0
						gyro_mode = 0
						btn_gyro.text = "Gyro: non"
						_show_msg("Aucun capteur de mouvement détecté : utilise le manche à l'écran.", false)
				else:
					_show_msg("Gyro prêt! Penche le téléphone pour piloter.", true)
		else:
			var d := tilt - gyro_base
			var sgn := 1.0 if gyro_mode == 1 else -1.0
			var gr: float = clamp(-d.x / GYRO_SENS, -1.0, 1.0) * sgn
			var gp: float = clamp(-d.y / GYRO_SENS, -1.0, 1.0) * sgn
			if abs(gr) > 0.06: roll += gr
			if abs(gp) > 0.06: pitch += gp
	plane.in_pitch = clamp(pitch, -1.0, 1.0)
	plane.in_roll = clamp(roll, -1.0, 1.0)
	plane.in_yaw = clamp(yaw, -1.0, 1.0)
	plane.throttle = lever.value.y

	_update_welcome(delta)

	# Turbulence des orages
	var turb := 0.0
	for s in storms:
		turb = max(turb, s.turbulence_at(plane.global_position))
	plane.turbulence = turb

	# Camera de poursuite (suit l'avion en douceur)
	var target := plane.global_transform * Vector3(0, 5.0, 24.0)
	if target.y < 1.5:
		target.y = 1.5
	chase_cam.global_position = chase_cam.global_position.lerp(target, clamp(delta * 4.0, 0.0, 1.0))
	if chase_cam.global_position.distance_to(plane.global_position) > 200.0:
		chase_cam.global_position = target
	chase_cam.look_at(plane.global_transform * Vector3(0, 2.0, -4.0), Vector3.UP)

	# Instruments
	var kt: float = plane.speed * 1.944
	var ft: float = plane.position.y * 3.281
	var fpm: float = plane.vs * 196.85
	lbl_info.text = "VITESSE  %3d kt\nALTITUDE %5d ft\nVARIO    %+5d ft/min\nCAP      %03d\nGAZ      %3d %%\nMANCHE   %s" % [int(kt), int(ft), int(round(fpm / 10.0) * 10), int(plane.heading_deg()), int(plane.throttle * 100), _stick_text()]

	var warn := ""
	if plane.crashed_timer > 0.0:
		warn = ""
	elif not plane.on_ground and plane.speed < plane.STALL * 1.08:
		warn = "DÉCROCHAGE!"
	elif turb > 0.15:
		warn = "TURBULENCE"
	elif not plane.on_ground and plane.position.y < 150.0 and plane.vs < -6.0:
		warn = "SINK RATE! PULL UP!"
	lbl_warn.text = warn
	sound.throttle = 0.0 if plane.crashed_timer > 0.0 else plane.throttle
	sound.speed = 0.0 if plane.crashed_timer > 0.0 else plane.speed
	sound.turb = turb
	sound.stall = warn.begins_with("DÉCROCHAGE")

	lbl_diag.text = "v%s   capteur : %s   son : %s" % [VERSION, _sensor_text(), "oui" if sound.started and sound.enabled else "non"]

	msg_timer -= delta
	if msg_timer <= 0.0:
		lbl_msg.text = ""

# ---------------------------------------------------------------- Accueil avec les fleurs
func _update_welcome(_delta: float) -> void:
	if plane.crashed_timer > 0.0:
		has_flown = false
		_end_welcome()
		return
	if not plane.on_ground:
		has_flown = true
		if welcome_state != 0:
			_end_welcome()
		return
	# Apres un vol, quand l'avion est arrete au sol : il arrive avec les fleurs
	if welcome_state == 0 and has_flown and plane.speed < 2.0:
		has_flown = false
		welcome_state = 1
		var tr: Transform3D = plane.global_transform
		var flat := Transform3D(Basis(Vector3.UP, tr.basis.get_euler().y), Vector3(tr.origin.x, 0.0, tr.origin.z))
		accueil.start_welcome(flat * Vector3(-14.0, 0, -24.0), flat * Vector3(-3.0, 0, -9.0), flat * Vector3(-0.4, 0, -3.1))
		_show_msg("Quelqu'un t'attend avec des fleurs!", true)
		welcome_cam.make_current()
	if welcome_state > 0 and welcome_cam.current:
		var tr2: Transform3D = plane.global_transform
		var flat2 := Transform3D(Basis(Vector3.UP, tr2.basis.get_euler().y), tr2.origin)
		var cam_pos := flat2 * Vector3(-9.9, 2.0, -2.5)
		var look := flat2 * Vector3(-1.9, 1.7, -6.2)
		welcome_cam.global_position = welcome_cam.global_position.lerp(cam_pos, 0.05) if welcome_cam.global_position.distance_to(cam_pos) < 30.0 else cam_pos
		welcome_cam.look_at(look, Vector3.UP)

func _on_welcome_arrived() -> void:
	welcome_state = 2
	plane.pilot.react(1.0)
	_show_msg("Mabrouk commandant! Bienvenue à Casablanca!", true)

func _end_welcome() -> void:
	welcome_state = 0
	accueil.hide_welcome()
	if welcome_cam.current:
		_set_cam(cam_idx)

func _sensor_text() -> String:
	if OS.has_feature("web"):
		var n := int(JavaScriptBridge.eval("window.__gyro ? window.__gyro.n : 0", true))
		return "aucune donnée" if n == 0 else "%d mesures" % n
	var a := Input.get_accelerometer()
	return "aucune donnée" if a.length() < 0.1 else "ok"

func _stick_text() -> String:
	var r: float = plane.in_roll
	var p: float = plane.in_pitch
	if abs(r) < 0.02 and abs(p) < 0.02:
		return "centre"
	var t := ""
	if abs(p) >= 0.02:
		t += ("tire " if p > 0 else "pousse ") + str(int(abs(p) * 100)) + "%  "
	if abs(r) >= 0.02:
		t += ("droite " if r > 0 else "gauche ") + str(int(abs(r) * 100)) + "%"
	return t.strip_edges()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_C:
			_set_cam((cam_idx + 1) % cams.size())
		elif ev.keycode == KEY_R:
			_restart()
