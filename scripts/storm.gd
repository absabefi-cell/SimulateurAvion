extends Node3D
## Un orage : colonne de nuages sombres, pluie et eclairs.

var radius := 1500.0
var intensity := 1.0     # 0.3 faible a 1.0 tres fort
var top := 9000.0
var flash := 0.0
var light: OmniLight3D
var cloud_mat: StandardMaterial3D

func setup(r: float, inten: float) -> void:
	radius = r
	intensity = inten
	top = 5000.0 + 5000.0 * inten

func _ready() -> void:
	cloud_mat = StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.78, 0.8, 0.85)
	cloud_mat.roughness = 1.0
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(0.7, 0.7, 0.9)
	cloud_mat.emission_energy_multiplier = 0.0
	var base_mat: StandardMaterial3D = cloud_mat.duplicate()
	base_mat.albedo_color = Color(0.32, 0.34, 0.4)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0; sphere.height = 2.0
	sphere.radial_segments = 14; sphere.rings = 7
	# Base sombre et large
	_puff(sphere, base_mat, Vector3(0, 1100, 0), Vector3(radius * 1.05, 450, radius))
	# Tour de nuages (cumulonimbus) en bouffees
	var n := 16
	for i in n:
		var k := randf()
		var spread := radius * 0.55 * (1.0 - k * 0.5)
		var w := radius * randf_range(0.35, 0.6) * (1.0 - k * 0.3)
		var pos := Vector3(randf_range(-spread, spread), 1300.0 + k * (top - 1800.0), randf_range(-spread, spread))
		_puff(sphere, base_mat if k < 0.2 else cloud_mat, pos, Vector3(w, w * randf_range(0.6, 0.9), w))
	# Enclume au sommet
	_puff(sphere, cloud_mat, Vector3(radius * 0.3, top, 0), Vector3(radius * 1.9, 450.0, radius * 1.5))
	# Rideau de pluie
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.45, 0.48, 0.55, 0.35)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rain := CylinderMesh.new()
	rain.top_radius = radius * 0.7; rain.bottom_radius = radius * 0.8; rain.height = 1000.0
	rain.radial_segments = 16
	var ri := MeshInstance3D.new()
	ri.mesh = rain
	ri.material_override = rain_mat
	ri.position.y = 500.0
	add_child(ri)
	# Eclairs
	light = OmniLight3D.new()
	light.omni_range = radius * 2.5
	light.light_color = Color(0.85, 0.85, 1.0)
	light.light_energy = 0.0
	light.position.y = 2500.0
	add_child(light)

func _process(delta: float) -> void:
	if randf() < delta * 0.35 * intensity:
		flash = 1.0
	flash = move_toward(flash, 0.0, delta * 4.0)
	light.light_energy = flash * 12.0
	cloud_mat.emission_energy_multiplier = flash * 1.2

func _puff(mesh: Mesh, mat: Material, pos: Vector3, sc: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = sc
	add_child(mi)

## Turbulence ressentie a une position (0 a 1)
func turbulence_at(p: Vector3) -> float:
	if p.y > top + 500.0:
		return 0.0
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return clamp(1.0 - d / radius, 0.0, 1.0) * intensity
