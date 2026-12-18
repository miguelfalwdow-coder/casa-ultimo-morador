extends Node2D

@onready var background: ColorRect = %Background
@onready var cinematic: VideoStreamPlayer = %CinematicPlayer
@onready var skip_button: Button = %SkipButton
@onready var subtitle: Label = %SubtitleLabel
@onready var ending_text: RichTextLabel = %EndingText
@onready var continue_btn: Button = %ContinueButton
@onready var music_player: AudioStreamPlayer = %MusicPlayer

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
			"text": "[center][color=#ff3333]FINAL 3: O ÚLTIMO MORADOR[/color][/center]\n\n[wave amp=3 freq=2]Você se senta.[/wave] Na cadeira de Elias. No centro da sala de estudos.\n\nO pingente cai das suas mãos. Roletes pelo chão. Para aos pés da estante.\n\nVocê não vai fugir. [i]Você não quer mais fugir.[/i]\n\nA casa está fria. Silenciosa. Mas... acolhedora. Como um útero. Como um túmulo.\n\n[bb]As sombras se aproximam.[/bb] Não com garras. Com [i]ternura[/i].\n\n— \"Bem-vindo ao lar, Daniel.\"\n\nA voz não vem de fora. Vem de [i]dentro[/i]. Da sua própria garganta.\n\nVocê sorri. Pela primeira vez em dias, [i]você sorri de verdade.[/i]",
			"audio": "ending_last_resident_narrative_1",
			"duration": 18.0
		},
		{
			"text": "[center]A FUSÃO[/center]\n\nSuas memórias não são tiradas. [i]Elas são oferecidas.[/i]\n\nInfância. Primeiro amor. A morte do pai. O acidente de carro. A culpa.\n\nCada lembrança flui para as paredes. Para o chão. Para as tábuas que rangem.\n\nA casa [i]bebe[/i] você. E você bebe a casa.\n\n[shake rate=2]Elias está lá.[/shake] Transparente. Sereno. Ele acena.\n\n— \"Obrigado. Finalmente... posso ir.\"\n\nEle se dissolve. Vira luz. Vira poeira. Vira [i]parte da casa[/i].\n\nMaria aparece. Jovem. Viva. Estende a mão para Elias.\n\nEles se tocam. [i]Finalmente.[/i]\n\nVocê sente [i]tudo[/i]. Cada morador anterior. Cada segredo. Cada dor.\n\n[bb]Você é a casa agora.[/bb]",
			"audio": "ending_last_resident_narrative_2",
			"duration": 20.0
		},
		{
			"text": "[center][color=#ff6666]ANOS DEPOIS[/color][/center]\n\nUma porta se abre. Passos na varanda. Chaves na fechadura.\n\n[bb]Um casal jovem.[/bb] Rindo. Caixas de mudança. \"Vai ser perfeito para começar a família.\"\n\nEles entram. A casa os recebe. [i]Calor. Cheiro de pão fresco. Luz dourada.[/i]\n\nEles não veem as sombras nos cantos. Não ouvem os sussurros nas paredes.\n\nNão sabem que [i]você está observando.[/i]\n\nNão sabem que cada ranger de assoalho é [i]sua respiração[/i].\n\nNão sabem que o homem na foto da lareira — [i]você[/i] — [bb]pisca quando ninguém olha.[/bb]\n\nA porta da frente se fecha sozinha. O trinco gira. [i]Travado.[/i]\n\nUma voz sussurra no ouvido da esposa, vinda de lugar nenhum:\n\n[center][rainbow]\"Bem-vindos ao lar. Vocês vão ficar... para sempre.\"[/rainbow][/center]\n\n[center][color=#ff3333]A CASA DO ÚLTIMO MORADOR[/color][/center]\n\n[center][rainbow]FIM[/rainbow][/center]",
			"audio": "ending_last_resident_narrative_3",
			"duration": 22.0
		}
	]

func _start_ending() -> void:
	AudioManager.stop_music(1.0)
	AudioManager.play_music("ending_last_resident", 2.0)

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

	ending_text.visible_characters = 0
	var tween = ending_text.create_tween()
	tween.tween_property(ending_text, "visible_characters", phase_data.text.length(), phase_data.duration * 0.8)

	if phase_data.audio != "":
		# AudioManager.play_sfx(phase_data.audio, 0.8)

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