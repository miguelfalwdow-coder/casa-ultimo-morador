extends StaticBody2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var interaction_area: Area2D = %InteractionArea
@onready var prompt_label: Label = %InteractionArea/Label
@onready var search_area: Area2D = %SearchArea
@onready var loot_spawn: Node2D = %LootSpawnPoint
@onready var audio: AudioStreamPlayer2D = %AudioPlayer

var furniture_id: String = ""
var furniture_type: String = "generic"  # desk, bed, wardrobe, bookshelf, fireplace, etc.
var interactions: Array[Dictionary] = []
var current_interaction_index: int = 0
var searched: bool = false
var player_near: bool = false
var interaction_cooldown: float = 0.0

func _ready() -> void:
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	set_process(true)

func _process(delta: float) -> void:
	if interaction_cooldown > 0:
		interaction_cooldown -= delta

func setup(furniture_id_param: String, type_param: String, interactions_param: Array[Dictionary] = []) -> void:
	furniture_id = furniture_id_param
	furniture_type = type_param
	interactions = interactions_param
	searched = false
	current_interaction_index = 0

	_configurar_sprite()
	_update_prompt()

func _configurar_sprite() -> void:
	var sprite_path = "res://assets/sprites/furniture/%s.tres" % furniture_type
	if ResourceLoader.exists(sprite_path):
		sprite.sprite_frames = load(sprite_path)
		sprite.play("idle")

	# Ajustar collision shape baseado no tipo
	match furniture_type:
		"desk":
			(collision.shape as RectangleShape2D).size = Vector2(96, 64)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(128, 96)
		"bed":
			(collision.shape as RectangleShape2D).size = Vector2(128, 96)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(160, 128)
		"wardrobe":
			(collision.shape as RectangleShape2D).size = Vector2(64, 128)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(96, 160)
		"bookshelf":
			(collision.shape as RectangleShape2D).size = Vector2(96, 128)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(128, 160)
		"fireplace":
			(collision.shape as RectangleShape2D).size = Vector2(80, 80)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(112, 112)
		_:
			(collision.shape as RectangleShape2D).size = Vector2(64, 64)
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(96, 96)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = true
		_update_prompt()
		prompt_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = false
		prompt_label.visible = false

func _update_prompt() -> void:
	if interactions.empty():
		prompt_label.text = "[E] Investigar"
		prompt_label.font_color = Color(0.9, 0.85, 0.9, 1)
	elif current_interaction_index < interactions.size():
		var interaction = interactions[current_interaction_index]
		prompt_label.text = "[E] %s" % interaction.get("prompt", "Investigar")
		prompt_label.font_color = interaction.get("color", Color(0.9, 0.85, 0.9, 1))
	else:
		prompt_label.text = "[E] Nada mais aqui"
		prompt_label.font_color = Color(0.6, 0.5, 0.6, 1)

func _unhandled_input(event: InputEvent) -> void:
	if not player_near or not InputManager.is_action_just_pressed("interact") or interaction_cooldown > 0:
		return

	if interactions.empty():
		_generic_search()
	elif current_interaction_index < interactions.size():
		_execute_interaction(interactions[current_interaction_index])
		current_interaction_index += 1
		_update_prompt()
	else:
		AudioManager.play_sfx("furniture_empty", 0.5)
		UIManager.show_hint("Não há mais nada aqui.", 2.0)

	interaction_cooldown = 0.5

func _generic_search() -> void:
	if searched:
		AudioManager.play_sfx("furniture_empty", 0.5)
		UIManager.show_hint("Já foi revirado.", 2.0)
		return

	searched = true
	AudioManager.play_sfx("furniture_search", 0.7)

	# Chance de encontrar item baseada no tipo
	var loot_table = _get_loot_table()
	var roll = randf()

	var cumulative = 0.0
	for entry in loot_table:
		cumulative += entry.chance
		if roll <= cumulative:
			_spawn_loot(entry.item_id, entry.quantity)
			break

	# Sanidade pequena por investigar
	GameManager.modify_sanity(1)

