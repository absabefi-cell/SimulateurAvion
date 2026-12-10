extends Control
## Ecran radar meteo du cockpit (secteur de 120 degres vers l'avant).
## Toucher l'ecran change la portee : 10, 20, 40 NM.

var plane: Node3D
var storms: Array = []
var ranges := [10.0, 20.0, 40.0]
var range_idx := 1

const C_GREEN := Color(0.1, 0.85, 0.2, 0.85)
const C_YELLOW := Color(1.0, 0.9, 0.1, 0.9)
const C_RED := Color(1.0, 0.15, 0.1, 0.95)
const C_MAGENTA := Color(1.0, 0.1, 0.9, 1.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func _gui_input(ev: InputEvent) -> void:
	# Un seul declenchement par toucher (on ignore la souris imitee)
	var tap: bool = (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed and ev.device != InputEvent.DEVICE_ID_EMULATION)
	if tap:
		range_idx = (range_idx + 1) % ranges.size()
		accept_event()

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.03, 0.05, 0.92))
	var origin := Vector2(sz.x * 0.5, sz.y - 12.0)
	var R: float = min(sz.y - 24.0, sz.x * 0.5 / sin(deg_to_rad(60.0)))
	var range_m: float = ranges[range_idx] * 1852.0
	var px_per_m := R / range_m

	if plane:
		var yaw_only := Basis.from_euler(Vector3(0, plane.global_transform.basis.get_euler().y, 0))
		for s in storms:
			var rel: Vector3 = s.global_position - plane.global_position
			var local := yaw_only.inverse() * rel
			var p := Vector2(local.x, local.z) * px_per_m  # z positif = derriere
			var c := origin + p
			var r: float = s.radius * px_per_m
			var it: float = s.intensity
			draw_circle(c, r, C_GREEN)
			draw_circle(c, r * 0.72, C_YELLOW)
			if it > 0.45:
				draw_circle(c, r * 0.48, C_RED)
			if it > 0.75:
				draw_circle(c, r * 0.22, C_MAGENTA)

	# Masque : tout ce qui est hors du secteur avant est noirci
	var bg := Color(0.02, 0.03, 0.05, 1.0)
	# Partie basse sous l'origine
	draw_rect(Rect2(Vector2(0, origin.y), Vector2(sz.x, sz.y)), bg)
	# Cotes gauche et droit du secteur
	var a := deg_to_rad(60.0)
	var far := 3.0 * R
	draw_colored_polygon(PackedVector2Array([origin, origin + Vector2(-sin(a), -cos(a)) * far, Vector2(-far, origin.y)]), bg)
	draw_colored_polygon(PackedVector2Array([origin, origin + Vector2(sin(a), -cos(a)) * far, Vector2(far, origin.y)]), bg)
	# Au-dela de la portee
	var outer := PackedVector2Array()
	for i in range(0, 61):
		var ang := deg_to_rad(-60.0 + i * 2.0)
		outer.append(origin + Vector2(sin(ang), -cos(ang)) * R)
	var top_band := PackedVector2Array([Vector2(-far, -far)])
	top_band.append_array(outer)
	top_band.append(Vector2(far, -far))
	draw_colored_polygon(top_band, bg)

	# Anneaux de distance
	var ring_c := Color(0.4, 0.8, 1.0, 0.6)
	for k in [1.0 / 3.0, 2.0 / 3.0, 1.0]:
		draw_arc(origin, R * k, deg_to_rad(-150.0), deg_to_rad(-30.0), 40, ring_c, 1.5, true)
	draw_line(origin, origin + Vector2(-sin(a), -cos(a)) * R, ring_c, 1.5, true)
	draw_line(origin, origin + Vector2(sin(a), -cos(a)) * R, ring_c, 1.5, true)
	draw_line(origin, origin + Vector2(0, -R), Color(ring_c, 0.3), 1.0, true)
	# Avion
	draw_colored_polygon(PackedVector2Array([origin + Vector2(0, -9), origin + Vector2(-6, 4), origin + Vector2(6, 4)]), Color.WHITE)
	# Textes
	var f := get_theme_default_font()
	draw_string(f, Vector2(8, 20), "WX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.4, 1, 0.5))
	draw_string(f, Vector2(sz.x - 70, 20), "%d NM" % int(ranges[range_idx]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.4, 0.8, 1))
	draw_string(f, origin + Vector2(R * 0.66 * 0.87 + 4, -R * 0.66 * 0.5), "%d" % int(ranges[range_idx] * 2.0 / 3.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ring_c)
