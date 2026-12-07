
# toca a "contagem" da pontuação de UMA jogada, seguindo a partitura (RegistroDePontuacao):
#   1. cada quadradinho que pontuou voa da posição dele até o ACUMULADOR (fichas, à direita
#      da pontuação). Relíquias pulsam na hora certa e mandam seus bônus até o acumulador ou
#      até o MULTIPLICADOR
#   2. acumulador x multiplicador se unem num número só
#   3. esse número se une à pontuação atual (contagem)
# SÓ cuida do visual e do áudio: não calcula nada (os valores vêm prontos nos passos) e não
# decide se o jogo pausa (isso é do GameManager). É criado pelo HUD, que o liga ao painel de
# pontuação. Os ajustes abaixo são preenchidos pelo GameManager a partir dos exports dele.
#
# FILA: várias jogadas podem pedir animação ao mesmo tempo (quando o jogo não pausa). Elas
# são tocadas uma por vez, na ordem.

class_name AnimadorDePontuacao
extends Control

const TEMA: Theme = preload("res://ui/themes/rest_in_piece.tres")
const COR_CONTORNO: Color = Color(0.0, 0.243137, 0.309804)

# tempos base, em segundos. Tudo é dividido pelo fator de velocidade (velocidade_global x intensidade)
const DURACAO_VOO: float = 0.34
const INTERVALO_ENTRE_BLOCOS: float = 0.035
const PAUSA_ENTRE_LINHAS: float = 0.10
const DURACAO_ATIVACAO: float = 0.22
const DURACAO_UNIAO_MULTIPLICACAO: float = 0.55
const DURACAO_UNIAO_PONTUACAO: float = 0.60
## balanço (rotação) dos números, em graus. Cresce com a intensidade
const BALANCO_GRAUS: float = 1.6
const FONTE_BOLHA: int = 28
const FONTE_BOLHA_RELIQUIA: int = 34
const FONTE_NUMERO: int = 40
## largura da área reservada ao lado da pontuação, onde ficam o acumulador e o multiplicador
const LARGURA_RESERVA: float = 170.0

# ---------- ajustes (o GameManager preenche) ----------
var velocidade_global: float = 1.0
## quanto a intensidade sobe a cada linha que terminou de animar
var intensidade_por_linha: float = 0.35
var intensidade_maxima: float = 2.0
var cor_fichas: Color = Color(0.16, 0.45, 0.92)
var cor_multiplicador: Color = Color(0.8, 0.14902, 0.286275)
var cor_perda: Color = Color(0.5, 0.5, 0.56)

# ---------- ligações com o resto do jogo ----------
## Vector2i (célula do tabuleiro) -> Vector2 (posição na tela)
var converter_posicao: Callable
## Reliquia -> Vector2 (centro do ícone na tela), ou Vector2.INF se ela não está na lista
var localizar_reliquia: Callable
## int -> void: escreve a pontuação no label do HUD
var mostrar_pontuacao: Callable

# ---------- nós ----------
var _painel: Control
var _label_pontuacao: Label
var _reserva: Control
var _acumulador: Label
var _multiplicador: Label
var _camada_bolhas: Control
var _som_deslocamento: SomUnico
var _som_uniao_multiplicacao: SomUnico
var _som_uniao_pontuacao: SomUnico

# ---------- estado ----------
signal _vez_liberada

var _geracao: int = 0  # sobe a cada cancelar(); coroutines antigas percebem e desistem
var _tickets: int = 0
var _ticket_da_vez: int = 0

var _pontuacao_exibida: int = 0
var _fichas_exibidas: float = 0.0
var _mult_exibido: float = 1.0
var _intensidade: float = 0.0
var _voos_pendentes: int = 0
var _tweens: Array = []
var _tweens_de_pop: Dictionary = {}
var _tempo: float = 0.0
var _balancando: bool = false
var _balancando_pontuacao: bool = false
var _centro_acumulador: Vector2
var _centro_multiplicador: Vector2
var _centro_pontuacao: Vector2


