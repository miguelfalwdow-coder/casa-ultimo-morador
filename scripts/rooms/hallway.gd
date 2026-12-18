extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var note_hallway: Area2D = %NoteHallway
@onready var to_living_room: Area2D = %ToLivingRoom
@onready var to_kitchen: Area2D = %ToKitchen
@onready var to_master_bedroom: Area2D = %ToMasterBedroom
@onready var to_hallway2: Area2D = %ToHallway2

var note_read: bool = false
var is_hallway_1: bool = true  # Diferenciar hallway_1 de hallway_2

func _ready() -> void:
	# Determinar qual corredor baseado no nome
	is_hallway_1 = name == "Hallway1Room" or name == "Hallway_1"

	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	if is_hallway_1:
		to_living_room.body_entered.connect(_on_living_room_entered)
		to_kitchen.body_entered.connect(_on_kitchen_entered)
		to_master_bedroom.body_entered.connect(_on_master_bedroom_entered)
		to_hallway2.body_entered.connect(_on_hallway2_entered)
	else:
		# Hallway 2 tem conexões diferentes
		to_living_room.body_entered.connect(_on_hallway1_entered)
		to_kitchen.body_entered.connect(_on_kitchen_entered)
		to_master_bedroom.body_entered.connect(_on_bathroom_entered)
		to_hallway2.body_entered.connect(_on_elias_bedroom_entered)

func _setup_interactables() -> void:
	if note_hallway:
		note_hallway.body_entered.connect(_on_note_entered)
		note_hallway.body_exited.connect(_on_note_exited)

func _restore_state() -> void:
	note_read = GameManager.has_read_document("hallway_note")
	if note_read and note_hallway:
		note_hallway.queue_free()
		note_hallway = null

func setup_room(room_name: String) -> void:
	pass

# ===== BILHETE NO CORREDOR =====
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
	GameManager.read_document("hallway_note")
	UIManager.show_document("hallway_note")
	AudioManager.play_sfx("read_paper", 0.6)

	var tween = note_hallway.create_tween()
	tween.tween_property(note_hallway, "modulate:a", 0.0, 0.5)
	tween.finished.connect(note_hallway.queue_free.bind)
	note_hallway = null

# ===== TRIGGERS HALLWAY 1 =====
func _on_living_room_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("living_room")

func _on_kitchen_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("kitchen")

func _on_master_bedroom_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("master_bedroom")

func _on_hallway2_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_2")

# ===== TRIGGERS HALLWAY 2 =====
func _on_hallway1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_1")

func _on_bathroom_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("bathroom")

func _on_elias_bedroom_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("elias_bedroom")

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
