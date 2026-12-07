
# extras pensados pra mostra:
#  - RECORDE DA MOSTRA no canto da tela: o maior total de pontos de uma partida. Quem supera um
#    recorde anterior ganha um "NOVO RECORDE!"
#  - DICAS CONTEXTUAIS curtas na primeira partida da sessão (mover, queda imediata, reserva),
#    que somem sozinhas assim que o jogador faz a ação

class_name RecordeEDicas
extends ComponenteDinamico

const NOMES_TECLAS: Dictionary = {
	KEY_ESCAPE: "Esc", KEY_SPACE: "Espaço", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}
const ACOES_DE_MOVIMENTO: Array[String] = ["mover_esquerda", "mover_direita"]
const ACOES_DE_GIRO: Array[String] = ["rotacionar_sentido_horario", "rotacionar_sentido_anti_horario"]

# recorde
var _rotulo_recorde: Label
var _estatisticas_vistas: RefCounted
var _recorde_ao_comecar: int = 0

# dicas
var _toast: PanelContainer
var _rotulo_toast: Label
var _tween_toast: Tween
var _dica_atual: String = ""
var _tempo_da_dica: float = 0.0
var _tempo_total: float = 0.0
var _pecas_travadas: int = 0
var _moveu: bool = false
var _girou: bool = false
var _usou_queda: bool = false
var _usou_reserva: bool = false


func _ao_iniciar() -> void:
	if config.recorde_da_mostra_ativo:
		if config.persistir_recorde_em_arquivo:
			EstadoDaSessao.carregar_recorde()
		_criar_rotulo_recorde()
		AutoBus.jogada_resolvida.connect(_on_jogada_resolvida)
		AutoBus.partida_perdida.connect(_on_fim_de_fase_ou_partida)
		AutoBus.fase_concluida.connect(_on_fim_de_fase_ou_partida)
	
	if config.dicas_contextuais_ativas:
		_criar_toast()
		tabuleiro.peca_travada.connect(_on_peca_travada)
		tabuleiro.peca_armazenada_alterada.connect(_on_peca_armazenada_alterada)
	set_process(config.dicas_contextuais_ativas)


# ---------- recorde ----------

func _criar_rotulo_recorde() -> void:
	_rotulo_recorde = Label.new()
	_rotulo_recorde.theme = TEMA
	_rotulo_recorde.theme_type_variation = &"Secundario"
	_rotulo_recorde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_recorde.position = Vector2(24.0, 56.0)
	camada.add_child(_rotulo_recorde)
	_mostrar_recorde(false)


func _mostrar_recorde(novo: bool) -> void:
	if EstadoDaSessao.recorde <= 0:
		_rotulo_recorde.text = "RECORDE DA MOSTRA: -"
	elif novo:
		_rotulo_recorde.text = "NOVO RECORDE! %s" % formatar_numero(EstadoDaSessao.recorde)
	else:
		_rotulo_recorde.text = "RECORDE DA MOSTRA: %s" % formatar_numero(EstadoDaSessao.recorde)
	_rotulo_recorde.add_theme_color_override("font_color", COR_OURO if novo else Color(0.8, 0.805, 0.831))
	if novo:
		_rotulo_recorde.reset_size()
		_rotulo_recorde.pivot_offset = Vector2(0.0, _rotulo_recorde.size.y / 2.0)
		_rotulo_recorde.scale = Vector2(1.15, 1.15)
		create_tween().tween_property(_rotulo_recorde, "scale", Vector2.ONE, 0.25) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_jogada_resolvida(contexto: ContextoPontuacao) -> void:
	# as estatísticas são recriadas a cada partida nova: é aí que se guarda o recorde de partida
	if jogo.estatisticas != _estatisticas_vistas:
		_estatisticas_vistas = jogo.estatisticas
		_recorde_ao_comecar = EstadoDaSessao.recorde
	
	# a estatística só soma a jogada DEPOIS deste signal
	var total: int = jogo.estatisticas.pontos_totais + contexto.obter_pontuacao_final()
	if EstadoDaSessao.registrar_pontos(total):
		# só comemora quando existia um recorde anterior pra superar
		_mostrar_recorde(_recorde_ao_comecar > 0)


func _on_fim_de_fase_ou_partida(_pontuacao: int) -> void:
	if config.persistir_recorde_em_arquivo:
		EstadoDaSessao.salvar_recorde()


