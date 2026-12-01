extends Control

signal fechou
signal editar_controles_solicitado

const EXEMPLO_LINHA = preload("res://ui/tutorial/exemplo_linha.gd")
const NOMES_TECLAS: Dictionary = {
	KEY_ESCAPE: "Esc", KEY_SPACE: "Espaço", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}
const SECOES: Array[String] = ["Primeiros passos", "Controles", "Pontuação", "Peças especiais", "Relíquias", "Fases e recompensas"]

@onready var painel: PanelContainer = $Painel
@onready var navegacao: VBoxContainer = %Navegacao
@onready var titulo: Label = %TituloSecao
@onready var resumo: Label = %Resumo
@onready var progresso: Label = %Progresso
@onready var conteudo: VBoxContainer = %ConteudoSecao
@onready var rolagem: ScrollContainer = %Rolagem
@onready var botao_voltar: Button = %Voltar
@onready var botao_anterior: Button = %Anterior
@onready var botao_proximo: Button = %Proximo
@onready var botao_editar_controles: Button = %EditarControles

var secao_atual: int = 0


func _ready() -> void:
	for indice in range(SECOES.size()):
		var botao := Button.new()
		botao.name = "Secao%d" % indice
		botao.text = "%02d  %s" % [indice + 1, SECOES[indice]]
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.custom_minimum_size.y = 62
		botao.add_theme_font_size_override("font_size", 23)
		botao.pressed.connect(mostrar_secao.bind(indice))
		navegacao.add_child(botao)
	botao_voltar.pressed.connect(fechar)
	botao_anterior.pressed.connect(func(): mostrar_secao(secao_atual - 1))
	botao_proximo.pressed.connect(func(): mostrar_secao(secao_atual + 1))
	botao_editar_controles.pressed.connect(func(): editar_controles_solicitado.emit())
	resized.connect(_ajustar_painel)
	painel.minimum_size_changed.connect(_ajustar_painel.call_deferred)
	_ajustar_painel()


func abrir(reiniciar: bool = true) -> void:
	show()
	mostrar_secao(0 if reiniciar else secao_atual)
	_ajustar_painel.call_deferred()
	(navegacao.get_child(secao_atual) as Button).grab_focus()


func fechar() -> void:
	if not is_visible_in_tree():
		return
	hide()
	fechou.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("pausar") or event.is_action_pressed("ui_cancel")):
		fechar()
		get_viewport().set_input_as_handled()


