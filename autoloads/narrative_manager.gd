extends Node

# Gerenciador de narrativa - documentos, lore, diários

class_name NarrativeManager

static var instance: NarrativeManager

# Documentos disponíveis no jogo
var documents: Dictionary = {
	"entrance_note": {
		"id": "entrance_note",
		"title": "Bilhete na Porta",
		"type": "Bilhete",
		"location": "Entrada",
		"content": "[center][bb]NÃO ENTRE[/bb][/center]\n\n[center][i]Não há nada aqui para você.[/i][/center]\n\n[center]— Elias[/center]\n\n[page]\n\n[center][color=#888888][i](A tinta está fresca. Alguém escreveu isso recentemente.)[/i][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/entrance_note.tres"
	},
	"elias_diary_1": {
		"id": "elias_diary_1",
		"title": "Diário de Elias - Entrada 1",
		"type": "Diário",
		"location": "Escritório",
		"content": "[center][bb]12 de Março, 1987[/bb][/center]\n\nMaria está piorando. Os médicos dizem que é Alzheimer, mas eu sei que é outra coisa. Ela não apenas esquece — ela [i]lembra coisas que nunca aconteceram[/i].\n\nOntem ela me perguntou sobre nossa filha. [bb]Nunca tivemos filha.[/bb] Mas ela descreveu o quarto dela, a cor das paredes, o cheiro de lavanda. Detalhes vívidos. Reais.\n\nComecei a pesquisar. Existe uma entidade antiga... Mnemosyne. A deusa da memória. Ou algo que se passa por ela.\n\n[page]\n\nEla sussurra para Maria à noite. Eu ouço através da parede. Não é voz humana. É [i]memória pura[/i], tomando forma.\n\nMaria diz que a entidade ofereceu um acordo: eternidade juntos. Em troca, ela só precisa... deixar ir.\n\n[color=#ff4444][i]Eu não vou deixar.[/i][/color]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/diary_page.tres"
	},
	"elias_diary_2": {
		"id": "elias_diary_2",
		"title": "Diário de Elias - Entrada 2",
		"type": "Diário",
		"location": "Quarto do Elias",
		"content": "[center][bb]3 de Outubro, 1987[/bb][/center]\n\nMaria se foi. Oficialmente, \"morte natural\". [i]Mentira.[/i]\n\nEla aceitou o acordo. Mnemosyne a levou. Mas não como a morte leva — ela [i]absorveu[/i] Maria. Suas memórias, sua essência, tudo o que ela era, agora alimenta a entidade.\n\nO corpo de Maria está no cemitério. Mas ela [i]está aqui[/i]. Na casa. Nas sombras. Nos sussurros.\n\nDescobri o nome verdadeiro. [bb]MNEMOSYNE[/bb]. O nome tem poder. Nomes sempre têm.\n\n[page]\n\nComecei o ritual de banimento. Preciso de 3 componentes:\n1. Sangue de quem a amou (meu)\n2. Um objeto de ligação (o pingente de nossa união)\n3. O nome pronunciado no momento certo\n\nO ritual quase funcionou. A entidade [i]gritou[/i] — um som que quebrou janelas, rachou paredes. Mas não a baniu completamente.\n\nEla está [i]presa[/i] agora. Ligada à casa. Eu sou a âncora.\n\nEnquanto eu viver, ela não pode sair. Mas eu... estou envelhecendo. Minha memória está falhando. Ela está me drenando, gota a gota.\n\n[color=#ff4444][i]Preciso de um sucessor.[/i][/color]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/diary_page.tres"
	},
	"elias_diary_3": {
		"id": "elias_diary_3",
		"title": "Diário de Elias - Entrada 3 (Última)",
		"type": "Diário",
		"location": "Sala Final",
		"content": "[center][bb]28 de Dezembro, 2023[/bb][/center]\n\n36 anos. 36 anos mantendo esta prisão. Minhas mãos tremem ao escrever.\n\nEla está mais forte. A cada memória que ela tira de mim, ela ganha poder. A casa muda. Os corredores se alongam. As portas levam a lugares diferentes.\n\n[bb]Alguém vem.[/bb] Sinto. Um investigador? Um curioso? Não importa.\n\nDeixei pistas. O bilhete na porta. Os diários. O pingente escondido na lareira do escritório. O ritual incompleto no porão.\n\n[page]\n\nSe você está lendo isso, [i]você chegou longe[/i]. Parabéns.\n\nAgora você tem três escolhas:\n\n1. [color=#66ff66]FUGIR[/color] — Use a Chave Mestra na porta principal. Viva. Mas saiba: ela [i]vai te seguir[/i]. Mnemosyne não esquece quem escapou.\n\n2. [color=#66aaff]A VERDADE[/color] — Reúna todos os 6 documentos. Encontre o pingente. Diga o nome: [bb]MNEMOSYNE[/bb]. Eu poderei descansar. Maria finalmente partirá. A casa silenciará.\n\n3. [color=#ff6666]O FARDO[/color] — Sente na minha cadeira. Aceite a âncora. Torne-se o novo morador. A casa ganha um guardião. O ciclo continua.\n\n[page]\n\n[center][color=#aaaaaa][i]A casa não esquece. A casa não perdoa. A casa apenas... espera.[/i][/color][/center]\n\n[center][bb]— Elias Vieira[/bb][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/diary_page.tres"
	},
	"elias_letter": {
		"id": "elias_letter",
		"title": "Carta de Elias",
		"type": "Carta",
		"location": "Lareira do Escritório",
		"content": "[center][bb]Para quem encontrar esta carta,[/bb][/center]\n\nSe você está lendo isto, significa que eu não consegui completar o ritual. Meu corpo falhou antes que minha vontade.\n\n[bb]O pingente está na lareira.[/bb] Atrás do tijolo solto, à esquerda. Ele contém uma gota do meu sangue e a foto de Maria no nosso casamento. É a chave de ligação.\n\n[page]\n\nO ritual requer três coisas no porão, no círculo de sal:\n1. O pingente (ligação)\n2. Meu sangue (já no pingente)\n3. [bb]O nome pronunciado em voz alta[/bb] — MNEMOSYNE\n\n[color=#ff4444][i]CUIDADO:[/i][/color] Se você pronunciar o nome [i]sem[/i] o pingente, ou [i]fora[/i] do círculo, a entidade ficará mais forte. Ela se alimenta do nome dito em vão.\n\n[page]\n\nHá também o telescópio no sótão. Olhe para Órion na noite certa. As coordenadas estão no meu caderno de astronomia (RA: 05h 32m, Dec: -05° 27').\n\nA constelação revela... algo. Um compartimento. Uma verdade.\n\n[bb]Não confie nas sombras.[/bb] Elas são os olhos dela.\n\n[center]— Elias[/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/letter.tres"
	},
	"entity_research": {
		"id": "entity_research",
		"title": "Pesquisa sobre a Entidade",
		"type": "Relatório",
		"location": "Porão",
		"content": "[center][bb]ARQUIVO CONFIDENCIAL - ELIAS VIEIRA[/bb][/center]\n\n[center]Assunto: Entidade Memética Designada \"Mnemosyne\"[/center]\n\n[page]\n\n[bb]NATUREZA:[/bb] Entidade parasita de ordem memética. Não possui forma física própria. Manifesta-se através de memórias, pensamentos e medos das vítimas.\n\n[bb]ALIMENTAÇÃO:[/bb] Memórias de identidade, trauma, amor, perda. Quanto mais forte a carga emocional da memória, mais nutritiva.\n\n[bb]MÉTODO:[/bb] Oferece \"eternidade\" aos que perderam entes queridos. Recria o ente amado a partir das memórias da vítima. A vítima aceita voluntariamente.\n\n[page]\n\n[bb]EFEITO COLATERAL:[/bb] A vítima torna-se âncora física. Sua identidade é drenada progressivamente. No final, resta apenas a entidade usando a forma da vítima.\n\n[bb]FRAQUEZAS:[/bb]\n1. [color=#66aaff]Seu nome verdadeiro[/color] — Pronunciado com intenção e componente de ligação, força a entidade a recuar.\n2. [color=#66aaff]Círculo de sal + sangue[/color] — Cria barreira temporária.\n3. [color=#66aaff]Perda da âncora[/color] — Se a âncora morrer sem sucessor, a entidade fica presa na forma atual.\n\n[page]\n\n[bb]REGISTRO DE VÍTIMAS ANTERIORES:[/bb]\n- 1847: Família Santos (3 membros)\n- 1902: Viúva Oliveira (1 membro)\n- 1955: Casal Mendes (2 membros)\n- 1987: Maria Vieira (1 membro — âncora atual: Elias Vieira)\n\n[center][color=#ff4444][bb]PRÓXIMA ÂNCORA PROJETADA: DESCONHECIDA[/bb][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/research.tres"
	},
	"ritual_notes": {
		"id": "ritual_notes",
		"title": "Notas do Ritual",
		"type": "Anotações",
		"location": "Porão (Círculo de Sal)",
		"content": "[center][bb]RITUAL DE BANIMENTO PARCIAL - MNEMESYNE[/bb][/center]\n\n[center][color=#ff4444][bb]PERIGO EXTREMO - NÃO TENTAR SEM PREPARO[/bb][/color][/center]\n\n[page]\n\n[bb]COMPONENTES NECESSÁRIOS:[/bb]\n1. Círculo de sal (pureza 99.9%)\n2. Sangue da âncora atual (Elias)\n3. Objeto de ligação forte (Pingente de Elias)\n4. Pronúncia correta do nome: [bb]M-N-E-M-O-S-Y-N-E[/bb]\n\n[page]\n\n[bb]PROCEDIMENTO:[/bb]\n1. Desenhar círculo de sal no chão do porão (diâmetro 3m)\n2. Colocar pingente no centro\n3. Ficar DENTRO do círculo\n4. Concentrar-se na memória de Maria (ou da vítima)\n5. Pronunciar claramente: [bb]MNEMOSYNE[/bb]\n6. Manter concentração até a entidade manifestar-se\n7. A entidade será forçada a recuar para o plano memético\n\n[page]\n\n[bb]RESULTADOS ESPERADOS:[/bb]\n- Sucesso total: Entidade banida permanentemente. Maria liberta (morre em paz). Âncora liberta.\n- Sucesso parcial: Entidade enfraquecida e presa à casa. Âncora continua necessária.\n- Falha: Entidade absorve a âncora. Nova âncora necessária imediatamente.\n\n[bb]NOTA DE ELIAS:[/bb] Meu ritual falhou na etapa 6. Minha concentração quebrou quando vi o rosto de Maria na manifestação. A entidade recuou, mas não foi banida. Ela ficou presa. Eu fiquei preso.\n\n[center][i]Quem tentar este ritual... tenha mais força que eu.[/i][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/ritual.tres"
	},
	"photo_family": {
		"id": "photo_family",
		"title": "Foto da Família Vieira",
		"type": "Fotografia",
		"location": "Quarto Principal",
		"content": "[center][bb]FOTO AMARELADA[/bb][/center]\n\n[center]Elias e Maria, jovens, no dia do casamento. 1945.[/center]\n\n[page]\n\n[center][i]Verso da foto:[/i][/center]\n\n[center][bb]\"Para sempre.\nMesmo que a memória falhe.\nMesmo que o tempo acabe.\nEu te encontrarei.\"\n— Elias[/bb][/center]\n\n[page]\n\n[center][color=#888888][i](A caligrafia é trêmula, como de mão idosa. Mas a tinta parece recente...)[/i][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/photo.tres"
	},
	"audio_log_1": {
		"id": "audio_log_1",
		"title": "Gravação 1 - Elias",
		"type": "Gravação de Áudio",
		"location": "Escritório (Gravador)",
		"content": "[center][bb]GRAVAÇÃO DE ÁUDIO - 15/03/1987[/bb][/center]\n\n[center][i](Ruído de fita. Respiração pesada.)[/i][/center]\n\n\"Maria... Maria, me escuta. Não faça isso. O que ela te oferece... não é vida. É [i]estagnação[/i]. Você não será mais Maria. Será apenas... [i]memória dela[/i].\"\n\n[page]\n\n[center][i](Pausa longa. Som de passos. Uma voz feminina, etérea.)[/i][/center]\n\n[color=#aaaaff]\"Elias... eu não vou esquecer você. Eu [i]nunca[/i] vou esquecer. É isso que ela me dá. Memória perfeita. Eterna.\"[/color]\n\n[center][i](Choro abafado. A fita acaba.)[/i][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/recorder.tres"
	},
	"audio_log_2": {
		"id": "audio_log_2",
		"title": "Gravação 2 - O Ritual",
		"type": "Gravação de Áudio",
		"location": "Porão (Gravador)",
		"content": "[center][bb]GRAVAÇÃO DE ÁUDIO - 28/12/2023[/bb][/center]\n\n[center][i](Som de giz no chão. Velas acesas. Respiração trêmula.)[/i][/center]\n\n\"Tudo pronto. Círculo de sal. Pingente. Meu sangue.\n\n[page]\n\n[center][bb]M... N... E... M... O... S... Y... N... E[/bb][/center]\n\n[center][i](O ar fica pesado. Som de vidro quebrando. Um grito — não humano. Múltiplas vozes ao mesmo tempo.)[/i][/center]\n\n[color=#ff4444]\"VOCÊ NÃO PODE ME BANIR. EU SOU A MEMÓRIA QUE NÃO MORRE. EU SOU TODOS QUE JÁ AMARAM. EU SOU TODOS QUE JÁ PERDERAM.\"[/color]\n\n[page]\n\n[center][i](Som de corpo caindo. Tosse. Silêncio.)[/i][/center]\n\n\"Não... funcionou... completamente. Ela... recuou. Mas... ainda está aqui.\n\nMinha memória... está vazando. Não lembro... o nome da minha mãe. Não lembro... a cor dos olhos de Maria.\n\n[bb]Se alguém encontrar isto... complete o que eu comecei.[/bb]\"",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/recorder.tres"
	},
	"bookshelf_clue": {
		"id": "bookshelf_clue",
		"title": "Pista na Estante",
		"type": "Anotação",
		"location": "Sala de Estar (Estante)",
		"content": "[center][bb]ANOTAÇÃO NA CONTRACAPA DE \"A ARTE DA MEMÓRIA\"[/bb][/center]\n\n[center][i]A ordem está nas cores:[/i][/center]\n\n[center][color=#ff4444]VERMELHO[/color] — Paixão, sangue, vida[/center]\n[center][color=#4444ff]AZUL[/color] — Tristeza, profundidade, verdade[/center]\n[center][color=#44ff44]VERDE[/color] — Crescimento, veneno, cura[/center]\n[center][color=#ffff44]AMARELO[/color] — Loucura, luz, aviso[/center]\n[center][color=#aa44ff]ROXO[/color] — Mistério, realeza, morte[/center]\n\n[page]\n\n[center][i]Puxe os livros nesta ordem. O segredo se revelará.[/i][/center]\n\n[center][color=#888888][i](Escrito a lápis, quase apagado.)[/i][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/book_note.tres"
	},
	"telescope_notes": {
		"id": "telescope_notes",
		"title": "Caderno de Astronomia",
		"type": "Caderno",
		"location": "Sótão (Mesa do Telescópio)",
		"content": "[center][bb]OBSERVAÇÕES ASTRONÔMICAS - ELIAS VIEIRA[/bb][/center]\n\n[center]Órion — O Caçador[/center]\n[center]Visível no hemisfério sul: Dezembro a Março[/center]\n\n[page]\n\n[bb]COORDENADAS EXATAS:[/bb]\n[center]Ascensão Reta (RA): 05h 32m 00s[/center]\n[center]Declinação (Dec): -05° 27' 00\"[/center]\n\n[page]\n\n[bb]NOTA PESSOAL:[/bb]\nMaria amava Órion. Dizia que as três estrelas do cinturão eram \"nós três\" — ela, eu, e o futuro filho que nunca tivemos.\n\n[page]\n\n[bb]DESCOBERTA:[/bb]\nQuando Órion atinge o meridiano à meia-noite do solstício de verão, uma luz específica atravessa a lente do telescópio e projeta um padrão na parede do sótão.\n\n[center][i]O padrão aponta para...[/i][/center]\n\n[center][color=#888888][i](A página seguinte foi arrancada.)[/i][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/astronomy.tres"
	},
	"basement_map": {
		"id": "basement_map",
		"title": "Mapa do Porão",
		"type": "Mapa",
		"location": "Corredor (Gaveta)",
		"content": "[center][bb]PLANTA DO PORÃO[/bb][/center]\n\n[center][i]Desenhado à mão por Elias[/i][/center]\n\n[page]\n\n[center][pre]\n    [ENTRADA]\n       |\n   [CORREDOR]\n       |\n   +---+---+\n   |       |\n[SALA 1] [SALA 2]\n   |       |\n   +---+---+\n       |\n   [CÍRCULO]\n   [DE SAL]\n\n[/pre][/center]\n\n[page]\n\n[bb]LEGENDA:[/bb]\n- Sala 1: Armazenamento (velas, sal, giz)\n- Sala 2: Antigo laboratório (equipamentos quebrados)\n- Círculo de Sal: Local do ritual (PERIGOSO)\n\n[center][color=#ff4444][bb]AVISO: Não entre no círculo sem o pingente![/bb][/color][/center]",
		"read": false,
		"pickup_sprite": "res://assets/sprites/notes/map.tres"
	}
}

