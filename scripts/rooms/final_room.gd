extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var altar_interact: Area2D = %AltarInteract
@onready var chair_interact: Area2D = %ChairInteract
@onready var exit_door: Area2D = %ExitDoor
@onready var exit_door_sprite: AnimatedSprite2D = %ExitDoor/Sprite
@onready var choice1: Area2D = %EndingChoice1
@onready var choice1_label: Label = %EndingChoice1/Label
@onready var choice2: Area2D = %EndingChoice2
@onready var choice2_label: Label = %EndingChoice2/Label
@onready var choice3: Area2D = %EndingChoice3
@onready var choice3_label: Label = %EndingChoice3/Label
@onready var ritual_candles: Sprite2D = %Decorations/CandlesRitual
@onready var salt_circle: Sprite2D = %Decorations/SaltCircle
@onready var altar_light: Light2D = %Lighting/AltarLight
@onready var to_hallway1: Area2D = %ToHallway1

var choices_revealed: bool = false
var ritual_prepared: bool = false
var door_unlocked: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway1.body_entered.connect(_on_hallway1_entered)

func _setup_interactables() -> void:
	altar_interact.body_entered.connect(_on_altar_entered)
	altar_interact.body_exited.connect(_on_altar_exited)

	chair_interact.body_entered.connect(_on_chair_entered)
	chair_interact.body_exited.connect(_on_chair_exited)

	exit_door.body_entered.connect(_on_exit_door_entered)
	exit_door.body_exited.connect(_on_exit_door_exited)

	choice1.body_entered.connect(_on_choice1_entered)
	choice1.body_exited.connect(_on_choice1_exited)

	choice2.body_entered.connect(_on_choice2_entered)
	choice2.body_exited.connect(_on_choice2_exited)

	choice3.body_entered.connect(_on_choice3_entered)
	choice3.body_exited.connect(_on_choice3_exited)

func _restore_state() -> void:
	ritual_prepared = GameManager.has_flag("ritual_prepared")
	door_unlocked = GameManager.has_flag("final_door_unlocked")
	choices_revealed = GameManager.has_flag("ending_choices_revealed")

	if ritual_prepared:
		ritual_candles.visible = true
		salt_circle.visible = true
		altar_light.enabled = true
		_start_ritual_effects()

	if door_unlocked:
		exit_door_sprite.play("open")
	else:
		exit_door_sprite.play("closed")

	if choices_revealed:
		_reveal_choices()

func setup_room(room_name: String) -> void:
	pass

