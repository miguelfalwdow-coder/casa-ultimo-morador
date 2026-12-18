extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var fridge_interact: Area2D = %FridgeInteract
@onready var counter_interact: Area2D = %CounterInteract
@onready var stove_interact: Area2D = %StoveInteract
@onready var table_interact: Area2D = %TableInteract
@onready var basement_door: Area2D = %BasementDoor
@onready var basement_door_sprite: AnimatedSprite2D = %BasementDoor/Sprite
@onready var note_on_fridge: Area2D = %NoteOnFridge
@onready var to_hallway2: Area2D = %ToHallway2

var fridge_opened: bool = false
var note_read: bool = false
var basement_unlocked: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway2.body_entered.connect(_on_hallway2_entered)

func _setup_interactables() -> void:
	fridge_interact.body_entered.connect(_on_fridge_entered)
	fridge_interact.body_exited.connect(_on_fridge_exited)

	counter_interact.body_entered.connect(_on_counter_entered)
	counter_interact.body_exited.connect(_on_counter_exited)

	stove_interact.body_entered.connect(_on_stove_entered)
	stove_interact.body_exited.connect(_on_stove_exited)

	table_interact.body_entered.connect(_on_table_entered)
	table_interact.body_exited.connect(_on_table_exited)

	basement_door.body_entered.connect(_on_basement_door_entered)
	basement_door.body_exited.connect(_on_basement_door_exited)

	note_on_fridge.body_entered.connect(_on_note_entered)
	note_on_fridge.body_exited.connect(_on_note_exited)

func _restore_state() -> void:
	fridge_opened = GameManager.has_flag("kitchen_fridge_opened")
	note_read = GameManager.has_read_document("kitchen_note")
	basement_unlocked = GameManager.has_flag("basement_unlocked")

	if basement_unlocked:
		basement_door_sprite.play("open")
	else:
		basement_door_sprite.play("closed")

	if note_read and note_on_fridge:
		note_on_fridge.queue_free()
		note_on_fridge = null

func setup_room(room_name: String) -> void:
	pass

# ===== GELADEIRA =====
func _on_fridge_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_fridge_interaction")

func _on_fridge_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_fridge_interaction() -> Dictionary:
	if fridge_opened:
		return {"action": "examine", "prompt": "Examinar geladeira"}
	else:
		return {"action": "open", "prompt": "Abrir geladeira"}

func interact_fridge(action: String) -> bool:
	match action:
		"open":
			_open_fridge()
			return true
		"examine":
			_examine_fridge()
			return true
	return false

func _open_fridge() -> void:
	fridge_opened = true
	GameManager.add_flag("kitchen_fridge_opened")
	AudioManager.play_sfx("door_open", 0.6)
	UIManager.show_notification("A geladeira está vazia, exceto por um pote de geleia vencido.", 3.0)

	# Evento sobrenatural aleatório
	if randf() < 0.3:
		callable(self, "_trigger_fridge_event").call_deferred()

func _examine_fridge() -> void:
	UIManager.show_notification("Geladeira velha. O motor ainda ronca baixinho.", 2.0)

func _trigger_fridge_event() -> void:
	# Evento: algo cai lá dentro
	AudioManager.play_sfx("object_move", 0.7)
	AudioManager.play_sfx("glass_break", 0.4)
	UIManager.apply_screen_effect("screen_shake", 0.3)
	GameManager.change_sanity(-5)
	UIManager.show_notification("Algo caiu lá dentro... mas a geladeira estava vazia.", 3.0)

# ===== BALCÃO =====
func _on_counter_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_counter_interaction")

func _on_counter_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_counter_interaction() -> Dictionary:
	return {"action": "search", "prompt": "Revistar balcão"}

func interact_counter(action: String) -> bool:
	if action == "search":
		_search_counter()
		return true
	return false

func _search_counter() -> void:
	# Encontrar faca ou item
	if not GameManager.has_item("matchbox") and randf() < 0.4:
		InventoryManager.add_item("matchbox")
		UIManager.show_notification("Encontrou uma caixa de fósforos!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Apenas migalhas e manchas antigas.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

# ===== FOGÃO =====
func _on_stove_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_stove_interaction")

func _on_stove_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_stove_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar fogão"}

func interact_stove(action: String) -> bool:
	if action == "examine":
		_examine_stove()
		return true
	return false

func _examine_stove() -> void:
	UIManager.show_notification("Fogão a gás antigo. Uma panela queimada ainda está no fogo.", 2.0)
	GameManager.change_sanity(-2)

	# Chance de evento sobrenatural
	if randf() < 0.2:
		callable(self, "_stove_supernatural").call_deferred()

func _stove_supernatural() -> void:
	AudioManager.play_sfx("entity_whisper", 0.5)
	UIManager.show_notification("Por um segundo, a chama formou um rosto.", 3.0)
	GameManager.change_sanity(-8)

# ===== MESA =====
func _on_table_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_table_interaction")

func _on_table_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_table_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar mesa"}

func interact_table(action: String) -> bool:
	if action == "examine":
		_examine_table()
		return true
	return false

func _examine_table() -> void:
	UIManager.show_notification("Toalha de mesa rasgada. Marcas de garras na madeira?", 3.0)
	GameManager.change_sanity(-3)

# ===== PORTA DO PORÃO =====
func _on_basement_door_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if basement_unlocked:
			body.get_interaction_data = callable(self, "_get_basement_door_interaction").bind(true)
		else:
			body.get_interaction_data = callable(self, "_get_basement_door_interaction").bind(false)

func _on_basement_door_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_basement_door_interaction(unlocked: bool) -> Dictionary:
	if unlocked:
		return {"action": "enter", "prompt": "Descer ao porão"}
	else:
		return {"action": "try_open", "prompt": "Tentar abrir (trancada)"}

func interact_basement_door(action: String) -> bool:
	match action:
		"enter":
			_enter_basement()
			return true
		"try_open":
			_try_open_basement()
			return true
	return false

func _try_open_basement() -> bool:
	if GameManager.has_item("basement_key"):
		_unlock_basement()
		return true
	else:
		UIManager.show_notification("A porta do porão está trancada. Preciso da chave.", 3.0)
		AudioManager.play_sfx("door_locked", 0.7)
		GameManager.change_sanity(-2)
		return false

func _unlock_basement() -> void:
	basement_unlocked = true
	GameManager.add_flag("basement_unlocked")
	basement_door_sprite.play("open")
	AudioManager.play_sfx("key_turn", 0.8)
	AudioManager.play_sfx("door_creak", 0.6)
	UIManager.show_notification("A porta do porão range ao abrir. Um cheiro de umidade sobe.", 4.0)
	GameManager.remove_item("basement_key")
	InventoryManager.remove_item("basement_key")

	# Desbloquear porão
	GameManager.add_flag("area_unlocked_basement")
	HouseManager.force_unlock_area("basement")

	ObjectiveManager.complete_objective("find_basement_key")

func _enter_basement() -> void:
	HouseManager.teleport_player_to_room("basement")

# ===== BILHETE NA GELADEIRA =====
func _on_note_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_note_interaction")

func _on_note_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_note_interaction() -> Dictionary:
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
	GameManager.read_document("kitchen_note")
	UIManager.show_document("kitchen_note")
	AudioManager.play_sfx("read_paper", 0.6)

	var tween = note_on_fridge.create_tween()
	tween.tween_property(note_on_fridge, "modulate:a", 0.0, 0.5)
	tween.finished.connect(note_on_fridge.queue_free.bind)
	note_on_fridge = null

# ===== TRIGGERS =====
func _on_hallway2_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_2")

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
