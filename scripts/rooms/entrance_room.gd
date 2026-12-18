extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var main_door: Area2D = %MainDoor
@onready var door_sprite: AnimatedSprite2D = %MainDoor/Sprite
@onready var house_key: Area2D = %HouseKey
@onready var welcome_note: Area2D = %WelcomeNote
@onready var room_exit: Area2D = %RoomExit

var door_unlocked: bool = false
var key_collected: bool = false
var note_read: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_signals()

func _setup_signals() -> void:
	room_exit.body_entered.connect(_on_room_exit_entered)

func _setup_interactables() -> void:
	# Porta principal
	main_door.connect("body_entered", callable(self, "_on_door_body_entered").bind("main_door"))
	main_door.connect("body_exited", callable(self, "_on_door_body_exited").bind("main_door"))

	# Chave da casa
	house_key.connect("body_entered", callable(self, "_on_key_body_entered"))
	house_key.connect("body_exited", callable(self, "_on_key_body_exited"))

	# Bilhete de boas-vindas
	welcome_note.connect("body_entered", callable(self, "_on_note_body_entered"))
	welcome_note.connect("body_exited", callable(self, "_on_note_body_exited"))

func _restore_state() -> void:
	door_unlocked = GameManager.has_flag("entrance_door_unlocked")
	key_collected = GameManager.has_item("house_key")
	note_read = GameManager.has_read_document("welcome_note")

	if door_unlocked:
		door_sprite.play("open")
	else:
		door_sprite.play("closed")

	if key_collected:
		house_key.queue_free()
		house_key = null

	if note_read:
		welcome_note.queue_free()
		welcome_note = null

func setup_room(room_name: String) -> void:
	# Chamado pelo HouseManager ao carregar
	pass

func _on_door_body_entered(body: Node, door_id: String) -> void:
	if body.is_in_group("player"):
		if door_unlocked:
			body.get_interaction_data = callable(self, "_get_door_interaction_data").bind(true)
		else:
			body.get_interaction_data = callable(self, "_get_door_interaction_data").bind(false)

func _on_door_body_exited(body: Node, door_id: String) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_door_interaction_data(unlocked: bool) -> Dictionary:
	if unlocked:
		return {"action": "enter", "prompt": "Entrar na casa"}
	else:
		return {"action": "try_open", "prompt": "Tentar abrir (trancada)"}

func interact(action: String) -> bool:
	match action:
		"enter":
			_enter_house()
			return true
		"try_open":
			_try_open_door()
			return true
	return false

func _try_open_door() -> bool:
	if GameManager.has_item("house_key"):
		_unlock_door()
		return true
	else:
		UIManager.show_notification("A porta está trancada. Preciso de uma chave.", 3.0)
		AudioManager.play_sfx("door_locked", 0.7)
		GameManager.change_sanity(-2)
		return false

func _unlock_door() -> void:
	door_unlocked = true
	GameManager.add_flag("entrance_door_unlocked")
	door_sprite.play("open")
	AudioManager.play_sfx("key_turn", 0.8)
	AudioManager.play_sfx("door_creak", 0.6)
	UIManager.show_notification("A porta se abriu com um rangido.", 3.0)
	GameManager.remove_item("house_key")
	InventoryManager.remove_item("house_key")

	# Desbloquear sala de estar
	GameManager.add_flag("area_unlocked_living_room")
	HouseManager.force_unlock_area("living_room")

	# Objetivo completado
	ObjectiveManager.complete_objective("enter_house")

func _enter_house() -> void:
	# Transição para sala de estar
	HouseManager.teleport_player_to_room("living_room")

func _on_key_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_key_interaction_data")

func _on_key_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_key_interaction_data() -> Dictionary:
	return {"action": "pickup", "prompt": "Pegar Chave da Casa"}

func interact_key(action: String) -> bool:
	if action == "pickup":
		_pickup_key()
		return true
	return false

func _pickup_key() -> void:
	if key_collected:
		return

	key_collected = true
	InventoryManager.add_item("house_key")
	AudioManager.play_sfx("pickup_item", 0.7)
	UIManager.show_notification("Chave da Casa obtida!", 3.0, "item")

	# Efeito visual
	var tween = house_key.create_tween()
	tween.tween_property(house_key, "modulate:a", 0.0, 0.3)
	tween.tween_property(house_key, "scale", Vector2(0.1, 0.1), 0.3)
	tween.finished.connect(house_key.queue_free.bind)

	house_key = null

	# Objetivo
	ObjectiveManager.complete_objective("arrive_at_house")

func _on_note_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_note_interaction_data")

func _on_note_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_note_interaction_data() -> Dictionary:
	return {"action": "read", "prompt": "Ler bilhete"}

func interact_note(action: String) -> bool:
	if action == "read":
		_read_note()
		return true
	return false

func _read_note() -> void:
	if note_read:
		return

	note_read = true
	GameManager.read_document("welcome_note")
	UIManager.show_document("welcome_note")
	AudioManager.play_sfx("read_paper", 0.6)

	# Efeito visual
	var tween = welcome_note.create_tween()
	tween.tween_property(welcome_note, "modulate:a", 0.0, 0.5)
	tween.finished.connect(welcome_note.queue_free.bind)

	welcome_note = null

	# Disparar evento narrativo
	NarrativeManager.trigger_custom_event("first_footsteps")

func _on_room_exit_entered(body: Node) -> void:
	if body.is_in_group("player"):
		# Transição suave para corredor
		pass

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
