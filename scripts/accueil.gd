extends Node3D
## Le monsieur qui accueille le commandant avec des fleurs apres l'atterrissage.
## Il apparait a cote de l'avion arrete, marche jusqu'au cockpit et leve le bouquet.
## L'avant du personnage regarde vers -Z.

signal arrived

const VisageScript := preload("res://scripts/visage.gd")
const FACE := preload("res://personnages/visage_accueil.png")

const WALK_SPEED := 1.4

var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var head: Node3D
var walking := false
var target := Vector3.ZERO
var look_point := Vector3.ZERO
var t := 0.0
var done := false

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m

func _part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _ready() -> void:
	var skin := _mat(Color(0.68, 0.5, 0.38))
	var jacket := _mat(Color(0.1, 0.12, 0.2))       # veste foncee
	var shirt := _mat(Color(0.2, 0.22, 0.3))
	var scarf := _mat(Color(0.45, 0.1, 0.14))       # foulard bordeaux
	var pants := _mat(Color(0.14, 0.14, 0.16))
	var shoes := _mat(Color(0.05, 0.04, 0.04))

	# Jambes (pivot a la hanche)
	leg_l = _leg(Vector3(-0.1, 0.92, 0), pants, shoes)
	leg_r = _leg(Vector3(0.1, 0.92, 0), pants, shoes)

	# Corps
	var torso := CapsuleMesh.new(); torso.radius = 0.2; torso.height = 0.72
	_part(torso, jacket, Vector3(0, 1.22, 0))
	var chest := BoxMesh.new(); chest.size = Vector3(0.12, 0.4, 0.03)
	_part(chest, shirt, Vector3(0, 1.3, -0.19))
	var sc := TorusMesh.new(); sc.inner_radius = 0.07; sc.outer_radius = 0.14
	_part(sc, scarf, Vector3(0, 1.53, 0))
	var tail := BoxMesh.new(); tail.size = Vector3(0.09, 0.3, 0.03)
	_part(tail, scarf, Vector3(0.07, 1.36, -0.2))

	# Tete avec la vraie photo du visage
	head = Node3D.new(); head.position = Vector3(0, 1.72, 0); add_child(head)
	head.add_child(VisageScript.make_head(FACE, 0.12, 0.29, Color(0.68, 0.5, 0.38), Color(0.22, 0.21, 0.2)))

	# Bras
	arm_l = _arm(Vector3(-0.25, 1.48, 0), jacket, skin)
	arm_r = _arm(Vector3(0.25, 1.48, 0), jacket, skin)

	# Bouquet de fleurs dans la main droite
	var bouquet := Node3D.new()
	bouquet.position = Vector3(0, -0.62, -0.05)
	arm_r.add_child(bouquet)
	var wrap := CylinderMesh.new(); wrap.top_radius = 0.13; wrap.bottom_radius = 0.02; wrap.height = 0.32
	_part(wrap, _mat(Color(0.95, 0.93, 0.85)), Vector3(0, 0.12, 0), bouquet)
	var ribbon := TorusMesh.new(); ribbon.inner_radius = 0.035; ribbon.outer_radius = 0.05
	_part(ribbon, _mat(Color(0.85, 0.1, 0.3)), Vector3(0, 0.02, 0), bouquet)
	var cols := [Color(0.9, 0.1, 0.15), Color(1.0, 0.55, 0.7), Color(1.0, 0.85, 0.2), Color(0.98, 0.98, 0.98), Color(0.75, 0.2, 0.55)]
	var flower := SphereMesh.new(); flower.radius = 0.055; flower.height = 0.1
	var leaf := SphereMesh.new(); leaf.radius = 0.04; leaf.height = 0.08
	var green := _mat(Color(0.15, 0.5, 0.18))
	var i := 0
	for ring in [[0.0, 1], [0.07, 6], [0.12, 9]]:
		for k in ring[1]:
			var a: float = TAU * k / ring[1] + ring[0] * 3.0
			var r: float = ring[0]
			var pos := Vector3(cos(a) * r, 0.31 - r * 0.6, sin(a) * r)
			_part(flower, _mat(cols[i % cols.size()]), pos, bouquet)
			if ring[1] == 9 and k % 2 == 0:
				_part(leaf, green, pos * 1.25 + Vector3(0, -0.05, 0), bouquet)
			i += 1
	visible = false

func _leg(pos: Vector3, pants: Material, shoes: Material) -> Node3D:
	var hip := Node3D.new(); hip.position = pos; add_child(hip)
	var leg := CapsuleMesh.new(); leg.radius = 0.085; leg.height = 0.9
	_part(leg, pants, Vector3(0, -0.45, 0), hip)
	var shoe := BoxMesh.new(); shoe.size = Vector3(0.11, 0.08, 0.26)
	_part(shoe, shoes, Vector3(0, -0.88, -0.05), hip)
	return hip

func _arm(pos: Vector3, sleeve: Material, skin: Material) -> Node3D:
	var s := Node3D.new(); s.position = pos; add_child(s)
	var arm := CapsuleMesh.new(); arm.radius = 0.06; arm.height = 0.6
	_part(arm, sleeve, Vector3(0, -0.3, 0), s)
	var hand := SphereMesh.new(); hand.radius = 0.05; hand.height = 0.1
	_part(hand, skin, Vector3(0, -0.62, 0), s)
	return s

## Fait apparaitre le personnage en `from`, il marche jusqu'a `to` puis regarde `look`.
func start_welcome(from: Vector3, to: Vector3, look: Vector3) -> void:
	global_position = from
	target = to
	look_point = look
	walking = true
	done = false
	visible = true
	t = 0.0

func hide_welcome() -> void:
	visible = false
	walking = false
	done = false

func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	if walking:
		var to := target - global_position
		to.y = 0.0
		var d := to.length()
		if d < 0.1:
			walking = false
			done = true
			arrived.emit()
		else:
			global_position += to / d * min(WALK_SPEED * delta, d)
			_face(target)
		var sw := sin(t * 6.0) * 0.45
		leg_l.rotation.x = sw
		leg_r.rotation.x = -sw
		arm_l.rotation.x = -sw * 0.6
		arm_r.rotation.x = 0.5           # tient le bouquet devant lui
		arm_r.rotation.z = 0.0
		head.rotation.x = 0.0
		head.rotation.y = 0.0
	else:
		_face(look_point)
		leg_l.rotation.x = move_toward(leg_l.rotation.x, 0.0, delta * 3.0)
		leg_r.rotation.x = move_toward(leg_r.rotation.x, 0.0, delta * 3.0)
		arm_l.rotation.x = 0.4 + sin(t * 4.0) * 0.5   # fait signe de la main
		arm_l.rotation.z = -0.9
		# Leve le bouquet vers le cockpit
		arm_r.rotation.x = move_toward(arm_r.rotation.x, 1.8, delta * 3.0)
		head.rotation.x = 0.2    # regarde vers le haut, vers le pilote
		head.rotation.y = move_toward(head.rotation.y, -0.55, delta * 1.5)

func _face(p: Vector3) -> void:
	var dir := p - global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)