func mostrar_secao(indice: int) -> void:
	secao_atual = clampi(indice, 0, SECOES.size() - 1)
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	for i in range(navegacao.get_child_count()):
		(navegacao.get_child(i) as Button).theme_type_variation = &"Primario" if i == secao_atual else &""
	progresso.text = "%02d / %02d" % [secao_atual + 1, SECOES.size()]
	titulo.text = SECOES[secao_atual].to_upper()
	botao_anterior.disabled = secao_atual == 0
	botao_proximo.disabled = secao_atual == SECOES.size() - 1
	botao_editar_controles.visible = secao_atual == 1
	match secao_atual:
		0:
			resumo.text = "Encaixe as peças e alcance a meta de cada fase."
			_adicionar_cartao("Seu objetivo", "Complete linhas horizontais para pontuar. Alcance a META indicada na HUD antes de esgotar o limite de PEÇAS da fase.")
			_adicionar_exemplo()
			_adicionar_cartao("Cuide do espaço", "As peças descem e ficam no tabuleiro ao se fixarem. A partida termina se uma nova peça não couber no topo ou se o limite de peças acabar antes de alcançar a meta.")
		1:
			resumo.text = "Estas são as teclas configuradas agora. Você pode personalizá-las."
			_adicionar_controles()
			_adicionar_cartao("Projeção e reserva", "A silhueta no fundo indica onde a peça vai aterrissar. Use a reserva para guardar ou trocar uma peça; uma nova troca fica disponível depois que você posicionar a peça atual.")
			_adicionar_cartao("Mouse e pausa", "Use o botão esquerdo do mouse para escolher recompensas e navegar pelos menus. Durante a partida, pause para consultar suas relíquias e peças especiais.")
		2:
			resumo.text = "Planeje o encaixe e combine os efeitos para aumentar sua pontuação."
			_adicionar_cartao("Complete a linha", "Uma linha é eliminada quando suas 10 casas estão ocupadas. Os blocos das linhas destruídas contribuem para a pontuação da jogada.")
			_adicionar_cartao("Fichas e multiplicador", "A jogada combina as fichas obtidas com o multiplicador. Peças especiais e relíquias podem alterar esses valores antes de o resultado ser somado à pontuação.")
			_adicionar_cartao("Encaixes com rotação", "Alguns encaixes apertados feitos com rotação são reconhecidos como spins e concedem bônus. Relíquias podem ampliar essa vantagem.")
			_adicionar_cartao("Acompanhe a HUD", "META é a pontuação necessária para vencer a fase. PONTUAÇÃO mostra quanto você já conquistou. PEÇAS mostra quantas foram posicionadas e o limite disponível.")
		3:
			resumo.text = "Cada tipo especial muda sua maneira de ocupar ou limpar o tabuleiro."
			_adicionar_especiais()
		4:
			resumo.text = "Relíquias modificam as regras e criam combinações durante a partida."
			_adicionar_cartao("Efeitos que acompanham você", "As relíquias adquiridas continuam com você nas próximas fases da mesma partida. Seus efeitos podem melhorar a pontuação, conceder peças extras ou mudar outras regras.")
			_adicionar_cartao("Cópias também contam", "Relíquias repetidas aparecem agrupadas com 2x, 3x e assim por diante. Cada cópia continua aplicando seu próprio efeito e ocupa um dos cinco espaços disponíveis.")
			_adicionar_cartao("Consulte durante a partida", "Passe o mouse sobre uma relíquia no topo da HUD para ler sua descrição. Na pausa, a área SUA PARTIDA reúne as descrições das relíquias adquiridas e das peças especiais da bolsa.")
		5:
			resumo.text = "Escolha um modo e construa sua estratégia ao avançar."
			_adicionar_cartao("Modo Padrão", "Enfrente a sequência de fases do jogo. Cada fase tem sua própria meta, limite de peças e velocidade. Vença a última fase para concluir a partida.")
			_adicionar_cartao("Modo Infinito", "Avance por fases geradas com dificuldade crescente. As metas aumentam e o desafio continua enquanto você conseguir sobreviver.")
			_adicionar_cartao("Escolha suas recompensas", "Entre as fases, escolha as recompensas oferecidas para fortalecer sua estratégia. Novas peças entram na bolsa e podem ser sorteadas nos turnos seguintes; as relíquias passam a acompanhar a partida.")
			_adicionar_cartao("Ajuste sua bolsa", "Na recompensa de peças, você pode pular a oferta ou usar REMOVER PEÇA para retirar uma peça da bolsa. Escolha com cuidado quais formatos e efeitos quer manter.")
	rolagem.set_deferred("scroll_vertical", 0)


func _adicionar_controles() -> void:
	var coluna: VBoxContainer = _cartao("Comandos do jogo")
	for acao in Configuracoes.ACOES_CONTROLE:
		var linha := HBoxContainer.new()
		var nome: Label = _rotulo(Configuracoes.ACOES_CONTROLE[acao], &"Claro", 24)
		nome.size_flags_stretch_ratio = 1.4
		linha.add_child(nome)
		var teclas: Label = _rotulo(_teclas(acao), &"SecundarioPixel", 22)
		teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha.add_child(teclas)
		coluna.add_child(linha)


func _teclas(acao: String) -> String:
	var nomes: PackedStringArray = []
	for codigo in Configuracoes.obter_teclas(acao):
		nomes.append(NOMES_TECLAS.get(codigo, OS.get_keycode_string(codigo)))
	return " / ".join(nomes)


