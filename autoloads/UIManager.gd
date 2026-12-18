extends Node

class_name UIManager

static var instance: UIManager

signal ui_opened(ui_name: String)
signal ui_closed(ui_name: String)
signal narrative_text_shown(text: String)
signal document_shown(doc_id: String)
signal item_inspection_shown(item_id: String)
signal notification_shown(message: String)
signal hint_shown(hint: String)
signal main_objective_updated(objective_id: String)
signal ending_choice_shown()
signal pause_menu_toggled(open: bool)
signal inventory_toggled(open: bool)
signal settings_changed(setting: String, value: Variant)

# Referências às cenas de UI
var main_canvas: CanvasLayer = null
var ui_scenes: Dictionary = {}
var active_uis: Array[String] = []

# Estado
var is_paused: bool = false
var current_narrative_text: String = ""
var narrative_display_time: float = 4.0

func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_ui_scenes()

func _load_ui_scenes() -> void:
	# Caminhos das cenas de UI
	var ui_paths = {
		"hud": "res://scenes/ui/hud.tscn",
		"pause_menu": "res://scenes/ui/pause_menu.tscn",
		"inventory": "res://scenes/ui/inventory.tscn",
		"document_viewer": "res://scenes/ui/document_viewer.tscn",
		"item_inspection": "res://scenes/ui/item_inspection.tscn",
		"narrative_text": "res://scenes/ui/narrative_text.tscn",
		"notification": "res://scenes/ui/notification.tscn",
		"hint": "res://scenes/ui/hint.tscn",
		"objective_display": "res://scenes/ui/objective_display.tscn",
		"ending_choice": "res://scenes/ui/ending_choice.tscn",
		"main_menu": "res://scenes/ui/main_menu.tscn",
		"settings": "res://scenes/ui/settings.tscn",
		"save_load": "res://scenes/ui/save_load.tscn",
		"game_over": "res://scenes/ui/game_over.tscn",
		"credits": "res://scenes/ui/credits.tscn",
		"loading": "res://scenes/ui/loading.tscn",
		"joystick": "res://scenes/ui/virtual_joystick.tscn"
	}

	for name in ui_paths:
		if ResourceLoader.exists(ui_paths[name]):
			ui_scenes[name] = ResourceLoader.load(ui_paths[name])

func set_main_canvas(canvas: CanvasLayer) -> void:
	main_canvas = canvas
	_create_hud()
	_create_joystick()

func _create_hud() -> void:
	if not main_canvas or not ui_scenes.has("hud"):
		return

	var hud = ui_scenes["hud"].instantiate()
	hud.name = "HUD"
	main_canvas.add_child(hud)
	active_uis.append("hud")

func _create_joystick() -> void:
	if not main_canvas or not ui_scenes.has("joystick"):
		return

	var joystick = ui_scenes["joystick"].instantiate()
	joystick.name = "VirtualJoystick"
	main_canvas.add_child(joystick)
	InputManager.instance.register_virtual_controls(joystick, null, null, null, null)
	active_uis.append("joystick")

func show_ui(ui_name: String) -> Node:
	if not main_canvas or not ui_scenes.has(ui_name):
		push_error("UI não encontrada: ", ui_name)
		return null

	var ui = ui_scenes[ui_name].instantiate()
	ui.name = ui_name
	main_canvas.add_child(ui)
	active_uis.append(ui_name)
	ui_opened.emit(ui_name)

	# Configurar sinais comuns
	if ui.has_method("setup_signals"):
		ui.setup_signals()

	return ui

func hide_ui(ui_name: String) -> void:
	if not main_canvas:
		return

	var ui = main_canvas.get_node_or_null(ui_name)
	if ui:
		ui.queue_free()
		active_uis.erase(ui_name)
		ui_closed.emit(ui_name)

func is_ui_open(ui_name: String) -> bool:
	return ui_name in active_uis

func toggle_pause_menu() -> void:
	is_paused = not is_paused
	if is_paused:
		show_ui("pause_menu")
		get_tree().paused = true
	else:
		hide_ui("pause_menu")
		get_tree().paused = false
	pause_menu_toggled.emit(is_paused)

