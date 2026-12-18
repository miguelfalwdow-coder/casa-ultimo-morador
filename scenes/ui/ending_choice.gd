extends Control

@onready var btn_choose1: Button = %CenterContainer/VBox/ChoiceContainer/Choice1/Frame/Content/BtnChoose1
@onready var btn_choose2: Button = %CenterContainer/VBox/ChoiceContainer/Choice2/Frame/Content/BtnChoose2
@onready var btn_choose3: Button = %CenterContainer/VBox/ChoiceContainer/Choice3/Frame/Content/BtnChoose3
@onready var vignette: ColorRect = %Vignette
@onready var choice2_frame: Panel = %CenterContainer/VBox/ChoiceContainer/Choice2/Frame

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	btn_choose1.pressed.connect(_on_choose_escape)
	btn_choose2.pressed.connect(_on_choose_truth)
	btn_choose3.pressed.connect(_on_choose_accept)

	# Verificar se final 2 está disponível
	_check_ending2_availability()

func _check_ending2_availability() -> void:
	var has_all_docs = (GameManager.has_read_document("elias_diary_1") and
						GameManager.has_read_document("elias_diary_2") and
						GameManager.has_read_document("elias_diary_3") and
						GameManager.has_read_document("elias_letter") and
						GameManager.has_read_document("entity_research") and
						GameManager.has_read_document("ritual_notes"))
	var has_pendant = GameManager.has_item("elias_pendant")

	if not (has_all_docs and has_pendant):
		btn_choose2.disabled = true
		btn_choose2.text = "INDISPONÍVEL"
		btn_choose2.tooltip_text = "Requer todos os 6 documentos + Pingente de Elias"
		choice2_frame.modulate = Color(0.5, 0.5, 0.5, 0.7)

func setup_choices() -> void:
	# Animação de entrada
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Animar cada escolha sequencialmente
	var choices = [
		%CenterContainer/VBox/ChoiceContainer/Choice1,
		%CenterContainer/VBox/ChoiceContainer/Choice2,
		%CenterContainer/VBox/ChoiceContainer/Choice3
	]
	for i in range(choices.size()):
		var choice = choices[i]
		choice.scale = Vector2(0.8, 0.8)
		choice.modulate = Color(1, 1, 1, 0)
		var ctween = choice.create_tween()
		ctween.tween_property(choice, "scale", Vector2(1, 1), 0.5).set_delay(i * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ctween.tween_property(choice, "modulate:a", 1.0, 0.5).set_delay(i * 0.2)

	# Vignette pulsante
	if vignette.material:
		vignette.material.set_shader_parameter("time", 0.0)
		var vtween = vignette.create_tween()
		vtween.set_loops()
		vtween.tween_method(callable(self, "_update_vignette_time").bind(vignette), 0.0, 100.0, 50.0)

	AudioManager.play_sfx("secret_open", 0.7)
	AudioManager.play_music("revelation", 2.0)

	GameManager.set_state(GameManager.GameState.ENDING)

func _update_vignette_time(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func _on_choose_escape() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	GameManager.trigger_ending(GameManager.EndingType.ESCAPE)
	SceneManager.go_to_ending(1)

func _on_choose_truth() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	GameManager.trigger_ending(GameManager.EndingType.ELIAS_SECRET)
	SceneManager.go_to_ending(2)

func _on_choose_accept() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	GameManager.trigger_ending(GameManager.EndingType.LAST_RESIDENT)
	SceneManager.go_to_ending(3)

func _unhandled_input(event: InputEvent) -> void:
	# Não permitir fechar com ESC - escolha é obrigatória
	pass
