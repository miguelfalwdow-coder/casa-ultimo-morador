extends Control

@onready var category_buttons: Array[Button] = [
	%MainContainer/CategoryPanel/CategoryList/BtnAll,
	%MainContainer/CategoryPanel/CategoryList/BtnKeys,
	%MainContainer/CategoryPanel/CategoryList/BtnDocuments,
	%MainContainer/CategoryPanel/CategoryList/BtnPuzzle,
	%MainContainer/CategoryPanel/CategoryList/BtnConsumables,
	%MainContainer/CategoryPanel/CategoryList/BtnStory
]
@onready var item_grid: GridContainer = %MainContainer/ItemPanel/ItemList/Grid
@onready var detail_title: Label = %MainContainer/ItemPanel/ItemDetails/DetailTitle
@onready var detail_desc: Label = %MainContainer/ItemPanel/ItemDetails/DetailDesc
@onready var btn_use: Button = %MainContainer/ItemPanel/ItemDetails/DetailActions/BtnUse
@onready var btn_inspect: Button = %MainContainer/ItemPanel/ItemDetails/DetailActions/BtnInspect
@onready var btn_drop: Button = %MainContainer/ItemPanel/ItemDetails/DetailActions/BtnDrop
@onready var close_button: Button = %CloseButton
@onready var sanity_label: Label = %SanityDisplay/Label
@onready var flashlight_label: Label = %FlashlightDisplay/Label

var current_category: String = "all"
var selected_item_id: String = ""
var item_buttons: Dictionary = {}

func _ready() -> void:
	_setup_signals()
	_refresh_inventory()
	_update_displays()
	visible = false

func _setup_signals() -> void:
	for i in range(category_buttons.size()):
		var btn = category_buttons[i]
		btn.pressed.connect(_on_category_selected.bind(i))

	close_button.pressed.connect(_on_close_pressed)
	btn_use.pressed.connect(_on_use_pressed)
	btn_inspect.pressed.connect(_on_inspect_pressed)
	btn_drop.pressed.connect(_on_drop_pressed)

	InventoryManager.inventory_changed.connect(_refresh_inventory)
	GameManager.sanity_changed.connect(_update_displays)
	PlayerController.flashlight_toggled.connect(_update_displays)

func _on_category_selected(index: int) -> void:
	var categories = ["all", "keys", "documents", "puzzle", "consumable", "story"]
	current_category = categories[index]
	_refresh_inventory()

	# Atualizar visual dos botões
	for i in range(category_buttons.size()):
		var btn = category_buttons[i]
		if i == index:
			btn.add_theme_style_override("normal", btn.get_theme_style_override("pressed"))
		else:
			btn.add_theme_style_override("normal", btn.get_theme_style_override("normal"))

func _refresh_inventory() -> void:
	# Limpar grid
	for child in item_grid.get_children():
		child.queue_free()
	item_buttons.clear()

	var items = InventoryManager.get_inventory_items()
	var filtered = []

	for item in items:
		if current_category == "all" or item.type == current_category:
			filtered.append(item)

	if filtered.is_empty():
		var empty_label = Label.new()
	empty_label.text = "Nenhum item nesta categoria"
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.font_color = Color(0.5, 0.4, 0.5, 1)
	item_grid.add_child(empty_label)
	return

	for item in filtered:
		var btn = _create_item_button(item)
		item_grid.add_child(btn)
		item_buttons[item.id] = btn

	# Selecionar primeiro item se nenhum selecionado
	if selected_item_id == "" or not item_buttons.has(selected_item_id):
		if filtered:
			_select_item(filtered[0].id)

func _create_item_button(item: Dictionary) -> Button:
	var btn = Button.new()
	btn.focus_mode = FOCUS_NONE
	btn.tooltip_text = item.name
	btn.custom_styles.normal = preload("res://scenes/ui/inventory.tscn").get_resource("3")
	btn.custom_styles.hover = preload("res://scenes/ui/inventory.tscn").get_resource("4")
	btn.custom_styles.pressed = preload("res://scenes/ui/inventory.tscn").get_resource("5")

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)

	var icon = TextureRect.new()
icon.texture = load(item.icon) if ResourceLoader.exists(item.icon) else null
icon.size = Vector2(48, 48)
icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
hbox.add_child(icon)

	var label = Label.new()
label.text = item.name
label.font_size = 14
label.font_color = Color(0.8, 0.7, 0.8, 1)
label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
hbox.add_child(label)

	if item.quantity > 1:
		var qty = Label.new()
qty.text = "x%d" % item.quantity
qty.font_size = 12
qty.font_color = Color(0.6, 0.5, 0.6, 1)
hbox.add_child(qty)

	btn.add_child(hbox)
	btn.pressed.connect(_select_item.bind(item.id))

	# Marcar se selecionado
	if item.id == selected_item_id:
		btn.add_theme_style_override("normal", btn.get_theme_style_override("pressed"))

	return btn

func _select_item(item_id: String) -> void:
	selected_item_id = item_id
	var item_data = InventoryManager.get_item_data(item_id)

	detail_title.text = item_data.get("name", "Item")
	detail_desc.text = item_data.get("description", "")

	btn_use.disabled = not item_data.get("usable", false)
	btn_inspect.disabled = false
	btn_drop.disabled = item_data.get("important", false)

	# Atualizar visual dos botões de item
	for id, btn in item_buttons:
		if id == item_id:
			btn.add_theme_style_override("normal", btn.get_theme_style_override("pressed"))
		else:
			btn.add_theme_style_override("normal", btn.get_theme_style_override("normal"))

func _on_use_pressed() -> void:
	if selected_item_id != "":
		InventoryManager.use_item(selected_item_id)
		_refresh_inventory()

func _on_inspect_pressed() -> void:
	if selected_item_id != "":
		var item_data = InventoryManager.get_item_data(selected_item_id)
		UIManager.show_item_inspection(selected_item_id, item_data)

func _on_drop_pressed() -> void:
	if selected_item_id != "":
		var item_data = InventoryManager.get_item_data(selected_item_id)
		if not item_data.get("important", false):
			InventoryManager.remove_item(selected_item_id)
			_refresh_inventory()

func _on_close_pressed() -> void:
	UIManager.toggle_inventory()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_TAB or event.keycode == KEY_I):
		UIManager.toggle_inventory()

func _update_displays() -> void:
	sanity_label.text = "SANIDADE: %d%%" % GameManager.sanity
	if GameManager.sanity > 70:
		sanity_label.font_color = Color(0.3, 0.8, 0.3, 1)
	elif GameManager.sanity > 40:
		sanity_label.font_color = Color(0.9, 0.7, 0.2, 1)
	elif GameManager.sanity > 15:
		sanity_label.font_color = Color(0.9, 0.4, 0.2, 1)
	else:
		sanity_label.font_color = Color(0.9, 0.1, 0.1, 1)

	var battery = PlayerController.get_instance().get_flashlight_battery() if PlayerController.get_instance() else 100
	flashlight_label.text = "LANTERNA: %d%%" % battery
	if battery > 50:
		flashlight_label.font_color = Color(0.3, 0.8, 1, 1)
	elif battery > 20:
		flashlight_label.font_color = Color(0.9, 0.8, 0.2, 1)
	else:
		flashlight_label.font_color = Color(0.9, 0.3, 0.2, 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if visible:
			_refresh_inventory()
			_update_displays()
			get_tree().paused = true
			GameManager.set_state(GameManager.GameState.INVENTORY_OPEN)
		else:
			get_tree().paused = false
			GameManager.set_state(GameManager.GameState.PLAYING)
