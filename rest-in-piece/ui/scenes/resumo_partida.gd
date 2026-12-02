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


func _ready() -> void:
	for chave: String in METRICAS:
		_criar_metrica(chave, METRICAS[chave])
	aba_desempenho.pressed.connect(_selecionar_aba.bind(false))
	aba_inventario.pressed.connect(_selecionar_aba.bind(true))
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
	pagina_desempenho.scroll_vertical = 0
	_selecionar_aba(false)
	show()
	_ajustar_tamanho()
	botao_repetir.grab_focus()


func _exibir_personagem(personagem: Personagem, usos: int) -> void:
	retrato.texture = personagem.retrato if personagem != null else null
	retrato.visible = retrato.texture != null
	nome_personagem.text = personagem.nome if personagem != null else "SEM PERSONAGEM"
	titulo_personagem.text = personagem.titulo if personagem != null else "Partida iniciada sem seleção de personagem."
	habilidade.text = "%s\n%d %s" % [personagem.habilidade.nome, usos,
			"ativação da habilidade" if usos == 1 else "ativações da habilidade"] \
			if personagem != null and personagem.habilidade != null else "Sem habilidade de personagem."


func _selecionar_aba(inventario: bool) -> void:
	pagina_desempenho.visible = not inventario
	consulta.visible = inventario
	aba_desempenho.button_pressed = not inventario
	aba_inventario.button_pressed = inventario


func _ajustar_tamanho() -> void:
	painel.custom_minimum_size = Vector2(minf(1520.0, maxf(0.0, size.x - 64.0)),
			minf(920.0, maxf(0.0, size.y - 64.0)))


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
		jogar_novamente.emit()


func _voltar_ao_menu() -> void:
	if not visible:
		return
	var erro: Error = get_tree().change_scene_to_file(CAMINHO_MENU)
	if erro != OK:
		mensagem.text = "Não foi possível abrir o menu principal. Tente novamente."
		push_error("Não foi possível abrir o menu principal: %s" % error_string(erro))


func _sair() -> void:
	if visible:
		get_tree().quit()
