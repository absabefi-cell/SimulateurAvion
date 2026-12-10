extends Node3D
## Avion bimoteur simple (style King Air) avec un modele de vol arcade.
## L'avant de l'avion pointe vers -Z.

signal message(text: String, good: bool)

const PilotScript := preload("res://scripts/pilot.gd")

const STALL := 38.0        # m/s (environ 74 kt)
const ROTATE := 36.0       # m/s
const MAX_THRUST := 4.2    # m/s2
const DRAG := 0.0003
const START := Vector3(0, 0, 1380)

var speed := 0.0
var throttle := 0.0
var in_pitch := 0.0   # +1 = cabrer (nez en haut)
var in_roll := 0.0    # +1 = droite
var in_yaw := 0.0     # +1 = droite
var turbulence := 0.0
var on_ground := true
var vs := 0.0
var crashed_timer := 0.0
var pilot: Node3D
var props: Array[Node3D] = []
var body: Node3D

func _mat(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = 0.5
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _part(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent else body).add_child(mi)
	return mi

func _ready() -> void:
	body = Node3D.new()
	body.position.y = 1.6
	add_child(body)
	var white := _mat(Color(0.95, 0.96, 0.98))
	var red := _mat(Color(0.75, 0.1, 0.12))
	var dark := _mat(Color(0.15, 0.15, 0.17))
	var glass := _mat(Color(0.6, 0.8, 0.95), 0.25)

	# Fuselage
	var fus := CylinderMesh.new(); fus.top_radius = 0.95; fus.bottom_radius = 0.95; fus.height = 8.5
	fus.radial_segments = 20
	_part(fus, white, Vector3(0, 0, 1.6), Vector3(90, 0, 0))
	var tailcone := CylinderMesh.new(); tailcone.top_radius = 0.95; tailcone.bottom_radius = 0.25; tailcone.height = 3.5
	_part(tailcone, white, Vector3(0, 0.25, 7.6), Vector3(90, 0, 0))
	# Bande rouge
	var stripe := CylinderMesh.new(); stripe.top_radius = 0.97; stripe.bottom_radius = 0.97; stripe.height = 8.4
	var s := _part(stripe, red, Vector3(0, -0.05, 1.6), Vector3(90, 0, 0)); s.scale = Vector3(1, 1, 0.25)
	# Cockpit vitre (on voit le pilote dedans)
	var canopy := SphereMesh.new(); canopy.radius = 1.0; canopy.height = 2.0
	_part(canopy, glass, Vector3(0, 0.1, -3.4), Vector3.ZERO).scale = Vector3(0.95, 0.95, 1.9)
	var nose := SphereMesh.new(); nose.radius = 0.6; nose.height = 1.2
	_part(nose, white, Vector3(0, -0.25, -5.8)).scale = Vector3(1, 0.9, 1.4)
	# Plancher du cockpit
	var floor_m := BoxMesh.new(); floor_m.size = Vector3(1.6, 0.08, 3.4)
	_part(floor_m, dark, Vector3(0, -0.55, -3.3))
	# Tableau de bord
	var panel := BoxMesh.new(); panel.size = Vector3(1.6, 0.45, 0.25)
	_part(panel, dark, Vector3(0, -0.1, -4.75))

	# Ailes
	var wing := BoxMesh.new(); wing.size = Vector3(16.0, 0.22, 2.2)
	_part(wing, white, Vector3(0, -0.45, -0.3))
	var tip := BoxMesh.new(); tip.size = Vector3(0.3, 0.24, 1.2)
	_part(tip, red, Vector3(-8.0, -0.45, -0.3))
	_part(tip, red, Vector3(8.0, -0.45, -0.3))
	# Moteurs + helices
	for x in [-3.0, 3.0]:
		var nac := CylinderMesh.new(); nac.top_radius = 0.38; nac.bottom_radius = 0.45; nac.height = 3.0
		_part(nac, white, Vector3(x, -0.35, -1.2), Vector3(90, 0, 0))
		var spin := SphereMesh.new(); spin.radius = 0.25; spin.height = 0.5
		_part(spin, red, Vector3(x, -0.35, -2.75))
		var hub := Node3D.new(); hub.position = Vector3(x, -0.35, -2.8); body.add_child(hub)
		for a in 2:
			var blade := BoxMesh.new(); blade.size = Vector3(0.14, 2.3, 0.04)
			_part(blade, dark, Vector3.ZERO, Vector3(0, 0, a * 90.0), hub)
		props.append(hub)
	# Empennage
	var htail := BoxMesh.new(); htail.size = Vector3(5.5, 0.15, 1.3)
	_part(htail, white, Vector3(0, 2.3, 8.6))
	var vtail := BoxMesh.new(); vtail.size = Vector3(0.18, 2.4, 1.8)
	_part(vtail, red, Vector3(0, 1.2, 8.4), Vector3(-15, 0, 0))
	# Train d'atterrissage
	var wheel := CylinderMesh.new(); wheel.top_radius = 0.32; wheel.bottom_radius = 0.32; wheel.height = 0.22
	var strut := BoxMesh.new(); strut.size = Vector3(0.1, 0.9, 0.1)
	for g in [Vector3(-3.0, -1.28, -0.6), Vector3(3.0, -1.28, -0.6), Vector3(0, -1.28, -4.6)]:
		_part(wheel, dark, g, Vector3(0, 0, 90))
		_part(strut, dark, g + Vector3(0, 0.45, 0))

	# Le pilote (mannequin) dans le siege de gauche
	pilot = PilotScript.new()
	pilot.position = Vector3(-0.4, -0.3, -3.1)
	body.add_child(pilot)

func reset_on_runway() -> void:
	transform = Transform3D.IDENTITY
	position = START
	speed = 0.0
	throttle = 0.0
	vs = 0.0
	on_ground = true
	crashed_timer = 0.0
	visible = true

func _physics_process(delta: float) -> void:
	if crashed_timer > 0.0:
		crashed_timer -= delta
		if crashed_timer <= 0.0:
			reset_on_runway()
			message.emit("Nouvel essai. Plein gaz pour decoller!", true)
		return

	var authority: float = clamp(speed / 50.0, 0.0, 1.0)
	var e := transform.basis.get_euler()

	if on_ground:
		# Roulage : on dirige avec le manche ou le palonnier
		var steer := in_roll + in_yaw
		rotate_y(-steer * 0.5 * delta * clamp(speed / 8.0, 0.0, 1.0))
		e = transform.basis.get_euler()
		var p: float = max(e.x, 0.0)
		if speed > ROTATE and in_pitch > 0.0:
			p += in_pitch * 0.25 * delta
		else:
			p = move_toward(p, 0.0, delta * 0.2)
		transform.basis = Basis.from_euler(Vector3(min(p, 0.35), e.y, 0.0))
	else:
		rotate_object_local(Vector3.RIGHT, in_pitch * 0.55 * delta * authority)
		rotate_object_local(Vector3.FORWARD, in_roll * 1.4 * delta * authority)
		rotate_object_local(Vector3.UP, -in_yaw * 0.35 * delta * authority)
		e = transform.basis.get_euler()
		# L'inclinaison fait tourner l'avion
		rotate(Vector3.UP, sin(e.z) * 0.6 * delta * authority)
		# Stabilite : revient doucement a plat si on lache le manche
		if abs(in_roll) < 0.05:
			rotate_object_local(Vector3.FORWARD, e.z * 0.5 * delta)
		# Turbulence
		if turbulence > 0.0:
			rotate_object_local(Vector3.RIGHT, randf_range(-1, 1) * turbulence * 0.6 * delta)
			rotate_object_local(Vector3.FORWARD, randf_range(-1, 1) * turbulence * 1.2 * delta)
		transform.basis = transform.basis.orthonormalized()

	# Vitesse
	var fwd := -transform.basis.z
	var friction := 0.0
	if on_ground:
		friction = 0.3 + (1.5 if throttle < 0.05 and speed > 0.0 else 0.0)
	speed += (throttle * MAX_THRUST - DRAG * speed * speed - friction - 9.8 * fwd.y) * delta
	speed = clamp(speed, 0.0, 160.0)

	var vel := fwd * speed
	if not on_ground:
		var lift_ratio: float = clamp(speed / STALL, 0.0, 1.0)
		vel.y -= (1.0 - lift_ratio) * 25.0
		vel.y += randf_range(-1, 1) * turbulence * 10.0
	var prev_y := position.y
	position += vel * delta
	vs = (position.y - prev_y) / delta

	if position.y <= 0.0:
		position.y = 0.0
		if not on_ground:
			_touchdown(e)
	elif on_ground and position.y > 0.3:
		on_ground = false
		message.emit("Décollage!", true)

	# Helices
	for h in props:
		h.rotate_z((4.0 + throttle * 40.0) * delta)
	pilot.set_controls(in_pitch, in_roll, turbulence, delta)

func _touchdown(e: Vector3) -> void:
	var fpm := -vs * 196.85
	if fpm > 1200.0 or abs(e.z) > 0.35 or e.x < -0.2:
		crashed_timer = 3.0
		visible = false
		pilot.react(-1.0)
		message.emit("CRASH! (%d ft/min)" % int(fpm), false)
		return
	on_ground = true
	var off_runway: bool = abs(position.x) > 25.0 or abs(position.z) > 1500.0
	var txt := ""
	if fpm < 200.0:
		txt = "Atterrissage parfait, du beurre! (%d ft/min)" % int(fpm)
		pilot.react(1.0)
	elif fpm < 500.0:
		txt = "Bel atterrissage (%d ft/min)" % int(fpm)
		pilot.react(0.6)
	else:
		txt = "Atterrissage dur! (%d ft/min)" % int(fpm)
		pilot.react(-0.6)
	if off_runway:
		txt += "  Hors piste!"
	message.emit(txt, not off_runway)

func heading_deg() -> float:
	return fposmod(-rad_to_deg(transform.basis.get_euler().y), 360.0)