func _ready() -> void:
	theme = TEMA
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	_acumulador = _criar_label(FONTE_NUMERO, false)
	_multiplicador = _criar_label(FONTE_NUMERO, false)
	add_child(_acumulador)
	add_child(_multiplicador)
	_acumulador.hide()
	_multiplicador.hide()
	
	_camada_bolhas = Control.new()
	_camada_bolhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_camada_bolhas)
	_camada_bolhas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	_som_deslocamento = _criar_som()
	_som_uniao_multiplicacao = _criar_som()
	_som_uniao_pontuacao = _criar_som()


func _exit_tree() -> void:
	# Uma troca de cena também cancela as esperas e os voos ainda em andamento.
	cancelar()


# liga o animador ao painel de pontuação. Abre espaço, à direita do número da pontuação, pro
# acumulador e o multiplicador: o label da pontuação passa a morar numa linha (HBox) ao lado
# de uma área reservada
func configurar(painel: Control, label_pontuacao: Label) -> void:
	_painel = painel
	_label_pontuacao = label_pontuacao
	
	var conteudo: Node = _label_pontuacao.get_parent()
	var indice: int = _label_pontuacao.get_index()
	
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(linha)
	conteudo.move_child(linha, indice)
	
	_label_pontuacao.reparent(linha, false)
	_label_pontuacao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	_reserva = Control.new()
	_reserva.custom_minimum_size = Vector2(LARGURA_RESERVA, 0.0)
	_reserva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_reserva)


func configurar_sons(deslocamento: AudioStream, uniao_multiplicacao: AudioStream, uniao_pontuacao: AudioStream, volume_db: float, variacao_de_tom: float) -> void:
	_som_deslocamento.stream = deslocamento
	_som_uniao_multiplicacao.stream = uniao_multiplicacao
	_som_uniao_pontuacao.stream = uniao_pontuacao
	for som in [_som_deslocamento, _som_uniao_multiplicacao, _som_uniao_pontuacao]:
		som.volume_base_db = volume_db
		som.variacao_de_tom = variacao_de_tom


# o HUD avisa quando a pontuação é escrita por fora (início da fase, derrota...)
func sincronizar_pontuacao(valor: int) -> void:
	_pontuacao_exibida = valor


func _process(delta: float) -> void:
	if not _balancando and not _balancando_pontuacao:
		return
	_tempo += delta
	var amplitude: float = deg_to_rad(BALANCO_GRAUS) * (1.0 + _intensidade * 0.9)
	if _balancando:
		_acumulador.rotation = sin(_tempo * 11.0) * amplitude
		_multiplicador.rotation = sin(_tempo * 9.0 + 1.7) * amplitude
	if _balancando_pontuacao:
		_label_pontuacao.rotation = sin(_tempo * 12.0) * amplitude * 1.3


# ============================== FILA ==============================

# toca a jogada quando chegar a vez dela. Devolve false se foi cancelada (nova partida,
# derrota, fim de fase): quem chamou não deve continuar o que ia fazer
func tocar(contexto: ContextoPontuacao) -> bool:
	var g: int = _geracao
	var meu_ticket: int = _tickets
	_tickets += 1
	
	while meu_ticket != _ticket_da_vez:
		await _vez_liberada
		if g != _geracao:
			return false
	
	await _executar(contexto, g)
	if g != _geracao:
		return false
	
	_ticket_da_vez += 1
	_vez_liberada.emit()
	return true


# interrompe tudo na hora: animação atual, fila e bolinhas voando
func cancelar() -> void:
	_geracao += 1
	_tickets = 0
	_ticket_da_vez = 0
	_voos_pendentes = 0
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_tweens_de_pop.clear()
	if _camada_bolhas != null:
		for bolha in _camada_bolhas.get_children():
			bolha.queue_free()
	_finalizar_exibicao()
	_vez_liberada.emit()


# ============================== PARTITURA ==============================

