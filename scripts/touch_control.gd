extends Control
## Commande tactile multi-doigts.
## mode "stick" : manche (revient au centre). mode "lever" : manette des gaz (reste en place).

@export var mode := "stick"
var value := Vector2.ZERO
var touch_index := -1
var using_touch := false
var label := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		using_touch = true
		if ev.pressed and touch_index == -1:
			touch_index = ev.index
			_update(ev.position)
		elif not ev.pressed and ev.index == touch_index:
			touch_index = -1
			_release()
		accept_event()
	elif ev is InputEventScreenDrag:
		if ev.index == touch_index:
			_update(ev.position)
		accept_event()
	elif not using_touch:
		if ev is InputEventMouseButton:
			if ev.pressed:
				touch_index = 99
				_update(ev.position)
			else:
				touch_index = -1
				_release()
			accept_event()
		elif ev is InputEventMouseMotion and touch_index == 99:
			_update(ev.position)
			accept_event()

func _update(pos: Vector2) -> void:
	if mode == "stick":
		var c := size * 0.5
		var r: float = min(size.x, size.y) * 0.5
		value = ((pos - c) / r).limit_length(1.0)
	else:
		value.y = clamp(1.0 - pos.y / size.y, 0.0, 1.0)
	queue_redraw()

func _release() -> void:
	if mode == "stick":
		value = Vector2.ZERO
	queue_redraw()

func set_lever(v: float) -> void:
	value.y = v
	queue_redraw()

func _draw() -> void:
	if mode == "stick":
		var c := size * 0.5
		var r: float = min(size.x, size.y) * 0.5
		draw_circle(c, r, Color(1, 1, 1, 0.12))
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.5), 2.0, true)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(1, 1, 1, 0.2), 1.0)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(1, 1, 1, 0.2), 1.0)
		draw_circle(c + value * r * 0.8, r * 0.28, Color(1, 1, 1, 0.55))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.5), false, 2.0)
		var h := size.y * value.y
		draw_rect(Rect2(Vector2(0, size.y - h), Vector2(size.x, h)), Color(0.2, 0.8, 0.3, 0.35))
		var y := size.y - h
		draw_rect(Rect2(Vector2(-6, y - 10), Vector2(size.x + 12, 20)), Color(0.95, 0.95, 0.95, 0.9))
	var f := get_theme_default_font()
	draw_string(f, Vector2(0, -8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.8))
