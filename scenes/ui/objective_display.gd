extends Control

@onready var objective_panel: Panel = %ObjectivePanel
@onready var title_label: Label = %ObjectivePanel/TitleBar/Title
@onready var chapter_label: Label = %ObjectivePanel/TitleBar/ChapterInfo
@onready var objectives_container: VBoxContainer = %ObjectivePanel/ObjectivesContainer

var current_objectives: Array[Dictionary] = []
var visible: bool = false
var auto_hide_timer: float = 0.0
var auto_hide_delay: float = 5.0

func _ready() -> void:
	objective_panel.visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(true)

func _process(delta: float) -> void:
	if visible and auto_hide_timer > 0:
		auto_hide_timer -= delta
		if auto_hide_timer <= 0:
			hide_objectives()

func show_objectives(objectives: Array[Dictionary], chapter: int = 1, auto_hide: bool = true) -> void:
	current_objectives = objectives
	chapter_label.text = "Capítulo %d/3" % chapter
	_populate_objectives()

	if auto_hide:
		auto_hide_timer = auto_hide_delay
	else:
		auto_hide_timer = 0.0

	if not visible:
		visible = true
		objective_panel.visible = true
		_animate_in()

func _populate_objectives() -> void:
	# Limpar objetivos anteriores
	for child in objectives_container.get_children():
		child.queue_free()

	for obj in current_objectives:
		var obj_panel = _create_objective_ui(obj)
		objectives_container.add_child(obj_panel)

func _create_objective_ui(obj: Dictionary) -> Panel:
	var panel = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.1, 0.7)
	style.border_width_bottom = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_left = 1
	style.border_color = Color(0.3, 0.15, 0.3, 0.4)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.custom_styles.panel = style
	panel.size = Vector2(320, 0)

	var content = HBoxContainer.new()
	content.theme_override_constants.separation = 10
	content.size = Vector2(300, 0)
	panel.add_child(content)

	# Checkbox/ícone de status
	var status_icon = Label.new()
	status_icon.font_size = 20
	status_icon.horizontal_alignment = 1
	status_icon.vertical_alignment = 1
	status_icon.size = Vector2(30, 30)
	if obj.completed:
		status_icon.text = "✓"
		status_icon.font_color = Color(0.4, 0.9, 0.4, 1)
	elif obj.active:
		status_icon.text = "▸"
		status_icon.font_color = Color(0.9, 0.7, 0.3, 1)
	else:
		status_icon.text = "○"
		status_icon.font_color = Color(0.5, 0.45, 0.5, 1)
	content.add_child(status_icon)

	# Texto do objetivo
	var label = RichTextLabel.new()
	label.text = obj.text
	label.font_size = 16
	label.font_color = Color(0.9, 0.85, 0.9, 1) if obj.active else Color(0.6, 0.55, 0.6, 1)
	label.autowrap_mode = 1
	label.fit_content = true
	label.vertical_scroll_mode = 1
	label.custom_styles.normal = _get_label_style()
	content.add_child(label)

	# Descrição adicional se houver
	if obj.description != "":
		var desc_label = Label.new()
		desc_label.text = obj.description
		desc_label.font_size = 13
		desc_label.font_color = Color(0.6, 0.5, 0.6, 1)
		desc_label.autowrap_mode = 1
		desc_label.horizontal_alignment = 0
		content.add_child(desc_label)

	return panel

func _get_label_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	return style

func _animate_in() -> void:
	objective_panel.modulate = Color(1, 1, 1, 0)
	objective_panel.position = Vector2(-400, 0)
	var tween = objective_panel.create_tween()
	tween.tween_property(objective_panel, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(objective_panel, "position:x", 0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func hide_objectives() -> void:
	if not visible:
		return

	visible = false
	auto_hide_timer = 0.0

	var tween = objective_panel.create_tween()
	tween.tween_property(objective_panel, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(objective_panel, "position:x", -400, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	objective_panel.visible = false

func update_objective(objective_id: String, completed: bool = false, active: bool = false) -> void:
	for obj in current_objectives:
		if obj.id == objective_id:
			obj.completed = completed
			obj.active = active
			break
	_populate_objectives()

func add_objective(obj: Dictionary) -> void:
	current_objectives.append(obj)
	_populate_objectives()

func remove_objective(objective_id: String) -> void:
	current_objectives.erase(obj for obj in current_objectives if obj.id == objective_id)
	_populate_objectives()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		if visible:
			hide_objectives()
		else:
			# Mostrar objetivos atuais do ObjectiveManager
			show_objectives(ObjectiveManager.get_current_objectives())