func _executar(contexto: ContextoPontuacao, g: int) -> void:
	var registro: RegistroDePontuacao = contexto.registro
	if registro == null:
		return
	
	# sem números pra mostrar (só pulsos de relíquia): tudo acontece de uma vez
	if not registro.tem_matematica():
		for passo in registro.passos:
			_emitir_ativacao(passo)
		return
	
	_iniciar_exibicao()
	var passos: Array[PassoDePontuacao] = registro.passos
	var nova_linha: bool = true
	
	for i in range(passos.size()):
		var passo: PassoDePontuacao = passos[i]
		match passo.tipo:
			PassoDePontuacao.Tipo.ATIVAR_RELIQUIA:
				_emitir_ativacao(passo)
				# relíquias de bloco disparam uma atrás da outra: só espera quando o próximo
				# passo NÃO é um quadradinho (ex: o bônus da relíquia voando até o acumulador)
				var proximo: PassoDePontuacao = passos[i + 1] if i + 1 < passos.size() else null
				if proximo == null or proximo.tipo != PassoDePontuacao.Tipo.BLOCO:
					if not await _esperar(_d(DURACAO_ATIVACAO), g):
						return
			PassoDePontuacao.Tipo.BLOCO:
				if nova_linha:
					nova_linha = false
					_som_deslocamento.tocar_com_variacao(_intensidade * 0.03)
				_lancar_bloco(passo)
				if not await _esperar(_d(INTERVALO_ENTRE_BLOCOS), g):
					return
			PassoDePontuacao.Tipo.FIM_DE_LINHA:
				if not await _esperar_voos(g):
					return
				_aumentar_intensidade()
				nova_linha = true
				if not await _esperar(_d(PAUSA_ENTRE_LINHAS), g):
					return
			_:
				if not await _lancar_efeito_de_reliquia(passo, registro, g):
					return
	
	if not await _esperar_voos(g):
		return
	if not await _unir_acumulador_e_multiplicador(contexto, g):
		return
	if not await _unir_com_a_pontuacao(contexto, g):
		return
	_finalizar_exibicao()


func _emitir_ativacao(passo: PassoDePontuacao) -> void:
	if passo.tipo != PassoDePontuacao.Tipo.ATIVAR_RELIQUIA or passo.reliquia == null:
		return
	AutoBus.reliquia_ativada.emit(passo.reliquia)
	if not passo.posicoes.is_empty() and passo.reliquia.tem_efeitos_na_peca():
		AutoBus.reliquia_afetou_blocos.emit(passo.reliquia, passo.posicoes)


func _lancar_bloco(passo: PassoDePontuacao) -> void:
	var origem: Vector2 = _posicao_do_bloco(passo.posicoes[0])
	_lancar_bolha("+%d" % int(passo.valor), cor_fichas, origem, _acumulador,
			_ao_chegar_fichas.bind(passo.fichas_apos_soma, false))
	
	# multiplicador do próprio quadradinho (ex: vidro): vem logo atrás, em outra cor
	if not is_equal_approx(passo.fator, 1.0):
		_lancar_bolha("×" + _formatar_multiplicador(passo.fator), cor_multiplicador,
				origem + Vector2(0.0, -22.0), _acumulador,
				_ao_chegar_fichas.bind(passo.fichas_apos, false), FONTE_BOLHA, 0.07)


# bônus de relíquia (ou do jogo): sai do ícone da relíquia (ou da peça) até o alvo
func _lancar_efeito_de_reliquia(passo: PassoDePontuacao, registro: RegistroDePontuacao, g: int) -> bool:
	var origem: Vector2 = _origem_do_passo(passo, registro)
	_som_deslocamento.tocar_com_variacao(_intensidade * 0.03)
	
	match passo.tipo:
		PassoDePontuacao.Tipo.SOMAR_FICHAS:
			var perda: bool = passo.valor < 0.0
			var sinal: String = "-" if perda else "+"
			_lancar_bolha(sinal + _formatar_numero(absf(passo.valor)), cor_perda if perda else cor_fichas,
					origem, _acumulador, _ao_chegar_fichas.bind(passo.fichas_apos, perda), FONTE_BOLHA_RELIQUIA)
		PassoDePontuacao.Tipo.SOMAR_MULTIPLICADOR:
			_lancar_bolha(_prefixo_do_rotulo(passo) + "+" + _formatar_multiplicador(passo.valor), cor_multiplicador,
					origem, _multiplicador, _ao_chegar_multiplicador.bind(passo.multiplicador_apos), FONTE_BOLHA_RELIQUIA)
		PassoDePontuacao.Tipo.MULTIPLICAR_MULTIPLICADOR:
			_lancar_bolha("×" + _formatar_multiplicador(passo.valor), cor_multiplicador,
					origem, _multiplicador, _ao_chegar_multiplicador.bind(passo.multiplicador_apos), FONTE_BOLHA_RELIQUIA)
	
	return await _esperar_voos(g)


