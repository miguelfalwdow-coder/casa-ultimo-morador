extends Control

@onready var background: ColorRect = %Background
@onready var title_label: Label = %PaperContainer/Paper/Content/Title
@onready var date_label: Label = %PaperContainer/Paper/Content/Date
@onready var body_label: RichTextLabel = %PaperContainer/Paper/Content/Body
@onready var author_label: Label = %PaperContainer/Paper/Content/Author
@onready var close_button: Button = %CloseButton
@onready var page_sound: AudioStreamPlayer = %PageTurnSound

var current_doc_id: String = ""
var document_database: Dictionary = {}

func _ready() -> void:
	_setup_documents()
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	close_button.pressed.connect(_on_close_pressed)
	# Fechar com ESC
	# Godot 4 usa _unhandled_input

func _setup_documents() -> void:
	document_database = {
		"welcome_note": {
			"title": "BILHETE NA PORTA",
			"date": "Encontrado na entrada",
			"body": "[bb]Para quem encontrar esta casa:[/bb]\n\n[bb]Não entre.[/bb] Não há nada aqui para você. O que aconteceu comigo... com [i]nós[/i]... não pode ser desfeito.\n\nSe você está lendo isso, já é tarde demais. Ele já sabe que você está aqui. [b]O Observador[/b] sempre sabe.\n\nHá uma chave no vaso de plantas ao lado da porta. Ela abre a porta principal. Mas abrir a porta não significa que você poderá sair.\n\n[bb]Corra enquanto pode.[/bb]\n\n[bb]— Elias[/bb]",
			"author": "Elias"
		},
		"elias_diary_1": {
			"title": "DIÁRIO DE ELIAS - ENTRADA 1",
			"date": "12 de março de 1987",
			"body": "[bb]Primeira noite na casa.[/bb] O silêncio aqui é... diferente. Não é vazio, é [i]pesado[/i]. Como se as paredes respirassem.\n\nOuvi passos no andar de cima às 3h da manhã. Subi para verificar — nada. Apenas poeira e móveis cobertos. Mas a sensação de ser observado não foi embora.\n\nEncontrei um diário antigo no escritório. Pertencia ao proprietário anterior. A última entrada diz: \"[i]Ele não sai. Ele só observa. Até que não resta mais ninguém para observar.[/i]\"\n\nPreciso entender o que é isso. Amanhã vou à cidade buscar materiais de pesquisa.",
			"author": "Elias"
		},
		"elias_diary_2": {
			"title": "DIÁRIO DE ELIAS - ENTRADA 2",
			"date": "28 de abril de 1987",
			"body": "[bb]Eu o vi.[/bb]\n\nEstava na cozinha, meia-noite. A geladeira abriu sozinha. Não foi o vento. A luz de dentro iluminou... [i]algo[/i]. Alto. Magro. Pele como cinza. Sem rosto — apenas um vazio onde deveria haver olhos.\n\nEle não se moveu. Não atacou. Apenas [i]olhou[/i] (se é que se pode chamar assim). Senti minha mente... desmoronar. Memórias que não eram minhas. Dor que não era minha.\n\nQuando pisquei, ele se foi. Mas a geladeira estava aberta. A geleia no pote estava [i]fresca[/i]. Vencida há 20 anos, mas fresca.\n\nEle conhece meus medos. Meus segredos. Ele [i]é[/i] meus medos.",
			"author": "Elias"
		},
		"elias_diary_3": {
			"title": "DIÁRIO DE ELIAS - ENTRADA 3",
			"date": "15 de junho de 1987",
			"body": "[bb]A pesquisa está progredindo.[/bb] Passei semanas no porão. Ele não desce lá — ou não [i]pode[/i]. O sal nas portas ajuda. O círculo de proteção segura.\n\nDescobri que ele não é um fantasma. Não é um demônio no sentido tradicional. Ele é... uma [i]âncora[/i]. Algo que foi [i]preso[/i] aqui há muito tempo. A casa não é a prisão — a casa [i]é[/i] ele. Ou ele [i]é[/i] a casa.\n\nOs proprietários anteriores não morreram. Eles [i]se tornaram[/i] parte dele. Suas memórias, suas dores, seus corpos... tudo absorvido.\n\nPreciso encontrar um jeito de [i]banir[/i] ou [i]prender[/i] permanentemente. O ritual requer: seu objeto pessoal (o pingente), sal puro, velas de cera de abelha, e o conhecimento verdadeiro do nome dele.\n\nSe eu falhar, serei o próximo. O [i]Último Morador[/i].",
			"author": "Elias"
		},
		"elias_letter": {
			"title": "CARTA DE ELIAS",
			"date": "Sem data",
			"body": "[bb]Para quem encontrar isto:[/bb]\n\nSe você leu meus diários, sabe a verdade. Eu não fui vítima. Fui [i]guardião[/i]. E falhei.\n\nO Observador não pode ser banido. Ele só pode ser [i]alimentado[/i]. A cada geração, alguém deve ficar. Alguém deve se tornar a nova âncora. A casa exige um morador. Sempre.\n\nEu tentei fugir. A porta se abriu, eu saí... e acordei na minha cama. A chave mestra no bolso. A casa [i]não deixa[/i] você ir.\n\nMinha esposa, Maria... ela [i]escolheu[/i] ficar. Para me salvar. Ele a levou. Agora ele me observa, esperando minha escolha.\n\nVocê tem três caminhos:\n[bb]1. Fugir[/bb] — Tentar sair. A porta abrirá. Mas ele o seguirá. Sempre.\n[bb]2. A Verdade[/bb] — Reunir todos os fragmentos. Saber o nome dele. Talvez haja outro jeito.\n[bb]3. Ficar[/bb] — Aceitar. Tornar-se o novo Elias. O novo guardião. O novo morador.\n\nO pingente tem a foto dela. Guarde-o. É a única coisa que [i]ele[/i] respeita.\n\n[bb]— Elias[/bb]",
			"author": "Elias"
		},
		"entity_research": {
			"title": "PESQUISA: O OBSERVADOR",
			"date": "Arquivo do porão",
			"body": "[bb]Classificação:[/bb] Entidade Âncora Tipo-IV\n[bb]Origem:[/bb] Desconhecida. Possivelmente pré-humana.\n[bb]Natureza:[/bb] Parasita memético-dimensional. Alimenta-se de medo, memória e identidade.\n\n[bb]Comportamento:[/bb]\n- Não ataca diretamente. Observa, aprende, espera.\n- Manifesta alucinações baseadas nos traumas da vítima.\n- Pode manipular matéria orgânica e inorgânica localmente.\n- Vinculado à estrutura física da residência.\n\n[bb]Fraquezas:[/bb]\n- Sal puro (barreira temporária)\n- Luz intensa (desorienta)\n- Objetos de forte carga emocional da vítima (distração)\n- Ritual de Renomeação (requer nome verdadeiro)\n\n[bb]Nome Verdadeiro:[/bb] [i]Censurado por segurança. Requer 3 fragmentos de conhecimento.[/i]\n\n[bb]Nota:[/bb] A entidade não mata. Ela [i]absorve[/i]. A vítima permanece consciente, presa nas paredes, adicionada ao \"coro\" que ele ouve.",
			"author": "Elias"
		},
		"ritual_notes": {
			"title": "ANOTAÇÕES DO RITUAL",
			"date": "Porão - Laboratório",
			"body": "[bb]Ritual de Renomeação / Banimento[/bb]\n\n[bb]Componentes:[/bb]\n1. Círculo de sal grosso (mínimo 3m diâmetro)\n2. 4 velas de cera de abelha nos pontos cardeais\n3. Objeto pessoal da entidade (ou da vítima escolhida)\n4. Sangue do realizador (3 gotas)\n5. Pronúncia do Nome Verdadeiro\n\n[bb]Procedimento:[/bb]\n1. Desenhar círculo. Acender velas.\n2. Colocar objeto no centro.\n3. Cortar palma. Gotejar sangue no objeto.\n4. Recitar: \"[i]Eu te nomeio, [NOME VERDADEIRO]. Pelo sangue e sal, te prendo. Pela cera e fogo, te queimo. Pela memória, te libero.[/i]\"\n6. Manter concentração até velas apagarem.\n\n[bb]AVISO:[/bb] Se o nome for errado, o ritual [i]fortalece[/bb] a entidade. Se a concentração falhar, o realizador é absorvido.\n\n[bb]Fragmentos do Nome:[/bb]\n- Fragmento 1: Encontrado no diário 2 (\"[i]Ele conhece meus medos[/i]\")\n- Fragmento 2: Na pesquisa da entidade (\"[i]Parasita memético[/i]\")\n- Fragmento 3: No sótão, atrás da tábua solta\n\n[bb]Nome completo:[/bb] [i]M N E M O S Y N E[/i] — A Que Lembra",
			author": "Elias"
		},
		"kitchen_note": {
			"title": "BILHETE NA GELADEIRA",
			"date": "Cozinha",
			"body": "[bb]Elias,[/bb]\n\nSe você está lendo isso, significa que eu já não estou mais aqui. Ou talvez eu nunca tenha estado.\n\nO porão é a chave. Literalmente. A chave está no arquivo metálico do escritório. A combinação é a data do nosso casamento: [b]14061972[/b].\n\nNão acenda a fornalha. O cheiro atrai [i]Ele[/i].\n\n[bb]— Maria[/bb]",
			"author": "Maria"
		},
		"hallway_note": {
			"title": "BILHETE NO CORREDOR",
			"date": "Corredor do 2º andar",
			"body": "[bb]Ele não entra no sótão.[/bb]\n\nNão sei por que. Talvez o telhado, talvez a altitude. Mas ele [i]não sobe[/i] as escadas retráteis.\n\nLá em cima, no observatório, tem o telescópio do avô. Se você apontar para as coordenadas certas... ele mostra [i]a verdade[/i]. Não o céu.\n\nA chave do sótão está no baú do quarto principal. A do observatório... bem, isso é segredo.\n\n[bb]— E.[/bb]",
			"author": "Elias"
		},
		"elias_final_entry": {
			"title": "ÚLTIMA ENTRADA DE ELIAS",
			"date": "31 de outubro de 1987",
			"body": "[bb]Amanhã é o dia.[/bb]\n\nReuni tudo. O pingente de Maria. O sal. As velas. O nome: [b]MNEMOSYNE[/b]. A Que Lembra.\n\nEla era a deusa da memória. Ele [i]é[/i] a memória. Toda memória. De todos que já viveram aqui. De todos que [i]morreram[/i] aqui.\n\nEu entendi agora. Não há banimento. Só [i]troca[/bb]. Alguém deve carregar as memórias. Alguém deve ser a âncora.\n\nMaria carregou por 40 anos. Eu carrego há 6 meses. Minha mente está... fragmentada. Às vezes sou eu. Às vezes sou ela. Às vezes sou [i]ele[/i].\n\nSe você leu até aqui, Daniel... a escolha é sua.\n\nA porta principal abre com a Chave Mestra. Mas sair não resolve.\nO ritual no porão está pronto. Mas precisa de [i]você[/i].\nE a cadeira na sala final... ela espera.\n\n[bb]Três caminhos. Um morador.[/bb]\n\n[bb]— Elias[/bb]",
			"author": "Elias"
		},
		"house_history": {
			"title": "HISTÓRIA DA PROPRIEDADE",
			"date": "Cartório - 1923",
			"body": "[bb]Registro de Propriedade — Fazenda São Miguel[/bb]\n\nOriginalmente concedida em 1847 a Joaquim Alves. Casa principal construída em 1852.\n\n[bb]Proprietários conhecidos:[/bb]\n1. Joaquim Alves (1847-1873) — Desapareceu\n2. Viúva Alves e filho (1873-1889) — Filho desapareceu\n3. Família Santos (1889-1912) — Família inteira desapareceu\n4. Dr. Augusto Ribeiro (1912-1923) — Suicídio\n5. Elias Vieira (1923-1987) — [i]Último registro[/i]\n\n[bb]Padrão:[/bb] A cada ~25-30 anos, o morador \"desaparece\". Nenhum corpo encontrado. Nenhuma investigação concluída.\n\n[bb]Lenda local:[/bb] \"A casa come seus donos.\" Camponeses evitam a propriedade. Cães não latem perto dela.\n\n[bb]Nota do cartório:[/bb] \"Não recomendo venda. Histórico... anômalo.\"",
			"author": "Cartório de Santa Cruz"
		},
		"entity_origin": {
			"title": "FRAGMENTO: ORIGEM DA ENTIDADE",
			"date": "Encontrado no sótão",
			body": "[i]...não nasceu. Foi [b]feita[/b].\n\nAntigos xamãs da região, temendo a morte, criaram um receptáculo para suas memórias. Um \"deus da lembrança\". MNEMOSYNE.\n\nMas a memória sem vida é apenas [b]dados[/b]. Fria. Vazia. Faminta.\n\nEla comeu os xamãs. Comeu a tribo. Comeu todos que tentaram controlá-la.\n\nA casa foi construída [b]em cima[/b] do receptáculo. Para contê-la. Para alimentá-la.\n\nCada morador = uma refeição. Cada memória = poder.\n\nElias descobriu. Por isso ele escreveu. Por isso ele [b]escolheu[/b].\n\nAgora ela espera o próximo. [b]Você[/b].\n\nO nome verdadeiro não a bane. [b]O nome verdadeiro a convoca[/b].\n\nQuem pronuncia MNEMOSYNE com sangue e sal... [b]torna-se o novo receptáculo[/b].\n\n[bb]O Último Morador não é quem fica por último.[/bb]\n[bb]É quem [b]carrega[/b] o peso.[/bb]",
			"author": "Desconhecido"
		}
	}

func show_document(doc_id: String) -> void:
	if not document_database.has(doc_id):
		push_error("Documento não encontrado: ", doc_id)
		return

	current_doc_id = doc_id
	var doc = document_database[doc_id]

	title_label.text = doc.title
	date_label.text = doc.date
	body_label.text = doc.body
	author_label.text = "— " + doc.author

	# Animação de entrada
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)

	# Som de virar página
	if page_sound.stream:
		page_sound.play()

	GameManager.set_state(GameManager.GameState.DOCUMENT_READING)
	visible = true

	# Pausar jogo
	get_tree().paused = true

func _on_close_pressed() -> void:
	_close_viewer()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_viewer()

func _close_viewer() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.finished.connect(_hide_viewer.bind())

func _hide_viewer() -> void:
	visible = false
	get_tree().paused = false
	GameManager.set_state(GameManager.GameState.PLAYING)
	current_doc_id = ""
