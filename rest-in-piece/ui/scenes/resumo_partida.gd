extends Control

signal jogar_novamente

const CAMINHO_MENU: String = "res://ui/menu_inicial.tscn"
const METRICAS: Dictionary = {
	"fases_concluidas": "FASES CONCLUÍDAS",
	"linhas_completas": "LINHAS COMPLETAS",
	"pecas_posicionadas": "PEÇAS POSICIONADAS",
	"tempo_ativo": "TEMPO ATIVO",
	"melhor_jogada": "MELHOR JOGADA",
	"spins": "SPINS REALIZADOS",
}
const ABA_DESEMPENHO: int = 0
const ABA_INVENTARIO: int = 1
const ABA_RECORDES: int = 2
const COR_RECORDE_NOVO: Color = Color(0.8, 0.14902, 0.286275)

@onready var painel: PanelContainer = $Centro/Painel
@onready var titulo: Label = %Titulo
@onready var mensagem: Label = %Mensagem
@onready var modo: Label = %Modo
@onready var pagina_desempenho: ScrollContainer = %Desempenho
@onready var consulta: PanelContainer = %ConsultaPartida
@onready var aba_desempenho: Button = %AbaDesempenho
@onready var aba_inventario: Button = %AbaInventario
@onready var retrato: TextureRect = %Retrato
@onready var nome_personagem: Label = %NomePersonagem
@onready var titulo_personagem: Label = %TituloPersonagem
@onready var habilidade: Label = %Habilidade
@onready var pontos: Label = %Pontos
@onready var progresso: Label = %Progresso
@onready var barra_meta: ProgressBar = %BarraMeta
@onready var metricas: GridContainer = %Metricas
@onready var detalhes: Label = %Detalhes
@onready var botao_repetir: Button = %JogarNovamente

var _valores: Dictionary = {}

# recordes (montados por código)
var _aba_recordes: Button
var _pagina_recordes: ScrollContainer
var _aviso_recorde: Label
var _linha_entrada: HBoxContainer
var _campo_iniciais: LineEdit
var _botao_salvar: Button
var _grade_recordes: GridContainer
var _dados: Dictionary = {}
var _pontos_da_partida: int = 0
var _recorde_pendente: bool = false
var _posicao_salva: int = 0


func _ready() -> void:
	for chave: String in METRICAS:
		_criar_metrica(chave, METRICAS[chave])
	aba_desempenho.pressed.connect(_selecionar_aba.bind(ABA_DESEMPENHO))
	aba_inventario.pressed.connect(_selecionar_aba.bind(ABA_INVENTARIO))
	_criar_aba_recordes()
	botao_repetir.pressed.connect(_jogar_novamente)
	%MenuPrincipal.pressed.connect(_voltar_ao_menu)
	%SairDoJogo.pressed.connect(_sair)
	resized.connect(_ajustar_tamanho)
	_ajustar_tamanho()
	consulta.get_node("Conteudo/Titulo").text = "SUA COMPOSIÇÃO FINAL"
	consulta.get_node("Conteudo/Subtitulo").text = "Relíquias e peças especiais presentes na sua bolsa ao encerrar a partida."


func exibir(dados: Dictionary, tile_set: TileSet) -> void:
	var vitoria: bool = dados["vitoria"]
	var infinito: bool = dados["modo_infinito"]
	var estatisticas: Dictionary = dados["estatisticas"]
	titulo.text = "VITÓRIA!" if vitoria else "FIM DE PARTIDA"
	mensagem.text = "Você concluiu todas as fases. Cada encaixe fez a diferença!" if vitoria else dados["motivo"]
	modo.text = ("INFINITO · FASE %02d" % dados["fase_alcancada"]) if infinito else \
			("PADRÃO · FASE %02d / %02d" % [dados["fase_alcancada"], dados["total_fases"]])
	pontos.text = _numero(estatisticas["pontos_totais"])
	pontos.add_theme_font_size_override("font_size", 64 if pontos.text.length() <= 12 else 44)
	var pontos_da_fase: int = dados["pontos_da_fase"]
	var meta: int = dados["meta_da_fase"]
	progresso.text = "Última fase: %s / %s pontos" % [_numero(pontos_da_fase), _numero(meta)]
	barra_meta.max_value = maxi(1, meta)
	barra_meta.value = pontos_da_fase
	for chave: String in METRICAS:
		var valor: Label = _valores[chave]
		valor.text = _tempo(estatisticas[chave]) if chave == "tempo_ativo" else _numero(estatisticas[chave])
	var explodidos: int = estatisticas["blocos_explodidos"]
	detalhes.text = "%d Tetris (4 linhas)   ·   %d %s" % [estatisticas["tetris"], explodidos,
			"bloco explodido" if explodidos == 1 else "blocos explodidos"]
	_exibir_personagem(dados["personagem"], estatisticas["habilidades_usadas"])
	consulta.atualizar(dados["reliquias"], dados["pecas"], tile_set)
	
	_dados = dados
	_pontos_da_partida = estatisticas["pontos_totais"]
	_preparar_recordes()
	
	pagina_desempenho.scroll_vertical = 0
	_selecionar_aba(ABA_RECORDES if _recorde_pendente else ABA_DESEMPENHO)
	show()
	_ajustar_tamanho()
	if _recorde_pendente:
		_campo_iniciais.grab_focus()
	else:
		botao_repetir.grab_focus()


