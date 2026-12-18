extends ColorRect

var flash_sequence: Array[Dictionary] = []
var current_flash: int = 0

func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE

func trigger_flash(sequence: Array[Dictionary] = null) -> void:
	if sequence:
		flash_sequence = sequence
	else:
		# Sequência padrão de jumpscare
		flash_sequence = [
			{"color": Color(1, 1, 1, 1), "duration": 0.05},
			{"color": Color(0, 0, 0, 1), "duration": 0.03},
			{"color": Color(1, 0, 0, 1), "duration": 0.05},
			{"color": Color(0, 0, 0, 1), "duration": 0.03},
			{"color": Color(1, 1, 1, 1), "duration": 0.08},
			{"color": Color(0, 0, 0, 1), "duration": 0.1},
			{"color": Color(1, 0.1, 0.1, 0.8), "duration": 0.15},
			{"color": Color(0, 0, 0, 0), "duration": 0.2},
		]

	current_flash = 0
	visible = true
	_execute_next_flash()

func _execute_next_flash() -> void:
	if current_flash >= flash_sequence.size():
		visible = false
		color = Color(1, 1, 1, 0)
		return

	var flash = flash_sequence[current_flash]
	color = flash.color

	var tween = create_tween()
	tween.tween_callback(_execute_next_flash.bind()).set_delay(flash.duration)
	current_flash += 1

func trigger_custom(color: Color, duration: float, hold: float = 0.0) -> void:
	flash_sequence = [
		{"color": color, "duration": duration},
		{"color": Color(0, 0, 0, 0), "duration": hold},
	]
	current_flash = 0
	visible = true
	_execute_next_flash()