# ---------- dicas ----------

func _criar_toast() -> void:
	_toast = PanelContainer.new()
	_toast.theme = TEMA
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(COR_ARDOSIA, 0.94)
	estilo.border_color = COR_DESTAQUE
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(14.0)
	_toast.add_theme_stylebox_override("panel", estilo)
	
	_rotulo_toast = Label.new()
	_rotulo_toast.theme_type_variation = &"Claro"
	_rotulo_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_toast.custom_minimum_size = Vector2(540.0, 0.0)
	_rotulo_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_child(_rotulo_toast)
	camada.add_child(_toast)


func _on_peca_travada(_peca: Peca, casas_hard_drop: int) -> void:
	_pecas_travadas += 1
	if casas_hard_drop > 0:
		_usou_queda = true


func _on_peca_armazenada_alterada(_peca: Peca, _atlas: Vector2i) -> void:
	_usou_reserva = true


func _process(delta: float) -> void:
	_tempo_total += delta
	if not tabuleiro.jogo_rodando or jogo.indice_fase != 0:
		return
	
	for acao in ACOES_DE_MOVIMENTO:
		if Input.is_action_just_pressed(acao):
			_moveu = true
	for acao in ACOES_DE_GIRO:
		if Input.is_action_just_pressed(acao):
			_girou = true
	
	if _dica_atual.is_empty():
		_escolher_proxima_dica()
		return
	
	_tempo_da_dica += delta
	if _dica_cumprida(_dica_atual) or _tempo_da_dica > _duracao_maxima(_dica_atual):
		_encerrar_dica()


func _escolher_proxima_dica() -> void:
	var vistas: Dictionary = EstadoDaSessao.dicas_vistas
	if not vistas.has("mover") and _tempo_total > 1.5:
		_exibir_dica("mover")
	elif not vistas.has("queda") and _pecas_travadas >= 3 and not _usou_queda:
		_exibir_dica("queda")
	elif not vistas.has("reserva") and _pecas_travadas >= 5 and not _usou_reserva:
		_exibir_dica("reserva")


func _dica_cumprida(id: String) -> bool:
	match id:
		"mover":
			return _moveu and _girou
		"queda":
			return _usou_queda
		"reserva":
			return _usou_reserva
	return true


func _duracao_maxima(id: String) -> float:
	return 14.0 if id == "mover" else 8.0


func _texto_da_dica(id: String) -> String:
	match id:
		"mover":
			return "Mover: %s / %s   •   Girar: %s ou %s" % [_teclas("mover_esquerda"), _teclas("mover_direita"),
					_teclas("rotacionar_sentido_horario"), _teclas("rotacionar_sentido_anti_horario")]
		"queda":
			return "Aperte %s para derrubar a peça na hora." % _teclas("cair_imediatamente")
		"reserva":
			return "Aperte %s para guardar a peça na RESERVA." % _teclas("armazenar_peca")
	return ""


func _exibir_dica(id: String) -> void:
	_dica_atual = id
	_tempo_da_dica = 0.0
	_rotulo_toast.text = _texto_da_dica(id)
	_toast.visible = true
	_toast.reset_size()
	var tela: Vector2 = camada.get_viewport_rect().size
	_toast.position = Vector2(48.0, tela.y - _toast.size.y - 56.0)
	
	if _tween_toast != null and _tween_toast.is_valid():
		_tween_toast.kill()
	_toast.modulate.a = 0.0
	_tween_toast = create_tween()
	_tween_toast.tween_property(_toast, "modulate:a", 1.0, 0.25)


func _encerrar_dica() -> void:
	EstadoDaSessao.dicas_vistas[_dica_atual] = true
	_dica_atual = ""
	if _tween_toast != null and _tween_toast.is_valid():
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_property(_toast, "modulate:a", 0.0, 0.3)
	_tween_toast.tween_callback(_esconder_toast)


func _esconder_toast() -> void:
	if _dica_atual.is_empty():
		_toast.visible = false


func _teclas(acao: String) -> String:
	var nomes: PackedStringArray = []
	for codigo in Configuracoes.obter_teclas(acao):
		nomes.append(NOMES_TECLAS.get(codigo, OS.get_keycode_string(codigo)))
	return " / ".join(nomes)
