extends Control
## Commande tactile multi-doigts.
## mode "stick" : manche (revient au centre). mode "lever" : manette des gaz (reste en place).

@export var mode := "stick"
var value := Vector2.ZERO
var touch_index := -1
var _finger_alive := false
var label := ""

func _ready() -> void:
	# On lit les doigts nous-memes (multi-doigts), et on ignore la fausse souris creee par le toucher
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _inside(p: Vector2) -> bool:
	return is_visible_in_tree() and Rect2(Vector2.ZERO, size).grow(30.0).has_point(_local(p))

func _input(ev: InputEvent) -> void:
	var touch_device := DisplayServer.is_touchscreen_available()
	if ev is InputEventScreenTouch:
		if ev.pressed:
			# Un nouveau doigt sur la commande la reprend toujours (meme si elle etait coincee)
			if _inside(ev.position) and (touch_index == -1 or touch_index == 99 or not _finger_alive):
				touch_index = ev.index
				_finger_alive = true
				_update(_local(ev.position))
				get_viewport().set_input_as_handled()
			elif touch_index != -1 and _inside(ev.position) and ev.index != touch_index:
				# Deuxieme doigt sur la meme commande : l'ancien est probablement perdu, on prend le nouveau
				touch_index = ev.index
				_update(_local(ev.position))
				get_viewport().set_input_as_handled()
		elif ev.index == touch_index:
			touch_index = -1
			_finger_alive = false
			_release()
			get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		if ev.index == touch_index:
			_update(_local(ev.position))
			get_viewport().set_input_as_handled()
	elif touch_device:
		return  # sur telephone, on ignore toute souris (vraie ou imitee)
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if touch_index == -1 and _inside(ev.position):
				touch_index = 99
				_update(_local(ev.position))
				get_viewport().set_input_as_handled()
		elif touch_index == 99:
			touch_index = -1
			_release()
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and touch_index == 99:
		_update(_local(ev.position))

## Si l'application perd le focus, on relache tout
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_index = -1
		_release()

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

func _process(_d: float) -> void:
	# Securite : un manche lache revient toujours au centre
	if mode == "stick" and touch_index == -1 and value != Vector2.ZERO:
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