func _execute_interaction(interaction: Dictionary) -> void:
	var action = interaction.get("action", "search")

	match action:
		"search":
			_generic_search()
		"read":
			var doc_id = interaction.get("document_id", "")
			if doc_id != "":
				UIManager.show_document(doc_id)
		"take_item":
			var item_id = interaction.get("item_id", "")
			var qty = interaction.get("quantity", 1)
			if item_id != "":
				InventoryManager.add_item(item_id, qty)
				_spawn_visual_loot(item_id)
		"trigger_puzzle":
			var puzzle_id = interaction.get("puzzle_id", "")
			if puzzle_id != "":
				PuzzleManager.start_puzzle(puzzle_id)
		"trigger_event":
			var event_name = interaction.get("event", "")
			if event_name != "":
				GameManager.trigger_event(event_name)
		"sanity":
			var amount = interaction.get("amount", -5)
			GameManager.modify_sanity(amount)
		"custom":
			var callable_func = interaction.get("callable", null)
			if callable_func:
				callable_func.call()

	# Tocar som específico se definido
	var sound = interaction.get("sound", "")
	if sound != "":
		AudioManager.play_sfx(sound, 0.7)
	else:
		AudioManager.play_sfx("furniture_interact", 0.7)

func _get_loot_table() -> Array[Dictionary]:
	match furniture_type:
		"desk":
			return [
				{"item_id": "paper_scrap", "chance": 0.4, "quantity": 1},
				{"item_id": "pen", "chance": 0.2, "quantity": 1},
				{"item_id": "key_office", "chance": 0.05, "quantity": 1},
				{"item_id": "sanity_pill", "chance": 0.1, "quantity": 1},
				{"item_id": "coin", "chance": 0.15, "quantity": 2},
				{"item_id": "none", "chance": 0.1, "quantity": 0}
			]
		"bed":
			return [
				{"item_id": "diary_page", "chance": 0.3, "quantity": 1},
				{"item_id": "flashlight_battery", "chance": 0.15, "quantity": 2},
				{"item_id": "sanity_pill", "chance": 0.1, "quantity": 1},
				{"item_id": "none", "chance": 0.45, "quantity": 0}
			]
		"wardrobe":
			return [
				{"item_id": "old_coat", "chance": 0.2, "quantity": 1},
				{"item_id": "key_bedroom", "chance": 0.05, "quantity": 1},
				{"item_id": "photo_family", "chance": 0.1, "quantity": 1},
				{"item_id": "none", "chance": 0.65, "quantity": 0}
			]
		"bookshelf":
			return [
				{"item_id": "book_fragment", "chance": 0.25, "quantity": 1},
				{"item_id": "elias_diary_1", "chance": 0.05, "quantity": 1},
				{"item_id": "sanity_pill", "chance": 0.1, "quantity": 1},
				{"item_id": "none", "chance": 0.6, "quantity": 0}
			]
		"fireplace":
			return [
				{"item_id": "burnt_note", "chance": 0.3, "quantity": 1},
				{"item_id": "key_iron", "chance": 0.05, "quantity": 1},
				{"item_id": "ash", "chance": 0.2, "quantity": 3},
				{"item_id": "none", "chance": 0.45, "quantity": 0}
			]
		_:
			return [
				{"item_id": "coin", "chance": 0.2, "quantity": 1},
				{"item_id": "none", "chance": 0.8, "quantity": 0}
			]

func _spawn_loot(item_id: String, quantity: int) -> void:
	if item_id == "none" or quantity <= 0:
		UIManager.show_hint("Nada de útil encontrado.", 2.0)
		return

	# Spawn visual do item
	var item_scene = preload("res://scenes/interactables/item_pickup.tscn")
	var item_instance = item_scene.instantiate()
	item_instance.setup(item_id, quantity)
	item_instance.global_position = loot_spawn.global_position
	get_parent().add_child(item_instance)

	InventoryManager.add_item(item_id, quantity)
	var item_data = InventoryManager.get_item_data(item_id)
	var display_name = item_data.get("display_name", item_id)
	UIManager.show_notification("%s x%d encontrado!" % [display_name, quantity], 3.0, "item")

	AudioManager.play_sfx("item_find", 0.8)

func _spawn_visual_loot(item_id: String) -> void:
	var item_scene = preload("res://scenes/interactables/item_pickup.tscn")
	var item_instance = item_scene.instantiate()
	item_instance.setup(item_id, 1)
	item_instance.global_position = loot_spawn.global_position
	get_parent().add_child(item_instance)

func save_state() -> Dictionary:
	return {
		"furniture_id": furniture_id,
		"searched": searched,
		"current_index": current_interaction_index
	}

func load_state(data: Dictionary) -> void:
	searched = data.get("searched", false)
	current_interaction_index = data.get("current_index", 0)
	_update_prompt()