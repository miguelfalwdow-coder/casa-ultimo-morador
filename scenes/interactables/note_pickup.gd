extends Area2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var label: Label = %InteractionLabel
@onready var glow: CanvasModulate = %GlowEffect
@onready var audio: AudioStreamPlayer2D = %AudioPlayer

var document_id: String = ""
var read: bool = false
var float_tween: Tween = nil

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_start_float_animation()
	_start_glow_pulse()

func setup(doc_id: String) -> void:
	document_id = doc_id

	var doc_data = NarrativeManager.get_document_data(doc_id)
	if doc_data.has("pickup_sprite"):
		sprite.sprite_frames = load(doc_data.pickup_sprite)
		sprite.play("idle")

func _start_float_animation() -> void:
	float_tween = create_tween()
	float_tween.set_loops()
	float_tween.tween_property(self, "position:y", position.y - 5, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	float_tween.tween_property(self, "position:y", position.y + 5, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_glow_pulse() -> void:
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(glow, "color:a", 0.2, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(glow, "color:a", 0.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not read:
		label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not label.visible or read or not InputManager.is_action_just_pressed("interact"):
		return

	_read_document()

func _read_document() -> void:
	read = true
	label.visible = false

	if float_tween:
		float_tween.kill()

	# Efeito visual
	var collect_tween = create_tween()
	collect_tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	collect_tween.tween_property(self, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	audio.play()

	# Abrir visualizador de documento
	UIManager.show_document(document_id)

	# Marcar como lido no sistema de narrativa
	NarrativeManager.mark_document_read(document_id)

	# Notificação
	var doc_data = NarrativeManager.get_document_data(document_id)
	var title = doc_data.get("title", "Documento")
	UIManager.show_notification("Documento lido: %s" % title, 3.0, "document")

	# Verificar requisitos para final secreto
	_check_ending_requirements()

	# Remover após animação
	await get_tree().create_timer(0.5).timeout
	queue_free()

func _check_ending_requirements() -> void:
	var has_all_docs = (GameManager.has_read_document("elias_diary_1") and
						GameManager.has_read_document("elias_diary_2") and
						GameManager.has_read_document("elias_diary_3") and
						GameManager.has_read_document("elias_letter") and
						GameManager.has_read_document("entity_research") and
						GameManager.has_read_document("ritual_notes"))
	var has_pendant = GameManager.has_item("elias_pendant")

	if has_all_docs and has_pendant:
		GameManager.set_ending_available(GameManager.EndingType.ELIAS_SECRET, true)
		UIManager.show_hint("Todos os documentos foram reunidos. O segredo de Elias pode ser revelado...", 5.0, "lore")

func save_state() -> Dictionary:
	return {
		"document_id": document_id,
		"read": read
	}

func load_state(data: Dictionary) -> void:
	read = data.get("read", false)
	if read:
		queue_free()