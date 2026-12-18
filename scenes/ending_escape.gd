extends Node2D

@onready var background: ColorRect = %Background
@onready var cinematic: VideoStreamPlayer = %CinematicPlayer
@onready var skip_button: Button = %SkipButton
@onready var subtitle: Label = %SubtitleLabel
@onready var ending_text: RichTextLabel = %EndingText
@onready var continue_btn: Button = %ContinueButton
@onready var music_player: AudioStreamPlayer = %MusicPlayer
@onready var ambient_player: AudioStreamPlayer = %AmbientPlayer
@onready var credits_scene: Node = %CreditsScene

var phase: int = 0
var text_phases: Array[Dictionary] = []
var current_text_index: int = 0

func _ready() -> void:
	_setup_text_phases()
	_setup_signals()
	_start_ending()

func _setup_signals() -> void:
	skip_button.pressed.connect(_skip_cinematic)
	continue_btn.pressed.connect(_next_text_phase)
	cinematic.finished.connect(_on_cinematic_finished)

func _setup_text_phases() -> void:
	text_phases = [
		{
			"text": "[center][rainbow]FINAL 1: A FUGA[/rainbow][/center]\n\n[wave amp=2 freq=3]A porta se abre.[/wave] O ar frio da noite bate no seu rosto. Você corre. Não olha para trás.\n\nSeus pulmões queimam. As pernas doem. Mas você não para. A grama molhada, as árvores escuras, a estrada de terra.\n\nAté o carro. As chaves. O motor ronca. Você acelera.\n\n[shake rate=5]O espelho retrovisor mostra a casa[/shake] — janelas escuras, silenciosas. Parece normal. Apenas uma casa velha.\n\nMas você sabe. [bb]Você sabe que não acabou.[/bb]",
			"audio": "ending_escape_narrative_1",
			"duration": 15.0
		},
		{
			"text": "[center]KM 47 - ESTRADA ESTADUAL[/center]\n\nO rádio do carro estática. Depois, uma voz. [i]Sua voz.[/i]\n\n— \"...não entre... não há nada aqui para você...\"\n\nVocê arregala os olhos. A voz continua, recitando o bilhete que Elias deixou na porta. Palavra por palavra.\n\nO sinal de rádio melhora. Uma música antiga toca. A mesma que tocava na casa. A caixa de música.\n\nVocê olha para o banco do passageiro. [bb]O pingente de Elias está lá.[/bb] Você não lembra de tê-lo colocado lá.\n\nA estrada se estende à frente. Mas no espelho... a casa parece [i]mais perto[/i].",
			"audio": "ending_escape_narrative_2",
			"duration": 15.0
		},
		{
			"text": "[center][color=#ff4444]TRÊS SEMANAS DEPOIS[/color][/center]\n\nSeu apartamento. 3h da manhã. Insônia.\n\nVocê ouve passos no corredor. [i]Devagar. Pesados.[/i]\n\nA geladeira abre sozinha na cozinha. A luz ilumina... nada. Apenas geleia vencida.\n\nSeu reflexo no espelho do banheiro [i]não pisca quando você pisca[/i].\n\nO telefone toca. Você atende. Silêncio. Depois, um sussurro:\n\n[bb]\"Você não fugiu, Daniel. Você só mudou de endereço.\"[/bb]\n\nA tela escurece.\n\n[center][rainbow]FIM...?[/rainbow][/center]",
			"audio": "ending_escape_narrative_3",
			"duration": 20.0
		}
	]

func _start_ending() -> void:
	AudioManager.stop_music(1.0)
	AudioManager.play_music("ending_escape", 2.0)
	ambient_player.play()

	# Tentar tocar cinemática se existir
	if cinematic.stream:
		cinematic.play()
		skip_button.visible = true
	else:
		_on_cinematic_finished()

func _on_cinematic_finished() -> void:
	cinematic.visible = false
	skip_button.visible = false
	_show_text_phase(0)

func _show_text_phase(index: int) -> void:
	if index >= text_phases.size():
		_show_credits()
		return

	current_text_index = index
	var phase_data = text_phases[index]

	ending_text.text = phase_data.text
	ending_text.visible = true
	continue_btn.visible = true

	# Animação de digitação
	ending_text.visible_characters = 0
	var tween = ending_text.create_tween()
	tween.tween_property(ending_text, "visible_characters", phase_data.text.length(), phase_data.duration * 0.8)

	# Tocar áudio se existir
	if phase_data.audio != "":
		# AudioManager.play_sfx(phase_data.audio, 0.8)

	# Auto-avançar após duração
	var atween = create_tween()
	atween.tween_callback(_next_text_phase.bind()).set_delay(phase_data.duration)

func _next_text_phase() -> void:
	continue_btn.visible = false
	ending_text.visible = false
	_show_text_phase(current_text_index + 1)

func _show_credits() -> void:
	ending_text.visible = false
	continue_btn.visible = false
	SceneManager.change_scene("res://scenes/credits.tscn", "fade", 2.0)

func _skip_cinematic() -> void:
	cinematic.stop()
	_on_cinematic_finished()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if cinematic.playing:
			_skip_cinematic()
		else:
			_next_text_phase()
