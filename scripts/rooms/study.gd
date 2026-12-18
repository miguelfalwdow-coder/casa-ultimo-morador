extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var desk_interact: Area2D = %DeskInteract
@onready var desk_diary2: Area2D = %DeskDiary2
@onready var desk_diary3: Area2D = %DeskDiary3
@onready var desk_letter: Area2D = %DeskLetter
@onready var file_cabinet_interact: Area2D = %FileCabinetInteract
@onready var bookshelf_puzzle: Area2D = %BookshelfPuzzle
@onready var basement_key: Area2D = %BasementKey
@onready var basement_key_sprite: AnimatedSprite2D = %BasementKey/Sprite
@onready var desk_lamp: Light2D = %Lighting/DeskLamp
@onready var to_living_room: Area2D = %ToLivingRoom

var diary2_collected: bool = false
var diary3_collected: bool = false
var letter_collected: bool = false
var lamp_on: bool = false
var bookshelf_puzzle_solved: bool = false
var key_revealed: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_living_room.body_entered.connect(_on_living_room_entered)

func _setup_interactables() -> void:
	desk_interact.body_entered.connect(_on_desk_entered)
	desk_interact.body_exited.connect(_on_desk_exited)

	desk_diary2.body_entered.connect(_on_diary2_entered)
	desk_diary2.body_exited.connect(_on_diary2_exited)

	desk_diary3.body_entered.connect(_on_diary3_entered)
	desk_diary3.body_exited.connect(_on_diary3_exited)

	desk_letter.body_entered.connect(_on_letter_entered)
	desk_letter.body_exited.connect(_on_letter_exited)

	file_cabinet_interact.body_entered.connect(_on_cabinet_entered)
	file_cabinet_interact.body_exited.connect(_on_cabinet_exited)

	bookshelf_puzzle.body_entered.connect(_on_bookshelf_entered)
	bookshelf_puzzle.body_exited.connect(_on_bookshelf_exited)

	basement_key.body_entered.connect(_on_key_entered)
	basement_key.body_exited.connect(_on_key_exited)

func _restore_state() -> void:
	diary2_collected = GameManager.has_item("elias_diary_2")
	diary3_collected = GameManager.has_item("elias_diary_3")
	letter_collected = GameManager.has_item("elias_letter")
	lamp_on = GameManager.has_flag("study_lamp_on")
	bookshelf_puzzle_solved = GameManager.has_flag("study_bookshelf_puzzle")
	key_revealed = GameManager.has_flag("basement_key_revealed")

	if diary2_collected and desk_diary2:
		desk_diary2.queue_free()
		desk_diary2 = null

	if diary3_collected and desk_diary3:
		desk_diary3.queue_free()
		desk_diary3 = null

	if letter_collected and desk_letter:
		desk_letter.queue_free()
		desk_letter = null

	if lamp_on:
		desk_lamp.enabled = true

	if key_revealed and basement_key:
		basement_key_sprite.visible = true
	else:
		basement_key_sprite.visible = false

func setup_room(room_name: String) -> void:
	pass

# ===== ESCRIVANINHA =====
func _on_desk_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_desk_interaction")

func _on_desk_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_desk_interaction() -> Dictionary:
	if not lamp_on:
		return {"action": "turn_on_lamp", "prompt": "Acender abajur"}
	else:
		return {"action": "examine", "prompt": "Examinar escrivaninha"}

func interact_desk(action: String) -> bool:
	match action:
		"turn_on_lamp":
			_turn_on_lamp()
			return true
		"examine":
			_examine_desk()
			return true
	return false

func _turn_on_lamp() -> void:
	lamp_on = true
	GameManager.add_flag("study_lamp_on")
	desk_lamp.enabled = true
	AudioManager.play_sfx("switch_click", 0.5)
	UIManager.show_notification("A luz amarelada ilumina a escrivaninha.", 2.0)

func _examine_desk() -> void:
	UIManager.show_notification("Papéis espalhados, canetas secas. Uma vida de trabalho.", 2.0)

# ===== DIÁRIO 2 =====
func _on_diary2_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_diary2_interaction")

func _on_diary2_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_diary2_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler Diário - Entrada 2"}

func interact_diary2(action: String) -> bool:
	if action == "read":
		_read_diary2()
		return true
	return false

func _read_diary2() -> void:
	if diary2_collected:
		return

	diary2_collected = true
	InventoryManager.add_item("elias_diary_2")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Diário de Elias - Entrada 2 obtido!", 3.0, "item")

	var tween = desk_diary2.create_tween()
	tween.tween_property(desk_diary2, "modulate:a", 0.0, 0.3)
	tween.finished.connect(desk_diary2.queue_free.bind)
	desk_diary2 = null

	ObjectiveManager.complete_objective("read_second_diary")
	NarrativeManager.trigger_custom_event("elias_voice")

# ===== DIÁRIO 3 =====
func _on_diary3_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_diary3_interaction")

func _on_diary3_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_diary3_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler Diário - Entrada 3"}

func interact_diary3(action: String) -> bool:
	if action == "read":
		_read_diary3()
		return true
	return false

func _read_diary3() -> void:
	if diary3_collected:
		return

	diary3_collected = true
	InventoryManager.add_item("elias_diary_3")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Diário de Elias - Entrada 3 obtido!", 3.0, "item")

	var tween = desk_diary3.create_tween()
	tween.tween_property(desk_diary3, "modulate:a", 0.0, 0.3)
	tween.finished.connect(desk_diary3.queue_free.bind)
	desk_diary3 = null

	ObjectiveManager.complete_objective("find_third_diary")
	NarrativeManager.trigger_custom_event("writing_appears")