func _exibir_personagem(personagem: Personagem, usos: int) -> void:
	retrato.texture = personagem.obter_retrato() if personagem != null else null
	retrato.visible = retrato.texture != null
	nome_personagem.text = personagem.nome if personagem != null else "SEM PERSONAGEM"
	titulo_personagem.text = personagem.titulo if personagem != null else "Partida iniciada sem seleção de personagem."
	habilidade.text = "%s\n%d %s" % [personagem.habilidade.nome, usos,
			"ativação da habilidade" if usos == 1 else "ativações da habilidade"] \
			if personagem != null and personagem.habilidade != null else "Sem habilidade de personagem."


func _selecionar_aba(indice: int) -> void:
	pagina_desempenho.visible = indice == ABA_DESEMPENHO
	consulta.visible = indice == ABA_INVENTARIO
	_pagina_recordes.visible = indice == ABA_RECORDES
	# as abas formam um ButtonGroup: marcar a escolhida desmarca as outras
	match indice:
		ABA_DESEMPENHO:
			aba_desempenho.button_pressed = true
		ABA_INVENTARIO:
			aba_inventario.button_pressed = true
		ABA_RECORDES:
			_aba_recordes.button_pressed = true


func _ajustar_tamanho() -> void:
	painel.custom_minimum_size = Vector2(minf(1520.0, maxf(0.0, size.x - 64.0)),
			minf(920.0, maxf(0.0, size.y - 64.0)))


# ============================== RECORDES ==============================

func _criar_aba_recordes() -> void:
	_aba_recordes = Button.new()
	_aba_recordes.text = "RECORDES"
	_aba_recordes.toggle_mode = true
	_aba_recordes.button_group = aba_desempenho.button_group
	_aba_recordes.pressed.connect(_selecionar_aba.bind(ABA_RECORDES))
	aba_desempenho.get_parent().add_child(_aba_recordes)
	
	_pagina_recordes = ScrollContainer.new()
	_pagina_recordes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pagina_recordes.visible = false
	pagina_desempenho.get_parent().add_child(_pagina_recordes)
	_pagina_recordes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 18)
	_pagina_recordes.add_child(coluna)
	
	_aviso_recorde = _criar_rotulo("", &"Claro", 26, true)
	coluna.add_child(_aviso_recorde)
	
	_linha_entrada = HBoxContainer.new()
	_linha_entrada.add_theme_constant_override("separation", 16)
	coluna.add_child(_linha_entrada)
	_linha_entrada.add_child(_criar_rotulo("SUAS INICIAIS:", &"SecundarioPixel", 24, false))
	
	_campo_iniciais = LineEdit.new()
	_campo_iniciais.max_length = EstadoDaSessao.TAMANHO_INICIAIS
	_campo_iniciais.placeholder_text = "AAA"
	_campo_iniciais.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_campo_iniciais.custom_minimum_size = Vector2(180, 64)
	_campo_iniciais.add_theme_font_size_override("font_size", 40)
	_campo_iniciais.text_changed.connect(_ao_editar_iniciais)
	_campo_iniciais.text_submitted.connect(func(_texto: String): _salvar_recorde())
	_linha_entrada.add_child(_campo_iniciais)
	
	_botao_salvar = Button.new()
	_botao_salvar.text = "SALVAR RECORDE"
	_botao_salvar.theme_type_variation = &"PrimarioPixel"
	_botao_salvar.custom_minimum_size = Vector2(280, 64)
	_botao_salvar.disabled = true
	_botao_salvar.pressed.connect(_salvar_recorde)
	_linha_entrada.add_child(_botao_salvar)
	
	_grade_recordes = GridContainer.new()
	_grade_recordes.columns = 4
	_grade_recordes.add_theme_constant_override("h_separation", 40)
	_grade_recordes.add_theme_constant_override("v_separation", 12)
	coluna.add_child(_grade_recordes)


func _preparar_recordes() -> void:
	EstadoDaSessao.carregar_recordes()
	_posicao_salva = 0
	_recorde_pendente = EstadoDaSessao.entra_no_ranking(_pontos_da_partida)
	_campo_iniciais.text = ""
	_botao_salvar.disabled = true
	_linha_entrada.visible = _recorde_pendente
	
	if _recorde_pendente:
		_aviso_recorde.text = "NOVO RECORDE! %dº lugar, com %s pontos na fase %02d.\nDigite 3 letras ou números para se identificar." % [
				EstadoDaSessao.posicao_para(_pontos_da_partida), _numero(_pontos_da_partida), _dados["fase_alcancada"]]
	elif _pontos_da_partida > 0:
		_aviso_recorde.text = "Esta partida (%s pontos) não entrou entre os %d melhores." % [
				_numero(_pontos_da_partida), EstadoDaSessao.MAX_RECORDES]
	else:
		_aviso_recorde.text = "Marque pontos para entrar na lista de recordes."
	_atualizar_tabela()