func toggle_inventory() -> void:
	if is_ui_open("inventory"):
		hide_ui("inventory")
		inventory_toggled.emit(false)
	else:
		show_ui("inventory")
		inventory_toggled.emit(true)

func show_narrative_text(text: String, duration: float = -1) -> void:
	current_narrative_text = text
	if duration < 0:
		duration = narrative_display_time

	var ui = show_ui("narrative_text")
	if ui and ui.has_method("show_text"):
		ui.show_text(text, duration)

	narrative_text_shown.emit(text)

func show_document(doc_id: String) -> void:
	var ui = show_ui("document_viewer")
	if ui and ui.has_method("show_document"):
		ui.show_document(doc_id)
	document_shown.emit(doc_id)

func show_item_inspection(item_id: String, item_data: Dictionary) -> void:
	var ui = show_ui("item_inspection")
	if ui and ui.has_method("show_item"):
		ui.show_item(item_id, item_data)
	item_inspection_shown.emit(item_id)

func show_notification(message: String, duration: float = 3.0, type: String = "info") -> void:
	var ui = show_ui("notification")
	if ui and ui.has_method("show_message"):
		ui.show_message(message, duration, type)
	notification_shown.emit(message)

func show_hint(hint: String, duration: float = 5.0) -> void:
	var ui = show_ui("hint")
	if ui and ui.has_method("show_hint"):
		ui.show_hint(hint, duration)
	hint_shown.emit(hint)

func update_main_objective(objective_id: String) -> void:
	var obj_data = ObjectiveManager.instance.get_objective_data(objective_id)
	var ui = main_canvas.get_node_or_null("objective_display")
	if not ui and ui_scenes.has("objective_display"):
		ui = show_ui("objective_display")

	if ui and ui.has_method("update_objective"):
		ui.update_objective(obj_data)

	main_objective_updated.emit(objective_id)

func show_ending_choice() -> void:
	var ui = show_ui("ending_choice")
	if ui and ui.has_method("setup_choices"):
		ui.setup_choices()
	ending_choice_shown.emit()

func show_main_menu() -> void:
	show_ui("main_menu")

func show_settings() -> void:
	show_ui("settings")

func show_save_load(save_mode: bool = true) -> void:
	var ui = show_ui("save_load")
	if ui and ui.has_method("set_mode"):
		ui.set_mode(save_mode)

func show_game_over() -> void:
	show_ui("game_over")

func show_credits() -> void:
	show_ui("credits")

func show_loading(text: String = "Carregando...") -> void:
	var ui = show_ui("loading")
	if ui and ui.has_method("set_text"):
		ui.set_text(text)

func hide_loading() -> void:
	hide_ui("loading")

func apply_screen_effect(effect_name: String, intensity: float) -> void:
	var hud = main_canvas.get_node_or_null("HUD")
	if hud and hud.has_method("apply_effect"):
		hud.apply_effect(effect_name, intensity)

func remove_screen_effect(effect_name: String) -> void:
	var hud = main_canvas.get_node_or_null("HUD")
	if hud and hud.has_method("remove_effect"):
		hud.remove_effect(effect_name)

func update_sanity_display(value: float) -> void:
	var hud = main_canvas.get_node_or_null("HUD")
	if hud and hud.has_method("update_sanity"):
		hud.update_sanity(value)

func update_inventory_display() -> void:
	var inv_ui = main_canvas.get_node_or_null("Inventory")
	if inv_ui and inv_ui.has_method("refresh"):
		inv_ui.refresh()

func set_interaction_prompt(text: String, show: bool) -> void:
	var hud = main_canvas.get_node_or_null("HUD")
	if hud and hud.has_method("set_interaction_prompt"):
		hud.set_interaction_prompt(text, show)

func get_active_uis() -> Array[String]:
	return active_uis.duplicate()

func close_all_uis(except: Array[String] = []) -> void:
	if not main_canvas:
		return

	for ui_name in active_uis.duplicate():
		if ui_name not in except:
			hide_ui(ui_name)

func set_ui_visible(ui_name: String, visible: bool) -> void:
	var ui = main_canvas.get_node_or_null(ui_name)
	if ui:
		ui.visible = visible

func get_ui_node(ui_name: String) -> Node:
	if main_canvas:
		return main_canvas.get_node_or_null(ui_name)
	return null
