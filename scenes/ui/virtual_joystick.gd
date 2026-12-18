extends Control

@onready var base: TextureRect = %Base
@onready var knob: TextureRect = %Knob

var joystick_active: bool = false
var touch_id: int = -1
var center_pos: Vector2 = Vector2.ZERO
var max_distance: float = 80.0
var deadzone: float = 0.15

func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		# Iniciar joystick
		joystick_active = true
		touch_id = event.index
		center_pos = event.position
		position = center_pos

		base.global_position = center_pos
		knob.global_position = center_pos
		visible = true
		modulate = Color(1, 1, 1, 0)

		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.8, 0.2)

		InputManager._joystick_active = true
		InputManager._joystick_center = center_pos
		InputManager._joystick_current = center_pos
	else:
		if event.index == touch_id:
			_release_joystick()

func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == touch_id and joystick_active:
		var current_pos = event.position
		var offset = current_pos - center_pos
		var distance = offset.length()

		if distance > max_distance:
			offset = offset.normalized() * max_distance
			current_pos = center_pos + offset

		knob.global_position = current_pos

		InputManager._joystick_current = current_pos
		InputManager._move_direction = offset.normalized() if distance > deadzone * max_distance else Vector2.ZERO
		InputManager.move_input.emit(InputManager._move_direction)

func _release_joystick() -> void:
	joystick_active = false
	touch_id = -1
	InputManager._joystick_active = false
	InputManager._move_direction = Vector2.ZERO
	InputManager.move_input.emit(Vector2.ZERO)
	InputManager.virtual_joystick_released.emit()

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_property(knob, "global_position", center_pos, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_hide_joystick.bind())

func _hide_joystick() -> void:
	visible = false
	knob.global_position = center_pos

func set_position(pos: Vector2) -> void:
	position = pos
	center_pos = pos
	base.global_position = pos
	knob.global_position = pos

func set_max_distance(dist: float) -> void:
	max_distance = max(dist, 20.0)

func set_deadzone(dz: float) -> void:
	deadzone = clamp(dz, 0.0, 0.5)
