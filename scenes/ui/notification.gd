extends Control

@onready var container: VBoxContainer = %Container

var notification_queue: Array[Dictionary] = []
var max_visible: int = 5
var default_duration: float = 4.0

func _ready() -> void:
	visible = true
	mouse_filter = MOUSE_FILTER_IGNORE

func show_notification(message: String, duration: float = -1, is_error: bool = false, notification_type: String = "info") -> void:
	var notif_data = {
		"message": message,
		"duration": duration if duration > 0 else default_duration,
		"is_error": is_error,
		"type": notification_type,
		"start_time": Time.get_ticks_msec() / 1000.0
	}

	notification_queue.append(notif_data)
	_create_notification_ui(notif_data)
	_cleanup_old_notifications()

func _create_notification_ui(data: Dictionary) -> void:
	var panel = Panel.new()
	panel.custom_styles.panel = _get_stylebox(data)
	panel.size = Vector2(460, 0)

	var content = HBoxContainer.new()
	content.theme_override_constants.separation = 10
	content.size = Vector2(440, 0)
	panel.add_child(content)

	# Ícone baseado no tipo
	var icon = TextureRect.new()
	icon.size = Vector2(32, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _get_icon(data.type)
	content.add_child(icon)

	# Texto da mensagem
	var label = RichTextLabel.new()
	label.text = data.message
	label.font_size = 16
	label.font_color = Color(0.95, 0.9, 0.95, 1)
	label.autowrap_mode = 1
	label.fit_content = true
	label.vertical_scroll_mode = 1
	label.custom_styles.normal = _get_label_style()
	content.add_child(label)

	# Barra de progresso (tempo restante)
	var progress = ProgressBar.new()
	progress.size = Vector2(440, 4)
	progress.min_value = 0
	progress.max_value = data.duration
	progress.value = data.duration
	progress.custom_styles.progress = _get_progress_style(data)
	panel.add_child(progress)

	container.add_child(panel)

	# Animação de entrada
	panel.modulate = Color(1, 1, 1, 0)
	panel.position = Vector2(50, 0)
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position:x", 0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Timer para auto-remover
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = data.duration
	timer.timeout.connect(_remove_notification.bind(panel, data))
	panel.add_child(timer)
	timer.start()

	# Atualizar barra de progresso
	var prog_tween = progress.create_tween()
	prog_tween.tween_property(progress, "value", 0, data.duration)

	AudioManager.play_sfx("notification", 0.6)

func _get_stylebox(data: Dictionary) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	if data.is_error:
		style.bg_color = Color(0.2, 0.05, 0.05, 0.95)
		style.border_color = Color(0.8, 0.3, 0.3, 0.8)
	else:
		match data.type:
			"success":
				style.bg_color = Color(0.05, 0.15, 0.05, 0.95)
				style.border_color = Color(0.3, 0.7, 0.3, 0.8)
			"warning":
				style.bg_color = Color(0.2, 0.15, 0.05, 0.95)
				style.border_color = Color(0.8, 0.6, 0.2, 0.8)
			"item":
				style.bg_color = Color(0.1, 0.05, 0.15, 0.95)
				style.border_color = Color(0.5, 0.3, 0.7, 0.8)
			"document":
				style.bg_color = Color(0.05, 0.1, 0.15, 0.95)
				style.border_color = Color(0.3, 0.5, 0.8, 0.8)
			"objective":
				style.bg_color = Color(0.15, 0.1, 0.05, 0.95)
				style.border_color = Color(0.8, 0.7, 0.2, 0.8)
			_:
				style.bg_color = Color(0.1, 0.05, 0.1, 0.95)
				style.border_color = Color(0.4, 0.2, 0.4, 0.7)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_left = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_enabled = true
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_offset = Vector2(0, 3)
	style.shadow_size = 10
	return style

func _get_icon(type: String) -> Texture2D:
	# Retornar textura do ícone (placeholder - usar ícones reais)
	return null

func _get_label_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	return style

func _get_progress_style(data: Dictionary) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	if data.is_error:
		style.bg_color = Color(0.8, 0.2, 0.2, 1)
	else:
		match data.type:
			"success": style.bg_color = Color(0.3, 0.8, 0.3, 1)
			"warning": style.bg_color = Color(0.9, 0.7, 0.2, 1)
			"item": style.bg_color = Color(0.7, 0.4, 0.8, 1)
			"document": style.bg_color = Color(0.4, 0.6, 0.9, 1)
			"objective": style.bg_color = Color(0.9, 0.8, 0.3, 1)
			_: style.bg_color = Color(0.5, 0.3, 0.5, 1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	return style

func _remove_notification(panel: Panel, data: Dictionary) -> void:
	if not panel.is_inside_tree():
		return

	# Animação de saída
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "position:x", -50, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_notification_finished.bind(panel, data))

func _on_notification_finished(panel: Panel, data: Dictionary) -> void:
	if panel.is_inside_tree():
		panel.queue_free()
	notification_queue.erase(data)
	_cleanup_old_notifications()

func _cleanup_old_notifications() -> void:
	var children = container.get_children()
	if children.size() > max_visible:
		var excess = children.size() - max_visible
		for i in range(excess):
			var child = children[i]
			if child is Panel:
				child.queue_free()

func clear_all() -> void:
	for child in container.get_children():
		if child is Panel:
			child.queue_free()
	notification_queue.clear()