# ============================== UNIÕES ==============================

# acumulador e multiplicador se aproximam, colidem e viram o produto
func _unir_acumulador_e_multiplicador(contexto: ContextoPontuacao, g: int) -> bool:
	# valores finais exatos (garante que o que aparece bate com a conta do jogo)
	_fichas_exibidas = contexto.fichas
	_mult_exibido = contexto.multiplicador
	_definir_texto(_acumulador, _texto_acumulador(contexto.fichas))
	_definir_texto(_multiplicador, _texto_multiplicador(contexto.multiplicador))
	_pop(_acumulador, 0.15)
	_pop(_multiplicador, 0.15)
	
	if not await _esperar(_d(0.18), g):
		return false
	
	_som_uniao_multiplicacao.tocar_com_variacao(_intensidade * 0.03)
	
	var duracao: float = _d(DURACAO_UNIAO_MULTIPLICACAO)
	var encontro: Vector2 = (_centro_acumulador + _centro_multiplicador) / 2.0
	var tween: Tween = _novo_tween().set_parallel(true)
	for label in [_acumulador, _multiplicador]:
		tween.tween_property(label, "position", encontro - label.size / 2.0, duracao) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(label, "scale", Vector2.ONE * 1.15, duracao)
	
	if not await _esperar(duracao, g):
		return false
	
	_multiplicador.hide()
	_definir_texto(_acumulador, "+" + str(contexto.obter_pontuacao_final()), encontro)
	_acumulador.scale = Vector2.ONE
	_pop(_acumulador, 0.55)
	
	return await _esperar(_d(0.22), g)


# o resultado voa até a pontuação atual e os números se unem (contagem)
func _unir_com_a_pontuacao(contexto: ContextoPontuacao, g: int) -> bool:
	var pontos: int = contexto.obter_pontuacao_final()
	_som_uniao_pontuacao.tocar_com_variacao(_intensidade * 0.03)
	
	var duracao_voo: float = _d(DURACAO_UNIAO_PONTUACAO * 0.55)
	var tween: Tween = _novo_tween().set_parallel(true)
	tween.tween_property(_acumulador, "position", _centro_pontuacao - _acumulador.size / 2.0, duracao_voo) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_acumulador, "scale", Vector2.ONE * 0.7, duracao_voo)
	if not await _esperar(duracao_voo, g):
		return false
	
	_acumulador.hide()
	var antes: int = _pontuacao_exibida
	var depois: int = antes + pontos
	
	_balancando_pontuacao = true
	_pop(_label_pontuacao, 0.25)
	var duracao_contagem: float = _d(DURACAO_UNIAO_PONTUACAO * 0.45)
	var contagem: Tween = _novo_tween()
	contagem.tween_method(_exibir_pontuacao, float(antes), float(depois), duracao_contagem)
	if not await _esperar(duracao_contagem + 0.08, g):
		return false
	
	_pontuacao_exibida = depois
	_exibir_pontuacao(float(depois))
	_balancando_pontuacao = false
	_label_pontuacao.rotation = 0.0
	return true


func _exibir_pontuacao(valor: float) -> void:
	if mostrar_pontuacao.is_valid():
		mostrar_pontuacao.call(int(round(valor)))


# ============================== EXIBIÇÃO ==============================