func _atualizar_tabela() -> void:
	for filho in _grade_recordes.get_children():
		_grade_recordes.remove_child(filho)
		filho.queue_free()
	
	for cabecalho in ["#", "JOGADOR", "FASE", "PONTOS"]:
		_grade_recordes.add_child(_criar_rotulo(cabecalho, &"SecundarioPixel", 22, false))
	
	var recordes: Array[Dictionary] = EstadoDaSessao.recordes
	for i in range(recordes.size()):
		var entrada: Dictionary = recordes[i]
		var texto_fase: String = "FASE %02d" % entrada["fase"]
		if entrada["infinito"]:
			texto_fase += " ∞"
		var celulas: Array[String] = ["%d" % (i + 1), entrada["iniciais"], texto_fase, _numero(entrada["pontos"])]
		for texto in celulas:
			var rotulo: Label = _criar_rotulo(texto, &"ResultadoPixel", 32, false)
			if i + 1 == _posicao_salva:
				rotulo.add_theme_color_override("font_color", COR_RECORDE_NOVO)
			_grade_recordes.add_child(rotulo)
	
	if recordes.is_empty():
		var vazio: Label = _criar_rotulo("Nenhum recorde ainda.", &"Secundario", 24, false)
		_grade_recordes.add_child(vazio)
		for _i in range(3):
			_grade_recordes.add_child(Control.new())


func _ao_editar_iniciais(texto: String) -> void:
	var limpo: String = EstadoDaSessao.filtrar_iniciais(texto)
	if limpo != texto:
		var cursor: int = _campo_iniciais.caret_column
		_campo_iniciais.text = limpo
		_campo_iniciais.caret_column = mini(cursor, limpo.length())
	_botao_salvar.disabled = limpo.length() < EstadoDaSessao.TAMANHO_INICIAIS


func _salvar_recorde() -> void:
	if not _recorde_pendente or _campo_iniciais.text.length() < EstadoDaSessao.TAMANHO_INICIAIS:
		return
	_gravar_recorde(_campo_iniciais.text)
	_aviso_recorde.text = "Recorde salvo como %s!" % EstadoDaSessao.normalizar_iniciais(_campo_iniciais.text)
	_linha_entrada.hide()
	botao_repetir.grab_focus()


func _gravar_recorde(iniciais: String) -> void:
	_posicao_salva = EstadoDaSessao.registrar_recorde(iniciais, _dados["fase_alcancada"],
			_pontos_da_partida, _dados["modo_infinito"])
	_recorde_pendente = false
	_atualizar_tabela()


# se o jogador digitou algo e saiu sem confirmar, o recorde é salvo mesmo assim
func _salvar_se_digitado() -> void:
	if _recorde_pendente and not _campo_iniciais.text.is_empty():
		_gravar_recorde(_campo_iniciais.text)


func _criar_rotulo(texto: String, variacao: StringName, tamanho: int, quebra: bool) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = variacao
	rotulo.add_theme_font_size_override("font_size", tamanho)
	if quebra:
		rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rotulo


# ============================== DESEMPENHO ==============================

func _criar_metrica(chave: String, descricao: String) -> void:
	var cartao := PanelContainer.new()
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("002f3d")
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 20
	estilo.content_margin_right = 20
	estilo.content_margin_top = 16
	estilo.content_margin_bottom = 16
	cartao.add_theme_stylebox_override("panel", estilo)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 8)
	cartao.add_child(textos)
	var rotulo := Label.new()
	rotulo.text = descricao
	rotulo.theme_type_variation = &"Secundario"
	rotulo.add_theme_font_size_override("font_size", 18)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(rotulo)
	var valor := Label.new()
	valor.theme_type_variation = &"ResultadoPixel"
	valor.add_theme_font_size_override("font_size", 36)
	valor.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	textos.add_child(valor)
	_valores[chave] = valor
	metricas.add_child(cartao)


func _numero(valor: int) -> String:
	var texto: String = str(valor)
	var indice: int = texto.length() - 3
	while indice > 0:
		texto = texto.insert(indice, ".")
		indice -= 3
	return texto


func _tempo(segundos: float) -> String:
	var total: int = maxi(0, int(segundos))
	var minutos: int = int(total / 60.0)
	if minutos >= 60:
		return "%d:%02d:%02d" % [int(minutos / 60.0), minutos % 60, total % 60]
	return "%02d:%02d" % [minutos, total % 60]


func _jogar_novamente() -> void:
	if visible:
		_salvar_se_digitado()
		jogar_novamente.emit()


func _voltar_ao_menu() -> void:
	if not visible:
		return
	_salvar_se_digitado()
	var erro: Error = get_tree().change_scene_to_file(CAMINHO_MENU)
	if erro != OK:
		mensagem.text = "Não foi possível abrir o menu principal. Tente novamente."
		push_error("Não foi possível abrir o menu principal: %s" % error_string(erro))


func _sair() -> void:
	if visible:
		_salvar_se_digitado()
		get_tree().quit()
