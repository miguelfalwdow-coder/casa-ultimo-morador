extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var mirror_interact: Area2D = %MirrorInteract
@onready var bathtub_interact: Area2D = %BathtubInteract
@onready var sink_interact: Area2D = %SinkInteract
@onready var medicine_cabinet_interact: Area2D = %MedicineCabinetInteract
@onready var toilet_interact: Area2D = %ToiletInteract
@onready var mirror_light: Light2D = %Lighting/MirrorLight
@onready var to_hallway2: Area2D = %ToHallway2

var mirror_examined: bool = false
var mirror_secret_found: bool = false
var medicine_found: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway2.body_entered.connect(_on_hallway2_entered)

func _setup_interactables() -> void:
	mirror_interact.body_entered.connect(_on_mirror_entered)
	mirror_interact.body_exited.connect(_on_mirror_exited)

	bathtub_interact.body_entered.connect(_on_bathtub_entered)
	bathtub_interact.body_exited.connect(_on_bathtub_exited)

	sink_interact.body_entered.connect(_on_sink_entered)
	sink_interact.body_exited.connect(_on_sink_exited)

	medicine_cabinet_interact.body_entered.connect(_on_cabinet_entered)
	medicine_cabinet_interact.body_exited.connect(_on_cabinet_exited)

	toilet_interact.body_entered.connect(_on_toilet_entered)
	toilet_interact.body_exited.connect(_on_toilet_exited)

func _restore_state() -> void:
	mirror_examined = GameManager.has_flag("bathroom_mirror_examined")
	mirror_secret_found = GameManager.has_discovered_secret("mirror_secret")
	medicine_found = GameManager.has_item("sanity_pills") and GameManager.has_flag("bathroom_medicine_found")

	if mirror_examined:
		mirror_light.enabled = true

func setup_room(room_name: String) -> void:
	pass

# ===== ESPELHO =====
func _on_mirror_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_mirror_interaction")

func _on_mirror_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_mirror_interaction() -> Dictionary:
	if mirror_examined:
		return {"action": "examine", "prompt": "Olhar no espelho"}
	else:
		return {"action": "examine_first", "prompt": "Olhar no espelho"}

func interact_mirror(action: String) -> bool:
	match action:
		"examine_first":
			_examine_mirror_first()
			return true
		"examine":
			_examine_mirror()
			return true
	return false

func _examine_mirror_first() -> void:
	mirror_examined = true
	GameManager.add_flag("bathroom_mirror_examined")
	mirror_light.enabled = true

	# Evento narrativo importante - o reflexo está errado
	AudioManager.play_sfx("entity_whisper", 0.6)
	GameManager.change_sanity(-10)
	UIManager.show_notification("Meu reflexo... não piscou quando eu pisquei.", 4.0)
	NarrativeManager.trigger_custom_event("mirror_reflection")

	# Chance de jumpscare leve
	if randf() < 0.3:
		callable(self, "_mirror_jumpscare").call_deferred()

func _examine_mirror() -> void:
	if not mirror_secret_found:
		# Segredo: algo escrito no espelho com vapor
		mirror_secret_found = true
		GameManager.discover_secret("mirror_secret")
		UIManager.show_notification("Há algo escrito no vapor: 'ELE TE VÊ'", 4.0, "secret")
		AudioManager.play_sfx("scratch_wall", 0.6)
		secret_found.emit("mirror_secret")
	else:
		UIManager.show_notification("Meu reflexo me observa. Ou eu o observo?", 2.0)
		GameManager.change_sanity(-3)

func _mirror_jumpscare() -> void:
	AudioManager.play_entity_sfx("entity_scream", 0.8)
	UIManager.apply_screen_effect("jumpscare_flash", 0.5)
	UIManager.apply_screen_effect("screen_shake", 0.5)
	GameManager.change_sanity(-15)

# ===== BANHEIRA =====
func _on_bathtub_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_bathtub_interaction")

func _on_bathtub_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_bathtub_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar banheira"}

func interact_bathtub(action: String) -> bool:
	if action == "examine":
		_examine_bathtub()
		return true
	return false

func _examine_bathtub() -> void:
	UIManager.show_notification("Banheira velha. Manchas escuras no fundo. Água parada?", 3.0)
	GameManager.change_sanity(-2)

	# Som de gotejo
	AudioManager.play_sfx("water_drip", 0.5)

# ===== PIA =====
func _on_sink_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_sink_interaction")

func _on_sink_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_sink_interaction() -> Dictionary:
	return {"action": "use", "prompt": "Lavar rosto"}

func interact_sink(action: String) -> bool:
	if action == "use":
		_use_sink()
		return true
	return false

func _use_sink() -> void:
	UIManager.show_notification("A água está gelada. Ajuda a clarear a mente.", 2.0)
	GameManager.change_sanity(5)
	AudioManager.play_sfx("water_drip", 0.7)

# ===== ARMÁRIO DE REMEDIOS =====
func _on_cabinet_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_cabinet_interaction")

func _on_cabinet_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_cabinet_interaction() -> Dictionary:
	if medicine_found:
		return {"action": "examine", "prompt": "Examinar armário"}
	else:
		return {"action": "open", "prompt": "Abrir armário"}

func interact_cabinet(action: String) -> bool:
	match action:
		"open":
			_open_cabinet()
			return true
		"examine":
			_examine_cabinet()
			return true
	return false

func _open_cabinet() -> void:
	medicine_found = true
	GameManager.add_flag("bathroom_medicine_found")
	InventoryManager.add_item("sanity_pills", 2)
	AudioManager.play_sfx("pickup_item", 0.7)
	UIManager.show_notification("Encontrou comprimidos calmantes! (x2)", 3.0, "item")

func _examine_cabinet() -> void:
	UIManager.show_notification("Vazio. Já peguei o que tinha.", 2.0)

# ===== VASO SANITÁRIO =====
func _on_toilet_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_toilet_interaction")

func _on_toilet_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_toilet_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar"}

func interact_toilet(action: String) -> bool:
	if action == "examine":
		_examine_toilet()
		return true
	return false

func _examine_toilet() -> void:
	UIManager.show_notification("Melhor não.", 1.5)
	GameManager.change_sanity(-1)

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