func _iniciar_exibicao() -> void:
	var area: Rect2 = _reserva.get_global_rect()
	if area.size.y < 40.0:  # layout ainda não calculado
		area = _label_pontuacao.get_global_rect()
	_centro_acumulador = Vector2(area.get_center().x, area.position.y + area.size.y * 0.30)
	_centro_multiplicador = Vector2(area.get_center().x, area.position.y + area.size.y * 0.72)
	_centro_pontuacao = _label_pontuacao.get_global_rect().get_center()
	
	_intensidade = 0.0
	_fichas_exibidas = 0.0
	_mult_exibido = 1.0
	_voos_pendentes = 0
	_tweens = _tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	
	_acumulador.add_theme_color_override("font_color", cor_fichas)
	_multiplicador.add_theme_color_override("font_color", cor_multiplicador)
	_resetar_label(_acumulador)
	_resetar_label(_multiplicador)
	_definir_texto(_acumulador, _texto_acumulador(0.0), _centro_acumulador)
	_definir_texto(_multiplicador, _texto_multiplicador(1.0), _centro_multiplicador)
	
	_acumulador.modulate.a = 0.0
	_multiplicador.modulate.a = 0.0
	var entrada: Tween = _novo_tween().set_parallel(true)
	entrada.tween_property(_acumulador, "modulate:a", 1.0, 0.12)
	entrada.tween_property(_multiplicador, "modulate:a", 1.0, 0.12)
	_balancando = true


func _finalizar_exibicao() -> void:
	_balancando = false
	_balancando_pontuacao = false
	_intensidade = 0.0
	if _acumulador != null:
		_acumulador.hide()
		_multiplicador.hide()
		_acumulador.rotation = 0.0
		_multiplicador.rotation = 0.0
	if _label_pontuacao != null:
		_label_pontuacao.rotation = 0.0
		_label_pontuacao.scale = Vector2.ONE


func _resetar_label(label: Label) -> void:
	label.scale = Vector2.ONE
	label.rotation = 0.0
	label.modulate = Color.WHITE
	label.show()


func _aumentar_intensidade() -> void:
	_intensidade = minf(_intensidade + intensidade_por_linha, intensidade_maxima)
	_pop(_acumulador, 0.12)


func _ao_chegar_fichas(fichas: float, perda: bool) -> void:
	_fichas_exibidas = fichas
	_definir_texto(_acumulador, _texto_acumulador(fichas))
	_pop(_acumulador, 0.28 if perda else 0.18)


func _ao_chegar_multiplicador(multiplicador: float) -> void:
	_mult_exibido = multiplicador
	_definir_texto(_multiplicador, _texto_multiplicador(multiplicador))
	_pop(_multiplicador, 0.3)


# ============================== BOLINHAS ==============================

# um número que voa da origem até o alvo, em curva. O "ao_chegar" roda na chegada
func _lancar_bolha(texto: String, cor: Color, origem: Vector2, alvo: Label, ao_chegar: Callable,
		fonte: int = FONTE_BOLHA, atraso: float = 0.0) -> void:
	var bolha: Label = _criar_label(fonte + int(_intensidade * 4.0), true)
	bolha.text = texto
	bolha.add_theme_color_override("font_color", cor)
	_camada_bolhas.add_child(bolha)
	bolha.reset_size()
	bolha.pivot_offset = bolha.size / 2.0
	bolha.position = origem - bolha.size / 2.0
	
	var fim: Vector2 = alvo.position + alvo.size / 2.0
	var meio: Vector2 = (origem + fim) / 2.0
	var controle: Vector2 = meio + Vector2(randf_range(-60.0, 60.0), -randf_range(40.0, 110.0))
	
	_voos_pendentes += 1
	var tween: Tween = bolha.create_tween()
	if atraso > 0.0:
		tween.tween_interval(_d(atraso))
	tween.tween_method(_mover_bolha.bind(bolha, origem, controle, fim), 0.0, 1.0, _d(DURACAO_VOO)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_finalizar_bolha.bind(bolha, ao_chegar))


# curva de Bézier quadrática
func _mover_bolha(t: float, bolha: Label, p0: Vector2, p1: Vector2, p2: Vector2) -> void:
	if not is_instance_valid(bolha):
		return
	var u: float = 1.0 - t
	var ponto: Vector2 = (u * u) * p0 + (2.0 * u * t) * p1 + (t * t) * p2
	bolha.position = ponto - bolha.size / 2.0
	bolha.scale = Vector2.ONE * lerpf(1.15, 0.75, t)


func _finalizar_bolha(bolha: Label, ao_chegar: Callable) -> void:
	if ao_chegar.is_valid():
		ao_chegar.call()
	_voos_pendentes = maxi(_voos_pendentes - 1, 0)
	if is_instance_valid(bolha):
		bolha.queue_free()