func _start_ritual_effects() -> void:
	# Efeito pulsante no círculo de sal
	var tween = salt_circle.create_tween()
	tween.set_loops()
	tween.tween_property(salt_circle, "modulate:a", 0.5, 2.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(salt_circle, "modulate:a", 1.0, 2.0).set_trans(Tween.TRANS_SINE)

	# Velas piscando
	var tween2 = ritual_candles.create_tween()
	tween2.set_loops()
	tween2.tween_property(ritual_candles, "modulate:a", 0.7, 0.3).set_trans(Tween.TRANS_SINE)
	tween2.tween_property(ritual_candles, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE)

# ===== ALTAR =====
func _on_altar_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if ritual_prepared:
			body.get_interaction_data = callable(self, "_get_altar_interaction_prepared")
		else:
			body.get_interaction_data = callable(self, "_get_altar_interaction_empty")

func _on_altar_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_altar_interaction_empty() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar altar vazio"}

func _get_altar_interaction_prepared() -> Dictionary:
	return {"action": "activate_ritual", "prompt": "Ativar ritual final"}

func interact_altar(action: String) -> bool:
	match action:
		"examine":
			_examine_altar()
			return true
		"activate_ritual":
			_activate_final_ritual()
			return true
	return false

func _examine_altar() -> void:
	UIManager.show_notification("Um altar de pedra fria. Marcas de rituais antigos.", 3.0)
	GameManager.change_sanity(-2)

func _activate_final_ritual() -> void:
	if not choices_revealed:
		_reveal_choices()

# ===== CADEIRA =====
func _on_chair_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_chair_interaction")

func _on_chair_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_chair_interaction() -> Dictionary:
	return {"action": "sit", "prompt": "Sentar e pensar"}

func interact_chair(action: String) -> bool:
	if action == "sit":
		_sit_and_think()
		return true
	return false

func _sit_and_think() -> void:
	UIManager.show_notification("Você senta. O peso das decisões... Três caminhos. Um resultado.", 4.0)
	GameManager.change_sanity(5)
	AudioManager.play_sfx("heartbeat", 0.5)

	if not choices_revealed:
		callable(self, "_reveal_choices").call_deferred()

# ===== PORTA DE SAÍDA =====
func _on_exit_door_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if door_unlocked:
			body.get_interaction_data = callable(self, "_get_exit_door_interaction_open")
		else:
			body.get_interaction_data = callable(self, "_get_exit_door_interaction_locked")

func _on_exit_door_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_exit_door_interaction_locked() -> Dictionary:
	if GameManager.has_item("master_key"):
		return {"action": "unlock", "prompt": "Usar Chave Mestra"}
	else:
		return {"action": "try_open", "prompt": "Tentar abrir (trancada)"}

func _get_exit_door_interaction_open() -> Dictionary:
	return {"action": "exit", "prompt": "Sair da casa"}

func interact_exit_door(action: String) -> bool:
	match action:
		"try_open":
			UIManager.show_notification("Trancada. Preciso da Chave Mestra.", 2.0)
			AudioManager.play_sfx("door_locked", 0.7)
			return true
		"unlock":
			_unlock_exit_door()
			return true
		"exit":
			_exit_house()
			return true
	return false

func _unlock_exit_door() -> void:
	door_unlocked = true
	GameManager.add_flag("final_door_unlocked")
	exit_door_sprite.play("open")
	AudioManager.play_sfx("key_turn", 1.0)
	AudioManager.play_sfx("door_slam", 0.8)
	UIManager.show_notification("A porta principal se abre. A noite lá fora espera.", 4.0)

func _exit_house() -> void:
	# Final 1: A Fuga
	GameManager.trigger_ending(GameManager.EndingType.ESCAPE)
	SceneManager.go_to_ending(1)

# ===== ESCOLHAS FINAIS =====
func _reveal_choices() -> void:
	choices_revealed = true
	GameManager.add_flag("ending_choices_revealed")

	choice1_label.visible = true
	choice2_label.visible = true
	choice3_label.visible = true

	# Animação de revelação
	for choice in [choice1, choice2, choice3]:
		choice.scale = Vector2(0.1, 0.1)
		var tween = choice.create_tween()
		tween.tween_property(choice, "scale", Vector2(1, 1), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("secret_open", 0.8)
	AudioManager.play_music("revelation", 2.0)

	UIManager.show_notification("Três caminhos se revelam. Escolha seu destino.", 5.0, "important")

	# Notificar ObserverAI para confronto final
	ObserverAI.force_final_confrontation()

func _on_choice1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_choice1_interaction")

func _on_choice1_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_choice1_interaction() -> Dictionary:
	return {"action": "choose_escape", "prompt": "Escolher: FUGIR"}

func interact_choice1(action: String) -> bool:
	if action == "choose_escape":
		_choose_escape()
		return true
	return false

func _choose_escape() -> void:
	# Final 1: A Fuga
	GameManager.trigger_ending(GameManager.EndingType.ESCAPE)
	SceneManager.go_to_ending(1)

func _on_choice2_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_choice2_interaction")

func _on_choice2_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_choice2_interaction() -> Dictionary:
	# Verificar se tem todos os documentos para o final 2
	var has_all_docs = (GameManager.has_read_document("elias_diary_1") and
						GameManager.has_read_document("elias_diary_2") and
						GameManager.has_read_document("elias_diary_3") and
						GameManager.has_read_document("elias_letter") and
						GameManager.has_read_document("entity_research") and
						GameManager.has_read_document("ritual_notes"))

	if has_all_docs and GameManager.has_item("elias_pendant"):
		return {"action": "choose_truth", "prompt": "Escolher: DESCOBRIR A VERDADE"}
	else:
		return {"action": "choose_truth_locked", "prompt": "Descobrir a verdade (incompleto)"}

func interact_choice2(action: String) -> bool:
	match action:
		"choose_truth":
			_choose_truth()
			return true
		"choose_truth_locked":
			UIManager.show_notification("Você não reuniu todas as peças. Faltam documentos ou o pingente.", 3.0)
			return true
	return false

func _choose_truth() -> void:
	# Final 2: O Segredo de Elias
	GameManager.trigger_ending(GameManager.EndingType.ELIAS_SECRET)
	SceneManager.go_to_ending(2)

func _on_choice3_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_choice3_interaction")

func _on_choice3_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_choice3_interaction() -> Dictionary:
	return {"action": "choose_accept", "prompt": "Escolher: ACEITAR"}

func interact_choice3(action: String) -> bool:
	if action == "choose_accept":
		_choose_accept()
		return true
	return false

func _choose_accept() -> void:
	# Final 3: O Último Morador
	GameManager.trigger_ending(GameManager.EndingType.LAST_RESIDENT)
	SceneManager.go_to_ending(3)

# ===== TRIGGERS =====
func _on_hallway1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_1")

func is_mechanism() -> bool:
	return true

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return ritual_prepared
