extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var slots_container: HBoxContainer = %CenterContainer/VBox/SlotsContainer
@onready var back_btn: Button = %CenterContainer/VBox/Buttons/BackBtn
@onready var delete_btn: Button = %CenterContainer/VBox/Buttons/DeleteBtn

var selected_slot: int = -1
var slot_data: Array[Dictionary] = [{}, {}, {}]

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	delete_btn.pressed.connect(_on_delete_pressed)

	for i in range(3):
		var slot = slots_container.get_child(i)
		var load_btn = slot.get_node("Frame/Content/LoadBtn")
		load_btn.pressed.connect(_on_load_pressed.bind(i))

		# Conectar click no frame para seleção
		var frame = slot.get_node("Frame")
		frame.gui_input.connect(_on_slot_gui_input.bind(i))

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func show_save_load(load_mode: bool = true) -> void:
	visible = true
	_load_all_slots()
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func hide_save_load() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false
	selected_slot = -1
	delete_btn.visible = false

func _load_all_slots() -> void:
	for i in range(3):
		var data = SaveManager.get_slot_info(i + 1)
		slot_data[i] = data
		_update_slot_ui(i, data)

func _update_slot_ui(slot_index: int, data: Dictionary) -> void:
	var slot = slots_container.get_child(slot_index)
	var frame = slot.get_node("Frame")
	var content = frame.get_node("Content")
	var screenshot = content.get_node("Screenshot")
	var info = content.get_node("Info")
	var load_btn = content.get_node("LoadBtn")

	if data.empty():
		info.get_node("Chapter").text = "Capítulo: —"
		info.get_node("Location").text = "Local: —"
		info.get_node("Playtime").text = "Tempo: —"
		info.get_node("Sanity").text = "Sanidade: —"
		info.get_node("Date").text = "Data: —"
		screenshot.texture = nil
		load_btn.disabled = true
		frame.modulate = Color(1, 1, 1, 0.5)
	else:
		info.get_node("Chapter").text = "Capítulo: %d" % data.get("chapter", 1)
		info.get_node("Location").text = "Local: %s" % data.get("location", "Desconhecido")
		info.get_node("Playtime").text = "Tempo: %s" % _format_time(data.get("playtime", 0))
		info.get_node("Sanity").text = "Sanidade: %d%%" % data.get("sanity", 100)
		info.get_node("Date").text = "Data: %s" % data.get("date", "Desconhecida")

		# Tentar carregar screenshot
		var screenshot_path = "user://screenshots/slot_%d.png" % (slot_index + 1)
		if ResourceLoader.exists(screenshot_path):
			screenshot.texture = load(screenshot_path)
		else:
			screenshot.texture = nil

		load_btn.disabled = false
		frame.modulate = Color(1, 1, 1, 1)

		# Destacar se selecionado
		if slot_index == selected_slot:
			frame.get_theme_stylebox("panel").border_color = Color(0.7, 0.4, 0.7, 1)
		else:
			frame.get_theme_stylebox("panel").border_color = Color(0.25, 0.12, 0.25, 0.6)

func _format_time(seconds: float) -> String:
	var hours = int(seconds / 3600)
	var minutes = int((seconds % 3600) / 60)
	return "%02d:%02d" % [hours, minutes]

func _on_slot_gui_input(event: InputEvent, slot_index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_slot(slot_index)

func _select_slot(slot_index: int) -> void:
	if slot_data[slot_index].empty():
		return

	selected_slot = slot_index
	delete_btn.visible = true

	for i in range(3):
		var slot = slots_container.get_child(i)
		var frame = slot.get_node("Frame")
		if i == slot_index:
			frame.get_theme_stylebox("panel").border_color = Color(0.7, 0.4, 0.7, 1)
			frame.get_theme_stylebox("panel").border_width_bottom = 3
			frame.get_theme_stylebox("panel").border_width_top = 3
			frame.get_theme_stylebox("panel").border_width_right = 3
			frame.get_theme_stylebox("panel").border_width_left = 3
		else:
			frame.get_theme_stylebox("panel").border_color = Color(0.25, 0.12, 0.25, 0.6)
			frame.get_theme_stylebox("panel").border_width_bottom = 2
			frame.get_theme_stylebox("panel").border_width_top = 2
			frame.get_theme_stylebox("panel").border_width_right = 2
			frame.get_theme_stylebox("panel").border_width_left = 2

func _on_load_pressed(slot_index: int) -> void:
	if slot_data[slot_index].empty():
		return

	AudioManager.play_sfx("ui_click", 0.8)
	_save_load_game(slot_index + 1)

func _save_load_game(slot: int) -> void:
	hide_save_load()
	var success = SaveManager.load_game(slot)
	if success:
		UIManager.show_notification("Jogo carregado com sucesso!", 3.0)
	else:
		UIManager.show_notification("Erro ao carregar jogo!", 3.0, true)

func _on_delete_pressed() -> void:
	if selected_slot < 0:
		return

	AudioManager.play_sfx("ui_click", 0.8)

	# Mostrar confirmação
	UIManager.show_confirmation(
		"Apagar save do Slot %d?" % (selected_slot + 1),
		callable(self, "_confirm_delete").bind(selected_slot + 1)
	)

func _confirm_delete(slot: int) -> void:
	SaveManager.delete_slot(slot)
	_load_all_slots()
	selected_slot = -1
	delete_btn.visible = false
	UIManager.show_notification("Slot %d apagado!" % slot, 2.0)

func _on_back_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	hide_save_load()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_back_pressed()