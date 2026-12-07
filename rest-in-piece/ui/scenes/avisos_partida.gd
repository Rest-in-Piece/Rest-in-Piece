extends Control

@export_range(1, 10) var pecas_para_alerta: int = 5
@export_range(1, 10) var linhas_livres_para_alerta: int = 4

@onready var cartoes: VBoxContainer = $Cartoes
@onready var aviso_pecas: PanelContainer = $Cartoes/PoucasPecas
@onready var titulo_pecas: Label = $Cartoes/PoucasPecas/Conteudo/Titulo
@onready var aviso_pilha: PanelContainer = $Cartoes/PilhaAlta
@onready var titulo_pilha: Label = $Cartoes/PilhaAlta/Conteudo/Titulo
@onready var descricao_pilha: Label = $Cartoes/PilhaAlta/Conteudo/Descricao
@onready var moldura: Panel = $Moldura
@onready var faixa_topo: ColorRect = $FaixaTopo

var em_partida: bool = false
var pecas_restantes: int = -1
var linhas_livres: int = 20

var _contador: Label
var _contador_tinha_cor: bool = false
var _cor_original: Color
var _tempo_pulso: float = 0.0
var _estilo_pecas: StyleBoxFlat
var _estilo_pilha: StyleBoxFlat
var _painel_proxima: PanelContainer
var _painel_tinha_estilo: bool = false
var _estilo_painel_original: StyleBox
var _estilo_painel_alerta: StyleBoxFlat
var _contorno_ativo: bool = false


func _ready() -> void:
	_estilo_pecas = aviso_pecas.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	_estilo_pilha = aviso_pilha.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	aviso_pecas.add_theme_stylebox_override("panel", _estilo_pecas)
	aviso_pilha.add_theme_stylebox_override("panel", _estilo_pilha)
	_sincronizar()


func configurar_contador(contador: Label) -> void:
	_contador = contador
	_contador_tinha_cor = contador.has_theme_color_override("font_color")
	_cor_original = contador.get_theme_color("font_color")


func configurar_painel_proxima(painel: PanelContainer) -> void:
	_painel_proxima = painel
	_painel_tinha_estilo = painel.has_theme_stylebox_override("panel")
	_estilo_painel_original = painel.get_theme_stylebox("panel")
	_estilo_painel_alerta = _estilo_painel_original.duplicate() as StyleBoxFlat
	_estilo_painel_alerta.shadow_offset = Vector2.ZERO
	_sincronizar()


func reiniciar() -> void:
	pecas_restantes = -1
	linhas_livres = 20
	_tempo_pulso = 0.0
	definir_em_partida(false)


func definir_em_partida(ativa: bool) -> void:
	em_partida = ativa
	_sincronizar()


func atualizar_pecas(posicionadas: int, maximas: int) -> void:
	pecas_restantes = maxi(0, maximas - posicionadas) if maximas > 0 else -1
	_sincronizar()


func atualizar_altura_pilha(livres: int) -> void:
	linhas_livres = maxi(0, livres)
	_sincronizar()


func organizar(area_tabuleiro: Rect2, posicao_cartoes: Vector2) -> void:
	moldura.position = area_tabuleiro.position - Vector2(6, 6)
	moldura.size = area_tabuleiro.size + Vector2(12, 12)
	var celula: Vector2 = area_tabuleiro.size / Vector2(12, 22)
	faixa_topo.position = area_tabuleiro.position + celula
	faixa_topo.size = Vector2(celula.x * 10, celula.y * (linhas_livres_para_alerta + 1))
	cartoes.position = posicao_cartoes
	cartoes.size.x = 272


func _sincronizar() -> void:
	var poucas: bool = em_partida and pecas_restantes > 0 and pecas_restantes <= pecas_para_alerta
	var alta: bool = em_partida and linhas_livres <= linhas_livres_para_alerta
	aviso_pecas.visible = poucas
	aviso_pilha.visible = alta
	moldura.visible = alta
	faixa_topo.visible = alta
	if poucas:
		titulo_pecas.text = "ÚLTIMA PEÇA" if pecas_restantes == 1 else "RESTAM %d PEÇAS" % pecas_restantes
	if alta:
		titulo_pilha.text = "TOPO EM RISCO" if linhas_livres <= 2 else "PILHA ALTA"
		descricao_pilha.text = "Sem linhas livres no topo." if linhas_livres == 0 else \
				("%d %s no topo." % [linhas_livres, "linha livre" if linhas_livres == 1 else "linhas livres"])
	cartoes.reset_size()
	_atualizar_contorno(poucas)
	set_process(poucas or alta)
	_process(0.0)


func _atualizar_contorno(ativo: bool) -> void:
	if _painel_proxima == null:
		return
	if ativo:
		_estilo_painel_alerta.set_border_width_all(4 if pecas_restantes <= 2 else 3)
		_estilo_painel_alerta.shadow_size = 14 if pecas_restantes <= 2 else 8
		if not _contorno_ativo:
			_painel_proxima.add_theme_stylebox_override("panel", _estilo_painel_alerta)
	elif _contorno_ativo:
		if _painel_tinha_estilo:
			_painel_proxima.add_theme_stylebox_override("panel", _estilo_painel_original)
		else:
			_painel_proxima.remove_theme_stylebox_override("panel")
	_contorno_ativo = ativo


func _process(delta: float) -> void:
	_tempo_pulso += delta
	var pulso: float = (sin(_tempo_pulso * TAU * 0.9) + 1.0) / 2.0
	var destaque := Color("cc2649")
	if _contorno_ativo:
		var critico: bool = pecas_restantes <= 2
		_estilo_painel_alerta.border_color = destaque.lerp(Color("ff3a5e"), pulso)
		_estilo_painel_alerta.shadow_color = Color(destaque, lerpf(0.35 if critico else 0.2, 0.65 if critico else 0.45, pulso))
	_estilo_pecas.border_color = destaque.lerp(Color("fafafc"), pulso * 0.35) if aviso_pecas.visible and pecas_restantes <= 2 else Color("66324c")
	_estilo_pilha.border_color = destaque.lerp(Color("fafafc"), pulso * 0.35) if aviso_pilha.visible and linhas_livres <= 2 else Color("66324c")
	if _contador != null:
		if aviso_pecas.visible:
			_contador.add_theme_color_override("font_color", destaque.lerp(Color("992c4b"), pulso * 0.45) if pecas_restantes <= 2 else destaque)
		elif _contador_tinha_cor:
			_contador.add_theme_color_override("font_color", _cor_original)
		else:
			_contador.remove_theme_color_override("font_color")
	moldura.modulate.a = lerpf(0.45, 0.95, pulso) if linhas_livres <= 2 else 0.75
	faixa_topo.color.a = 0.09 if linhas_livres <= 2 else 0.05
