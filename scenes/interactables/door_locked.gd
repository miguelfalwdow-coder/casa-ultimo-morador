extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var interaction_area: Area2D = %InteractionArea
@onready var prompt_label: Label = %InteractionArea/Label
@onready var lock_icon: TextureRect = %LockIcon
@onready var audio: AudioStreamPlayer2D = %AudioPlayer

var door_id: String = ""
var required_key: String = ""
var required_keys: Array[String] = []  # Para portas que precisam de múltiplas chaves
var puzzle_id: String = ""  # Porta abre ao resolver puzzle
var permanently_locked: bool = false
var unlocked: bool = false
var player_near: bool = false

func _ready() -> void:
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

func setup(door_id_param: String, key_id: String = "", keys: Array[String] = [], puzzle: String = "", perm_locked: bool = false) -> void:
	door_id = door_id_param
	required_key = key_id
	required_keys = keys
	puzzle_id = puzzle
	permanently_locked = perm_locked
	unlocked = false

	lock_icon.visible = true
	_update_prompt()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = true
		prompt_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = false
		prompt_label.visible = false

func _update_prompt() -> void:
	if unlocked:
		prompt_label.text = "[E] Abrir"
		prompt_label.font_color = Color(0.5, 1, 0.5, 1)
		lock_icon.modulate = Color(0.5, 1, 0.5, 1)
	elif permanently_locked:
		prompt_label.text = "[Selada] Não pode ser aberta"
		prompt_label.font_color = Color(0.6, 0.4, 0.6, 1)
		lock_icon.modulate = Color(0.6, 0.4, 0.6, 1)
	elif required_keys.size() > 0:
		var missing = []
		for key in required_keys:
			if not InventoryManager.has_item(key):
				missing.append(InventoryManager.get_item_display_name(key))

		if missing.empty():
			prompt_label.text = "[E] Usar chaves"
			prompt_label.font_color = Color(0.5, 0.8, 1, 1)
			lock_icon.modulate = Color(0.5, 0.8, 1, 1)
		else:
			prompt_label.text = "[Fechada] Faltam: %s" % ", ".join(missing)
			prompt_label.font_color = Color(1, 0.5, 0.5, 1)
			lock_icon.modulate = Color(1, 0.5, 0.5, 1)
	elif required_key != "":
		var has_key = InventoryManager.has_item(required_key)
		if has_key:
			prompt_label.text = "[E] Usar %s" % InventoryManager.get_item_display_name(required_key)
			prompt_label.font_color = Color(0.5, 0.8, 1, 1)
			lock_icon.modulate = Color(0.5, 0.8, 1, 1)
		else:
			prompt_label.text = "[Fechada] Requer: %s" % InventoryManager.get_item_display_name(required_key)
			prompt_label.font_color = Color(1, 0.5, 0.5, 1)
			lock_icon.modulate = Color(1, 0.5, 0.5, 1)
	elif puzzle_id != "":
		if PuzzleManager.is_puzzle_solved(puzzle_id):
			prompt_label.text = "[E] Abrir (Mecanismo ativado)"
			prompt_label.font_color = Color(0.5, 1, 0.5, 1)
			lock_icon.modulate = Color(0.5, 1, 0.5, 1)
		else:
			prompt_label.text = "[Travada] Mecanismo não ativado"
			prompt_label.font_color = Color(1, 0.5, 0.5, 1)
			lock_icon.modulate = Color(1, 0.5, 0.5, 1)

func _unhandled_input(event: InputEvent) -> void:
	if not player_near or not InputManager.is_action_just_pressed("interact"):
		return

	if permanently_locked:
		AudioManager.play_sfx("door_locked", 0.7)
		UIManager.show_hint("Esta porta está permanentemente selada.", 3.0, "danger")
		return

	if unlocked:
		_open_door()
		return

	# Verificar chaves múltiplas
	if required_keys.size() > 0:
		var all_have = true
		for key in required_keys:
			if not InventoryManager.has_item(key):
				all_have = false
				break

		if all_have:
			for key in required_keys:
				InventoryManager.remove_item(key, 1)
			_unlock()
		else:
			AudioManager.play_sfx("door_locked", 0.7)
		return

	# Verificar chave única
	if required_key != "":
		if InventoryManager.has_item(required_key):
			InventoryManager.remove_item(required_key, 1)
			_unlock()
		else:
			AudioManager.play_sfx("door_locked", 0.7)
		return

	# Verificar puzzle
	if puzzle_id != "":
		if PuzzleManager.is_puzzle_solved(puzzle_id):
			_unlock()
		else:
			AudioManager.play_sfx("door_locked", 0.7)
			UIManager.show_hint("O mecanismo não foi ativado ainda.", 3.0, "puzzle")
		return

	AudioManager.play_sfx("door_locked", 0.7)

func _unlock() -> void:
	unlocked = true
	audio.play()
	UIManager.show_notification("A porta se destranca!", 3.0, "success")
	_update_prompt()

	# Abrir automaticamente após destrancar
	call_deferred("_open_door")

func _open_door() -> void:
	sprite.play("open")
	collision.disabled = true
	interaction_area.monitoring = false

	# Emitir sinal para mudança de sala se necessário
	if has_signal("door_opened"):
		emit_signal("door_opened", door_id)

func unlock_by_puzzle(puzzle: String) -> void:
	if puzzle_id == puzzle:
		unlocked = true
		_update_prompt()
		_open_door()

func force_unlock() -> void:
	unlocked = true
	permanently_locked = false
	_update_prompt()

func save_state() -> Dictionary:
	return {
		"door_id": door_id,
		"unlocked": unlocked
	}

func load_state(data: Dictionary) -> void:
	unlocked = data.get("unlocked", false)
	if unlocked:
		_open_door()
	else:
		_update_prompt()