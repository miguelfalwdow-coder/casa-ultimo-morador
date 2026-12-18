extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var progress_bar: ProgressBar = %CenterContainer/VBox/ProgressContainer/ProgressBar
@onready var progress_text: Label = %CenterContainer/VBox/ProgressContainer/ProgressText
@onready var tip_label: Label = %CenterContainer/VBox/TipLabel
@onready var spinner: TextureRect = %CenterContainer/VBox/LoadingSpinner
@onready var music_player: AudioStreamPlayer = %MusicPlayer

var loading_tips: Array[String] = [
	"A sanidade baixa atrai o Observador. Use lanternas e evite o escuro.",
	"Documentos revelam a lore. Leia todos para desbloquear o final secreto.",
	"O pingente de Elias é essencial para o Final 2: O Segredo de Elias.",
	"A Chave Mestra abre a porta principal para o Final 1: A Fuga.",
	"Sentar na cadeira de Elias leva ao Final 3: O Último Morador.",
	"O Observador tem 7 estados de IA. Aprenda seus padrões.",
	"Salve frequentemente. A casa não perdoa erros.",
	"Luzes piscando indicam sanidade crítica. Procure itens de recuperação.",
	"Combine itens no inventário para criar ferramentas úteis.",
	"O nome verdadeiro da entidade é MNEMOSYNE. Lembre-se dele.",
	"Elias deixou diários espalhados pela casa. Encontre todos os 3.",
	"A carta de Elias na porta contém a primeira pista.",
	"O porão guarda segredos perigosos. Prepare-se antes de descer.",
	"O sótão contém o telescópio. Olhe através dele à noite.",
	"Fotos antigas revelam a história da família Vieira.",
	"Gravações de áudio contam o que os documentos não dizem.",
	"O ritual de banimento falhou. Descubra por quê no estudo.",
	"A caixa de música toca uma melodia importante. Memorize-a.",
	"Espelhos não refletem a verdade nesta casa.",
	"O tempo não passa normalmente aqui. Relógios param às 3h.",
]

var target_progress: float = 0.0
var current_progress: float = 0.0
var loading_complete: bool = false
var on_complete_callback: Callable = null

func _ready() -> void:
	_setup_vignette()
	_show_random_tip()

	# Animação do spinner
	var tween = spinner.create_tween()
	tween.set_loops()
	tween.tween_property(spinner, "rotation_degrees", 360, 1.0)

func _setup_vignette() -> void:
	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func _show_random_tip() -> void:
	var tip = loading_tips.pick_random()
	tip_label.text = tip

func start_loading(callback: Callable = null) -> void:
	on_complete_callback = callback
	loading_complete = false
	current_progress = 0.0
	target_progress = 0.0
	progress_bar.value = 0
	progress_text.text = "0%"
	visible = true
	modulate = Color(1, 1, 1, 1)

	AudioManager.play_music("loading", 1.0)

	# Simular progresso de carregamento
	_simulate_loading()

func _simulate_loading() -> void:
	var stages = [
		{"progress": 10, "text": "Inicializando sistemas...", "delay": 0.3},
		{"progress": 25, "text": "Carregando assets...", "delay": 0.5},
		{"progress": 40, "text": "Preparando casa...", "delay": 0.4},
		{"progress": 55, "text": "Inicializando IA da Entidade...", "delay": 0.3},
		{"progress": 70, "text": "Carregando narrativa...", "delay": 0.3},
		{"progress": 85, "text": "Configurando áudio...", "delay": 0.2},
		{"progress": 95, "text": "Finalizando...", "delay": 0.2},
		{"progress": 100, "text": "Pronto!", "delay": 0.5},
	]

	for i in range(stages.size()):
		var stage = stages[i]
		var tween = create_tween()
		tween.set_delay(_get_cumulative_delay(stages, i))
		tween.tween_callback(_update_stage.bind(stage))

	var total_delay = _get_cumulative_delay(stages, stages.size() - 1) + stages[stages.size() - 1].delay
	var final_tween = create_tween()
	final_tween.set_delay(total_delay)
	final_tween.tween_callback(_on_loading_complete.bind())

func _get_cumulative_delay(stages: Array[Dictionary], index: int) -> float:
	var total = 0.0
	for i in range(index + 1):
		total += stages[i].delay
	return total

func _update_stage(stage: Dictionary) -> void:
	target_progress = stage.progress
	progress_text.text = "%d%%" % stage.progress
	_CenterContainer/VBox/Subtitle.text = stage.text

	# Animação suave da barra
	var tween = progress_bar.create_tween()
	tween.tween_property(progress_bar, "value", stage.progress, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Trocar dica ocasionalmente
	if stage.progress % 30 == 0:
		_show_random_tip()

func _on_loading_complete() -> void:
	loading_complete = true
	progress_bar.value = 100
	progress_text.text = "100%"

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_fade_complete.bind())

func _on_fade_complete() -> void:
	visible = false
	if on_complete_callback:
		on_complete_callback.call()

func set_progress(progress: float) -> void:
	target_progress = clamp(progress, 0, 100)
	progress_text.text = "%d%%" % target_progress

func _process(delta: float) -> void:
	# Suavizar progresso real
	if current_progress < target_progress:
		current_progress = min(current_progress + delta * 100, target_progress)
		progress_bar.value = current_progress