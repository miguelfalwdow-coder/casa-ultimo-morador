extends Area2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var label: Label = %InteractionLabel
@onready var glow: CanvasModulate = %GlowEffect
@onready var sparkles: GpuParticles2D = %SparkleParticles
@onready var audio: AudioStreamPlayer2D = %AudioPlayer

var item_id: String = ""
var quantity: int = 1
var collected: bool = false
var bob_tween: Tween = null
var glow_tween: Tween = nil

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_start_bob_animation()
	_start_glow_pulse()

func setup(item_id_param: String, qty: int = 1) -> void:
	item_id = item_id_param
	quantity = qty

	var item_data = InventoryManager.get_item_data(item_id)
	if item_data.has("pickup_animation"):
		sprite.play(item_data.pickup_animation)
	elif item_data.has("sprite"):
		sprite.sprite_frames = load(item_data.sprite)
		sprite.play("idle")

	# Configurar cor do brilho baseada na raridade
	var rarity = item_data.get("rarity", "common")
	match rarity:
		"common": glow.color = Color(1, 1, 1, 0)
		"uncommon": glow.color = Color(0.5, 1, 0.5, 0)
		"rare": glow.color = Color(0.5, 0.5, 1, 0)
		"epic": glow.color = Color(1, 0.5, 1, 0)
		"legendary": glow.color = Color(1, 0.8, 0.2, 0)
		"key": glow.color = Color(1, 0.9, 0.3, 0)
		_: glow.color = Color(1, 1, 1, 0)

func _start_bob_animation() -> void:
	bob_tween = create_tween()
	bob_tween.set_loops()
	bob_tween.tween_property(self, "position:y", position.y - 8, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_tween.tween_property(self, "position:y", position.y + 8, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_glow_pulse() -> void:
	glow_tween = create_tween()
	glow_tween.set_loops()
	glow_tween.tween_property(glow, "color:a", 0.3, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glow_tween.tween_property(glow, "color:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not collected:
		label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not label.visible or collected or not InputManager.is_action_just_pressed("interact"):
		return

	_collect_item()

func _collect_item() -> void:
	collected = true
	label.visible = false

	if bob_tween:
		bob_tween.kill()
	if glow_tween:
		glow_tween.kill()

	# Efeito visual de coleta
	var collect_tween = create_tween()
	collect_tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	collect_tween.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	collect_tween.tween_property(self, "position:y", position.y - 30, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	audio.play()
	sparkles.emitting = true
	sparkles.one_shot = true

	# Adicionar ao inventário
	InventoryManager.add_item(item_id, quantity)

	# Notificação
	var item_data = InventoryManager.get_item_data(item_id)
	var display_name = item_data.get("display_name", item_id)
	UIManager.show_notification("%s obtido!" % display_name, 3.0, "item")

	# Se for item de lore, mostrar dica
	if item_data.has("lore") and item_data.lore != "":
		call_deferred("_show_lore_hint".bind(item_data.lore))

	# Verificar conquistas/condições de final
	_check_special_items()

	# Remover após animação
	await get_tree().create_timer(0.5).timeout
	queue_free()

func _show_lore_hint(lore_text: String) -> void:
	UIManager.show_hint(lore_text, 5.0, "lore")

func _check_special_items() -> void:
	match item_id:
		"master_key":
			GameManager.set_ending_available(GameManager.EndingType.ESCAPE, true)
		"elias_pendant":
			GameManager.set_ending_available(GameManager.EndingType.ELIAS_SECRET, true)
		"ritual_notes", "entity_research", "elias_diary_1", "elias_diary_2", "elias_diary_3", "elias_letter":
			_check_elias_secret_requirements()

func _check_elias_secret_requirements() -> void:
	var has_all_docs = (GameManager.has_read_document("elias_diary_1") and
						GameManager.has_read_document("elias_diary_2") and
						GameManager.has_read_document("elias_diary_3") and
						GameManager.has_read_document("elias_letter") and
						GameManager.has_read_document("entity_research") and
						GameManager.has_read_document("ritual_notes"))
	var has_pendant = GameManager.has_item("elias_pendant")

	if has_all_docs and has_pendant:
		GameManager.set_ending_available(GameManager.EndingType.ELIAS_SECRET, true)

func save_state() -> Dictionary:
	return {
		"item_id": item_id,
		"collected": collected
	}

func load_state(data: Dictionary) -> void:
	collected = data.get("collected", false)
	if collected:
		queue_free()