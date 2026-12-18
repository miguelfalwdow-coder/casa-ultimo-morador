extends Control

@onready var background: ColorRect = %Background
@onready var hint_container: VBoxContainer = %HintContainer

var current_hints: Array[Dictionary] = []
var max_hints: int = 3
var hint_duration: float = 8.0

func _ready() -> void:
	visible = true
	mouse_filter = MOUSE_FILTER_IGNORE

func show_hint(text: String, duration: float = -1, hint_type: String = "general") -> void:
	var hint_data = {
		"text": text,
		"duration": duration if duration > 0 else hint_duration,
		"type": hint_type,
		"start_time": Time.get_ticks_msec() / 1000.0
	}

	current_hints.append(hint_data)
	_create_hint_ui(hint_data)
	_cleanup_old_hints()

func _create_hint_ui(data: Dictionary) -> void:
	var panel = Panel.new()
	panel.custom_styles.panel = _get_hint_stylebox(data)
	panel.size = Vector2(600, 0)

	var content = HBoxContainer.new()
	content.theme_override_constants.separation = 12
	content.size = Vector2(580, 0)
	panel.add_child(content)

	# Ícone de lâmpada/dica
	var icon = Label.new()
	icon.text = _get_hint_icon(data.type)
	icon.font_size = 24
	icon.horizontal_alignment = 1
	icon.vertical_alignment = 1
	icon.size = Vector2(40, 40)
	content.add_child(icon)

	# Texto da dica
	var label = RichTextLabel.new()
	label.text = data.text
	label.font_size = 18
	label.font_color = Color(0.95, 0.9, 0.95, 1)
	label.autowrap_mode = 1
	label.fit_content = true
	label.vertical_scroll_mode = 1
	label.custom_styles.normal = _get_label_style()
	content.add_child(label)

	hint_container.add_child(panel)

	# Animação de entrada (slide from bottom)
	panel.modulate = Color(1, 1, 1, 0)
	panel.position = Vector2(0, 50)
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position:y", 0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Timer para auto-remover
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = data.duration
	timer.timeout.connect(_remove_hint.bind(panel, data))
	panel.add_child(timer)
	timer.start()

	AudioManager.play_sfx("hint_show", 0.5)

func _get_hint_stylebox(data: Dictionary) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	match data.type:
		"puzzle":
			style.bg_color = Color(0.1, 0.05, 0.15, 0.95)
			style.border_color = Color(0.6, 0.3, 0.8, 0.8)
		"exploration":
			style.bg_color = Color(0.05, 0.1, 0.15, 0.95)
			style.border_color = Color(0.3, 0.6, 0.8, 0.8)
		"danger":
			style.bg_color = Color(0.2, 0.05, 0.05, 0.95)
			style.border_color = Color(0.8, 0.3, 0.3, 0.8)
		"lore":
			style.bg_color = Color(0.1, 0.08, 0.05, 0.95)
			style.border_color = Color(0.8, 0.6, 0.3, 0.8)
		_:
			style.bg_color = Color(0.08, 0.04, 0.08, 0.95)
			style.border_color = Color(0.5, 0.3, 0.6, 0.7)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_left = 2
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.shadow_enabled = true
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_offset = Vector2(0, 4)
	style.shadow_size = 12
	return style

func _get_hint_icon(type: String) -> String:
	match type:
		"puzzle": return "💡"
		"exploration": return "🔍"
		"danger": return "⚠️"
		"lore": return "📖"
		_: return "💭"

func _get_label_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	return style

func _remove_hint(panel: Panel, data: Dictionary) -> void:
	if not panel.is_inside_tree():
		return

	# Animação de saída (slide down + fade)
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "position:y", 50, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hint_finished.bind(panel, data))

func _on_hint_finished(panel: Panel, data: Dictionary) -> void:
	if panel.is_inside_tree():
		panel.queue_free()
	current_hints.erase(data)
	_cleanup_old_hints()

func _cleanup_old_hints() -> void:
	var children = hint_container.get_children()
	if children.size() > max_hints:
		var excess = children.size() - max_hints
		for i in range(excess):
			var child = children[i]
			if child is Panel:
				child.queue_free()

func clear_all() -> void:
	for child in hint_container.get_children():
		if child is Panel:
			child.queue_free()
	current_hints.clear()