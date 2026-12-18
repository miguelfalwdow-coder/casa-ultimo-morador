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
			"text": "[center][rainbow]FINAL 2: O SEGREDO DE ELIAS[/rainbow][/center]\n\n[wave amp=2 freq=3]O nome ressoa nas paredes.[/wave] M-N-E-M-O-S-Y-N-E.\n\nCada letra vibra no ar denso da casa. O papel na sua mão brilha, a tinta se reorganizando.\n\n[shake rate=3]A realidade treme.[/shake] As sombras se alongam, ganhando forma, ganhando [i]memória[/i].\n\n[bb]Elias aparece.[/bb] Não como fantasma. Como ele era. Vivo. Com olhos cansados e mãos trêmulas.\n\n— \"Você veio... Você encontrou. Obrigado.\"\n\nA casa suspira ao redor de vocês.",
			"audio": "ending_elias_secret_narrative_1",
			"duration": 18.0
		},
		{
			"text": "[center]A VERDADE SOBRE MARIA[/center]\n\nElias conta. E você [i]lembra[/i] junto com ele.\n\nMaria não morreu de doença. Ela [i]escolheu[/i] ficar. O Observador — Mnemosyne — ofereceu a ela eternidade com o marido. Ela aceitou.\n\nMas o preço era a mente de Elias. Suas memórias, sua identidade, drenadas gota a gota para alimentar a entidade.\n\nElias lutou. Escreveu diários. Escondeu pistas. Fez o ritual de banimento — [i]quase[/i] funcionou.\n\n[bb]Ele prendeu Mnemosyne na casa.[/bb] Mas não pode destruí-la sem destruir Maria.\n\n— \"Ela ainda está aqui. Em cada sombra. Em cada sussurro. Eu a mantenho presa. Mas estou... acabando.\"\n\nSuas mãos ficam translúcidas. O tempo cobra seu preço.",
			"audio": "ending_elias_secret_narrative_2",
			"duration": 20.0
		},
		{
			"text": "[center][color=#aaaaff]A ESCOLHA DE ELIAS[/color][/center]\n\nElias estende a mão. No palmilho, o pingente brilha com luz própria.\n\n— \"Leve. Use. Diga o nome verdadeiro quando ela vier. [i]Mnemosyne.[/i] O nome tem poder.\n\nMas aviso: se você a banir de vez... Maria vai com ela. Para sempre.\n\nSe você a mantiver presa... Eu posso descansar. Mas a casa continua. Alguém precisa ficar.\"\n\nSeus olhos encontram os seus. [bb]A decisão é sua.[/bb]\n\nVocê aperta o pingente. O nome está na ponta da língua.\n\n[center][rainbow]MNEMOSYNE[/rainbow][/center]\n\nA entidade [i]grita[/i] — um som que não é som, dor que não é sua. As paredes sangram luz.\n\nMaria aparece por um segundo. Sorri para Elias. [i]Adeus, meu amor.[/i]\n\nElias fecha os olhos. Pela primeira vez em décadas, [i]ele dorme.[/i]\n\nA casa fica em silêncio. Verdadeiro silêncio.\n\n[center][rainbow]FIM[/rainbow][/center]",
			"audio": "ending_elias_secret_narrative_3",
			"duration": 22.0
		}
	]

func _start_ending() -> void:
	AudioManager.stop_music(1.0)
	AudioManager.play_music("ending_elias_secret", 2.0)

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