# ============================== POSIÇÕES ==============================

func _posicao_do_bloco(celula: Vector2i) -> Vector2:
	if converter_posicao.is_valid():
		return converter_posicao.call(celula)
	return _centro_acumulador


func _origem_do_passo(passo: PassoDePontuacao, registro: RegistroDePontuacao) -> Vector2:
	if passo.reliquia != null and localizar_reliquia.is_valid():
		var centro: Vector2 = localizar_reliquia.call(passo.reliquia)
		if centro != Vector2.INF:
			return centro
	if not passo.posicoes.is_empty():
		var soma: Vector2 = Vector2.ZERO
		for posicao in passo.posicoes:
			soma += _posicao_do_bloco(posicao)
		return soma / float(passo.posicoes.size())
	return _centro_da_peca(registro)


# bônus do jogo (ex: spin) saem da peça que acabou de travar
func _centro_da_peca(registro: RegistroDePontuacao) -> Vector2:
	if registro.posicoes_peca.is_empty() or not converter_posicao.is_valid():
		return _centro_acumulador + Vector2(0.0, -120.0)
	var soma: Vector2 = Vector2.ZERO
	for celula in registro.posicoes_peca:
		soma += converter_posicao.call(celula)
	return soma / float(registro.posicoes_peca.size())


# ============================== UTILITÁRIOS ==============================

# fator de velocidade: o ajuste do jogo x a intensidade (que sobe a cada linha)
func _fator_velocidade() -> float:
	return maxf(velocidade_global, 0.05) * (1.0 + _intensidade * 0.45)

# duração base -> duração real
func _d(base: float) -> float:
	return base / _fator_velocidade()


# timers NÃO rodam durante a pausa do jogo (process_always = false), como os tweens.
# Devolve false se a animação foi cancelada enquanto esperava
func _esperar(segundos: float, g: int) -> bool:
	await get_tree().create_timer(segundos, false).timeout
	return g == _geracao


func _esperar_voos(g: int) -> bool:
	while _voos_pendentes > 0:
		await get_tree().process_frame
		if g != _geracao:
			return false
	return g == _geracao


func _novo_tween() -> Tween:
	var tween: Tween = create_tween()
	_tweens.append(tween)
	return tween


# aumento rápido de escala que volta ao normal. Cada pop substitui o anterior do mesmo nó
func _pop(no: Control, forca: float) -> void:
	var anterior: Tween = _tweens_de_pop.get(no)
	if anterior != null and anterior.is_valid():
		anterior.kill()
	no.pivot_offset = no.size / 2.0
	no.scale = Vector2.ONE * (1.0 + forca * (1.0 + _intensidade * 0.6))
	var tween: Tween = _novo_tween()
	tween.tween_property(no, "scale", Vector2.ONE, _d(0.2)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tweens_de_pop[no] = tween


# troca o texto mantendo o CENTRO do label no mesmo lugar (ou no "centro" informado)
func _definir_texto(label: Label, texto: String, centro: Vector2 = Vector2.INF) -> void:
	if centro == Vector2.INF:
		centro = label.position + label.size / 2.0
	label.text = texto
	label.reset_size()
	label.pivot_offset = label.size / 2.0
	label.position = centro - label.size / 2.0


func _criar_label(tamanho: int, com_contorno: bool) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"ContadorPixel"
	label.add_theme_font_size_override("font_size", tamanho)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if com_contorno:
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_color_override("font_outline_color", COR_CONTORNO)
	return label


func _criar_som() -> SomUnico:
	var som := SomUnico.new()
	add_child(som)
	return som


func _texto_acumulador(valor: float) -> String:
	return "+" + _formatar_numero(valor)

func _texto_multiplicador(valor: float) -> String:
	return "×" + _formatar_multiplicador(valor)

static func _formatar_numero(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(int(roundf(valor)))
	return "%.1f" % valor

static func _formatar_multiplicador(valor: float) -> String:
	var texto: String = "%.2f" % valor
	if texto.contains("."):
		texto = texto.rstrip("0").rstrip(".")
	return texto

func _prefixo_do_rotulo(passo: PassoDePontuacao) -> String:
	return "" if passo.rotulo.is_empty() else passo.rotulo + " "
