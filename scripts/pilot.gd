extends Node3D
## Le pilote : manteau jaune fluo, chandail rouge, et sa vraie photo comme visage.
## Garde les memes fonctions : set_controls() et react().

const VisageScript := preload("res://scripts/visage.gd")
const FACE := preload("res://personnages/visage_pilote.png")

var head: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var yoke: Node3D
var mood := 0.0          # > 0 content, < 0 stresse
var mouth: MeshInstance3D
var t := 0.0

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m

func _part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _ready() -> void:
	var skin := _mat(Color(0.72, 0.55, 0.42))
	var jacket := _mat(Color(0.85, 0.95, 0.05))      # manteau jaune fluo
	var sweater := _mat(Color(0.55, 0.06, 0.1))      # chandail rouge
	var pants := _mat(Color(0.06, 0.06, 0.07))       # pantalon noir
	var silver := _mat(Color(0.82, 0.84, 0.86))      # bandes reflechissantes
	var dark := _mat(Color(0.08, 0.08, 0.1))

	# Siege
	var seat := BoxMesh.new(); seat.size = Vector3(0.6, 0.12, 0.6)
	_part(seat, dark, Vector3(0, -0.1, 0.05))
	var back := BoxMesh.new(); back.size = Vector3(0.6, 0.9, 0.12)
	_part(back, dark, Vector3(0, 0.35, 0.36))

	# Corps : manteau haute visibilite ouvert sur le chandail rouge
	var torso := CapsuleMesh.new(); torso.radius = 0.21; torso.height = 0.75
	_part(torso, jacket, Vector3(0, 0.38, 0.15))
	var front := BoxMesh.new(); front.size = Vector3(0.16, 0.52, 0.04)
	_part(front, sweater, Vector3(0, 0.42, -0.05))
	var collar := TorusMesh.new(); collar.inner_radius = 0.07; collar.outer_radius = 0.12
	_part(collar, sweater, Vector3(0, 0.7, 0.13))
	for y in [0.22, 0.34]:
		var band := CylinderMesh.new(); band.top_radius = 0.215; band.bottom_radius = 0.215; band.height = 0.035
		_part(band, silver, Vector3(0, y, 0.15))

	# Jambes assises
	var thigh := CapsuleMesh.new(); thigh.radius = 0.09; thigh.height = 0.5
	var lt := _part(thigh, pants, Vector3(-0.11, 0.0, -0.12)); lt.rotation_degrees.x = 90
	var rt := _part(thigh, pants, Vector3(0.11, 0.0, -0.12)); rt.rotation_degrees.x = 90
	var shin := CapsuleMesh.new(); shin.radius = 0.08; shin.height = 0.5
	_part(shin, pants, Vector3(-0.11, -0.25, -0.38))
	_part(shin, pants, Vector3(0.11, -0.25, -0.38))

	# Tete avec la vraie photo du visage
	head = Node3D.new(); head.position = Vector3(0, 0.9, 0.12); add_child(head)
	var face := VisageScript.make_head(FACE, 0.13, 0.31, Color(0.72, 0.55, 0.42), Color(0.08, 0.07, 0.07))
	head.add_child(face)
	# Bouche invisible (garde pour les reactions)
	var m := BoxMesh.new(); m.size = Vector3(0.07, 0.015, 0.01)
	mouth = _part(m, _mat(Color(0.5, 0.15, 0.15)), Vector3(0, -0.05, -0.125), head)
	mouth.visible = false
	# Casque d'ecoute
	var band := BoxMesh.new(); band.size = Vector3(0.3, 0.025, 0.04)
	_part(band, dark, Vector3(0, 0.15, 0.03), head)
	var mic := BoxMesh.new(); mic.size = Vector3(0.012, 0.012, 0.12)
	var mi := _part(mic, dark, Vector3(-0.12, -0.06, -0.07), head)
	mi.rotation_degrees.y = -25
	var cup := CylinderMesh.new(); cup.top_radius = 0.05; cup.bottom_radius = 0.05; cup.height = 0.05
	for x in [-0.135, 0.135]:
		var c := _part(cup, dark, Vector3(x, 0.0, 0.02), head); c.rotation_degrees.z = 90

	var shirt := jacket
	# Bras (pivot a l'epaule)
	shoulder_l = _arm(Vector3(-0.24, 0.62, 0.15), shirt, skin)
	shoulder_r = _arm(Vector3(0.24, 0.62, 0.15), shirt, skin)

	# Manche (yoke)
	yoke = Node3D.new(); yoke.position = Vector3(0, 0.45, -0.55); add_child(yoke)
	var col := CylinderMesh.new(); col.top_radius = 0.03; col.bottom_radius = 0.03; col.height = 0.4
	var ci := _part(col, dark, Vector3(0, 0, 0.2), yoke); ci.rotation_degrees.x = 90
	var bar := BoxMesh.new(); bar.size = Vector3(0.36, 0.05, 0.05)
	_part(bar, dark, Vector3.ZERO, yoke)
	var horn := BoxMesh.new(); horn.size = Vector3(0.05, 0.16, 0.05)
	_part(horn, dark, Vector3(-0.17, 0.06, 0), yoke)
	_part(horn, dark, Vector3(0.17, 0.06, 0), yoke)

func _arm(pos: Vector3, sleeve: Material, skin: Material) -> Node3D:
	var s := Node3D.new(); s.position = pos; add_child(s)
	var upper := CapsuleMesh.new(); upper.radius = 0.06; upper.height = 0.4
	var u := _part(upper, sleeve, Vector3(0, -0.05, -0.15), s); u.rotation_degrees.x = 65
	var fore := CapsuleMesh.new(); fore.radius = 0.05; fore.height = 0.4
	var f := _part(fore, sleeve, Vector3(0, -0.12, -0.45), s); f.rotation_degrees.x = 95
	var hand := SphereMesh.new(); hand.radius = 0.05; hand.height = 0.1
	_part(hand, skin, Vector3(0, -0.14, -0.64), s)
	return s

## Appele a chaque image par l'avion.
func set_controls(pitch: float, roll: float, turb: float, delta: float) -> void:
	t += delta
	# Le manche suit les commandes
	yoke.position.z = -0.55 + pitch * 0.08
	yoke.rotation.z = -roll * 0.6
	# Les bras suivent le manche
	shoulder_l.rotation.x = -pitch * 0.2
	shoulder_r.rotation.x = -pitch * 0.2
	shoulder_l.rotation.z = -roll * 0.25
	shoulder_r.rotation.z = -roll * 0.25
	shoulder_l.position.y = 0.62 + roll * 0.05
	shoulder_r.position.y = 0.62 - roll * 0.05
	# La tete regarde dans le virage, et bouge dans la turbulence
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * turb * 0.06
	head.rotation = Vector3(0.05 * sin(t * 0.7) + shake.x, -roll * 0.4 + 0.05 * sin(t * 0.3), shake.y)
	# Expression : sourire ou bouche ouverte
	if turb > 0.2:
		mood = -1.0
	mood = move_toward(mood, 0.0, delta * 0.3)
	if mood > 0.3:
		mouth.scale = Vector3(1.4, 1.0, 1.0)
		mouth.position.y = -0.045
	elif mood < -0.3:
		mouth.scale = Vector3(0.7, 3.5, 1.0)
		mouth.position.y = -0.055
	else:
		mouth.scale = Vector3.ONE
		mouth.position.y = -0.05

## Reaction : +1 content (bel atterrissage), -1 stresse
func react(value: float) -> void:
	mood = value