func _adicionar_especiais() -> void:
	var pecas: Array[Peca] = [load("res://entities/pecas/peca_bomba.tres"),
		load("res://entities/pecas/peca_fantasma_j.tres"), load("res://entities/pecas/peca_areia_l.tres"),
		load("res://entities/pecas/peca_vidro_i.tres"), load("res://entities/pecas/peca_cofre_o.tres")]
	var descricoes: Array[String] = [
		"Ao travar, explode uma área de 3 × 3 ao seu redor. Os blocos destruídos também podem pontuar.",
		"Atravessa blocos fixos. Use %s para materializar: só as células vazias recebem blocos. Ela também se fixa automaticamente quando não consegue mais descer." % _teclas("materializar_fantasma"),
		"Ao travar, cada bloco cai verticalmente até encontrar apoio. Os blocos voltam a cair se perderem o suporte, ajudando a preencher espaços abaixo.",
		"Seus blocos aumentam o multiplicador ao pontuar, mas quebram quando um bloco que não é vidro fica em cima deles.",
		pecas[4].descricao,
	]
	for i in range(pecas.size()):
		var coluna: VBoxContainer = _cartao(pecas[i].nome_do_tipo_especial)
		var cabecalho := HBoxContainer.new()
		var imagem := TextureRect.new()
		imagem.custom_minimum_size = Vector2(64, 64)
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		imagem.texture = _textura_da_peca(pecas[i])
		imagem.modulate = pecas[i].obter_cor_visual()
		cabecalho.add_child(imagem)
		cabecalho.add_child(_rotulo(descricoes[i], &"Claro", 24))
		coluna.add_child(cabecalho)


func _textura_da_peca(peca: Peca) -> Texture2D:
	match peca.id_fonte_tiles:
		1: return load("res://entities/pecas/texturas/bomba.png")
		2: return load("res://entities/pecas/texturas/areia.svg")
		3: return load("res://entities/pecas/texturas/cofre.svg")
	var textura := AtlasTexture.new()
	textura.atlas = load("res://entities/pecas/texturas/tetrominoes.png")
	textura.region = Rect2(Vector2(peca.coords_no_atlas) * 32.0, Vector2(32, 32))
	return textura


func _adicionar_exemplo() -> void:
	var coluna: VBoxContainer = _cartao("Uma linha tem 10 casas")
	var exemplo := EXEMPLO_LINHA.new()
	exemplo.name = "ExemploLinha"
	exemplo.custom_minimum_size.y = 200
	coluna.add_child(exemplo)
	var dica: Label = _rotulo("A peça I pode preencher as quatro casas que faltam. A silhueta indica o ponto de aterrissagem.", &"Claro", 24)
	coluna.add_child(dica)
	var botao := Button.new()
	botao.text = "Mostrar encaixe"
	botao.custom_minimum_size.y = 52
	botao.pressed.connect(func():
		exemplo.alternar()
		botao.text = "Reiniciar exemplo" if exemplo.encaixada else "Mostrar encaixe"
		dica.text = "Linha completa! Ela será eliminada, liberando espaço e gerando pontos." if exemplo.encaixada else "A peça I pode preencher as quatro casas que faltam. A silhueta indica o ponto de aterrissagem."
	)
	coluna.add_child(botao)


func _adicionar_cartao(nome: String, texto: String) -> void:
	_cartao(nome).add_child(_rotulo(texto, &"Claro", 24))


func _cartao(nome: String) -> VBoxContainer:
	var cartao := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("002f3d")
	estilo.border_color = Color("66324c")
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 20
	estilo.content_margin_right = 20
	estilo.content_margin_top = 18
	estilo.content_margin_bottom = 18
	cartao.add_theme_stylebox_override("panel", estilo)
	conteudo.add_child(cartao)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	cartao.add_child(coluna)
	coluna.add_child(_rotulo(nome, &"TituloClaro", 28))
	return coluna


func _rotulo(texto: String, variacao: StringName, tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = variacao
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rotulo


func _ajustar_painel() -> void:
	var tamanho := Vector2(minf(1560, maxf(0, size.x - 64)), minf(940, maxf(0, size.y - 64)))
	painel.size = tamanho
	painel.position = (size - tamanho) / 2.0