# ===== CARTA =====
func _on_letter_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_letter_interaction")

func _on_letter_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_letter_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler Carta de Elias"}

func interact_letter(action: String) -> bool:
	if action == "read":
		_read_letter()
		return true
	return false

func _read_letter() -> void:
	if letter_collected:
		return

	letter_collected = true
	InventoryManager.add_item("elias_letter")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Carta de Elias obtida!", 3.0, "item")

	var tween = desk_letter.create_tween()
	tween.tween_property(desk_letter, "modulate:a", 0.0, 0.3)
	tween.finished.connect(desk_letter.queue_free.bind)
	desk_letter = null

	ObjectiveManager.complete_objective("find_hidden_letter")

# ===== ARQUIVO METÁLICO =====
func _on_cabinet_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if bookshelf_puzzle_solved:
			body.get_interaction_data = callable(self, "_get_cabinet_interaction_open")
		else:
			body.get_interaction_data = callable(self, "_get_cabinet_interaction_locked")

func _on_cabinet_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_cabinet_interaction_locked() -> Dictionary:
	return {"action": "try_open", "prompt": "Tentar abrir (trancado)"}

func _get_cabinet_interaction_open() -> Dictionary:
	return {"action": "open", "prompt": "Abrir arquivo"}

func interact_cabinet(action: String) -> bool:
	match action:
		"try_open":
			UIManager.show_notification("O arquivo está trancado. Precisa de uma combinação.", 2.0)
			AudioManager.play_sfx("door_locked", 0.5)
			return true
		"open":
			_open_cabinet()
			return true
	return false

func _open_cabinet() -> void:
	if not key_revealed:
		key_revealed = true
		GameManager.add_flag("basement_key_revealed")
		basement_key_sprite.visible = true

		# Animação de revelação
		var tween = basement_key_sprite.create_tween()
		basement_key_sprite.scale = Vector2(0.1, 0.1)
		tween.tween_property(basement_key_sprite, "scale", Vector2(1.5, 1.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		AudioManager.play_sfx("secret_open", 0.8)
		UIManager.show_notification("A gaveta secreta se abriu! A Chave do Porão está lá.", 4.0, "item")
		secret_found.emit("basement_key_hidden")

# ===== PUZZLE DA ESTANTE =====
func _on_bookshelf_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if bookshelf_puzzle_solved:
			body.get_interaction_data = callable(self, "_get_bookshelf_interaction_solved")
		else:
			body.get_interaction_data = callable(self, "_get_bookshelf_interaction_puzzle")

func _on_bookshelf_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_bookshelf_interaction_puzzle() -> Dictionary:
	return {"action": "solve_puzzle", "prompt": "Resolver puzzle dos livros"}

func _get_bookshelf_interaction_solved() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar estante"}

func interact_bookshelf(action: String) -> bool:
	match action:
		"solve_puzzle":
			_solve_bookshelf_puzzle()
			return true
		"examine":
			_examine_bookshelf()
			return true
	return false

func _solve_bookshelf_puzzle() -> void:
	if bookshelf_puzzle_solved:
		return

	# Puzzle: ordem dos livros baseada no diário
	# Abrir UI de puzzle
	UIManager.show_ui("puzzle_bookshelf")

	# Por simplicidade, auto-resolver se tiver lido os diários
	if GameManager.has_read_document("elias_diary_2") and GameManager.has_read_document("elias_diary_3"):
		_complete_bookshelf_puzzle()
	else:
		UIManager.show_notification("Preciso de mais pistas para resolver isso.", 3.0)

func _complete_bookshelf_puzzle() -> void:
	bookshelf_puzzle_solved = true
	GameManager.add_flag("study_bookshelf_puzzle")
	GameManager.solve_puzzle("study_desk_puzzle")
	AudioManager.play_sfx("puzzle_solve", 0.8)
	UIManager.show_notification("Um click mecânico ecoa do arquivo metálico.", 3.0, "success")
	puzzle_solved.emit("study_desk_puzzle")

func _examine_bookshelf() -> void:
	UIManager.show_notification("Livros de ocultismo, física, diários. Um espaço vazio na prateleira superior.", 3.0)

# ===== CHAVE DO PORÃO =====
func _on_key_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_key_interaction")

func _on_key_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_key_interaction() -> Dictionary:
	return {"action": "pickup", "prompt": "Pegar Chave do Porão"}

func interact_key(action: String) -> bool:
	if action == "pickup":
		_pickup_key()
		return true
	return false

func _pickup_key() -> void:
	if GameManager.has_item("basement_key"):
		return

	InventoryManager.add_item("basement_key")
	AudioManager.play_sfx("pickup_item", 0.7)
	UIManager.show_notification("Chave do Porão obtida!", 3.0, "item")

	var tween = basement_key.create_tween()
	tween.tween_property(basement_key, "modulate:a", 0.0, 0.3)
	tween.tween_property(basement_key, "scale", Vector2(0.1, 0.1), 0.3)
	tween.finished.connect(basement_key.queue_free.bind)
	basement_key = null

	ObjectiveManager.complete_objective("find_basement_key")

# ===== TRIGGERS =====
func _on_living_room_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("living_room")

func is_mechanism() -> bool:
	return true

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