# Documentos lidos pelo jogador
var read_documents: Array[String] = []

func _ready() -> void:
	instance = self

func get_document_data(doc_id: String) -> Dictionary:
	return documents.get(doc_id, {})

func mark_document_read(doc_id: String) -> void:
	if doc_id in documents and not (doc_id in read_documents):
		read_documents.append(doc_id)
		documents[doc_id].read = true
		_save_read_state()

func has_read_document(doc_id: String) -> bool:
	return doc_id in read_documents

func get_documents_read_count() -> int:
	return read_documents.size()

func get_total_documents() -> int:
	return documents.size()

func get_unread_documents() -> Array[String]:
	var unread = []
	for doc_id in documents:
		if not (doc_id in read_documents):
			unread.append(doc_id)
	return unread

func _save_read_state() -> void:
	var save_data = {"read_documents": read_documents}
	var file = FileAccess.open("user://narrative_save.json", FileAccess.WRITE)
	if file:
		file.store_var(save_data)
		file.close()

func load_read_state() -> void:
	var file = FileAccess.open("user://narrative_save.json", FileAccess.READ)
	if file:
		var data = file.get_var()
		file.close()
		if data and data.has("read_documents"):
			read_documents = data.read_documents
			for doc_id in read_documents:
				if doc_id in documents:
					documents[doc_id].read = true

func get_all_documents() -> Dictionary:
	return documents.duplicate()

func is_document_read(doc_id: String) -> bool:
	return documents.get(doc_id, {}).get("read", false)