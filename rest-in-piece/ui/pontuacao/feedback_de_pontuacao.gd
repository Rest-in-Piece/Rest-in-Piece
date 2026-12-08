
# feedback da pontuação:
#  - PAINEL DE BÔNUS (logo abaixo do painel da pontuação): contador de combo e "chips" que
#    mostram o quanto o combo e as múltiplas linhas somaram ao multiplicador e quantos pontos
#    isso rendeu na jogada
#  - faíscas saindo do número enquanto a contagem da pontuação sobe
# Só LÊ o ContextoPontuacao emitido em AutoBus.jogada_resolvida.

class_name FeedbackDePontuacao
extends ComponenteDinamico

const ESPACO_ABAIXO: float = 12.0
const ESTILO_PAINEL: StyleBox = preload("res://ui/themes/panel_interface_principal.tres")

var _painel_pontuacao: Control
var _painel_bonus: PanelContainer
var _rotulo_combo: Label
var _chips: HFlowContainer
var _faiscas: CPUParticles2D
var _tween_painel: Tween
var _tween_chips: Tween
var _geracao: int = 0
var _tempo: float = 0.0
var _valor_exibido: int = 0
var _ultima_mudanca: float = 0.0
var _contando: bool = false


func _ao_iniciar() -> void:
	_painel_pontuacao = hud.get_node_or_null("PainelPontuacao") as Control
	if config.painel_de_bonus_ativo and _painel_pontuacao != null:
		_criar_painel_de_bonus()
		AutoBus.jogada_resolvida.connect(_on_jogada_resolvida)
		tabuleiro.jogo_iniciado.connect(_limpar)
	if config.faiscas_na_pontuacao_ativas:
		_criar_faiscas()
	set_process(_faiscas != null)


# ---------- painel de bônus ----------

func _criar_painel_de_bonus() -> void:
	_painel_bonus = PanelContainer.new()
	_painel_bonus.name = "PainelBonus"
	_painel_bonus.theme = TEMA
	_painel_bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_bonus.visible = false
	_painel_bonus.add_theme_stylebox_override("panel", ESTILO_PAINEL)
	hud.add_child(_painel_bonus)
	hud.move_child(_painel_bonus, hud.get_node("Veu").get_index())
	
	var caixa := HBoxContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("separation", 14)
	_painel_bonus.add_child(caixa)
	
	_rotulo_combo = Label.new()
	_rotulo_combo.theme_type_variation = &"ContadorPixel"
	_rotulo_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_combo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_combo.visible = false
	caixa.add_child(_rotulo_combo)
	
	_chips = HFlowContainer.new()
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chips.add_theme_constant_override("h_separation", 8)
	_chips.add_theme_constant_override("v_separation", 6)
	caixa.add_child(_chips)
	
	# o painel acompanha o da pontuação (inclusive quando ele desliza na entrada da fase)
	_painel_pontuacao.item_rect_changed.connect(_alinhar_painel)
	_alinhar_painel.call_deferred()


func _alinhar_painel() -> void:
	if _painel_pontuacao == null or _painel_bonus == null:
		return
	_painel_bonus.position = _painel_pontuacao.position \
			+ Vector2(0.0, _painel_pontuacao.size.y + ESPACO_ABAIXO)
	_painel_bonus.size = Vector2(_painel_pontuacao.size.x, 0.0)


func _on_jogada_resolvida(contexto: ContextoPontuacao) -> void:
	_geracao += 1
	var geracao: int = _geracao
	_limpar_chips()
	
	var novos: Array[Control] = []
	var linhas: int = contexto.linhas_destruidas
	if contexto.bonus_linhas > 0.0:
		novos.append(_criar_chip("%s +%s" % [ConfigInterface.nome_das_linhas(linhas),
				AnimadorDePontuacao._formatar_multiplicador(contexto.bonus_linhas)], COR_AMEIXA))
	if contexto.bonus_combo > 0.0:
		novos.append(_criar_chip("COMBO ×%d +%s" % [contexto.combo,
				AnimadorDePontuacao._formatar_multiplicador(contexto.bonus_combo)], COR_DESTAQUE))
	if config.mostrar_ganho_em_pontos and not novos.is_empty():
		var ganho: int = _calcular_ganho_dos_bonus(contexto)
		if ganho > 0:
			novos.append(_criar_chip("RENDEU +%s PTS" % formatar_numero(ganho), COR_FUNDO))
	if contexto.combo_perdido >= 2:
		novos.append(_criar_chip("COMBO ×%d PERDIDO" % contexto.combo_perdido, COR_NEUTRA))
	
	_atualizar_rotulo_combo(contexto.combo)
	
	var mostrar: bool = _rotulo_combo.visible or not novos.is_empty()
	if not mostrar:
		_painel_bonus.visible = false
		return
	
	var estava_visivel: bool = _painel_bonus.visible
	_painel_bonus.visible = true
	_alinhar_painel()
	_mostrar_chips(novos)
	_pulsar_painel(estava_visivel)
	
	# os detalhes somem depois de um tempo; o contador de combo fica enquanto o combo durar
	await get_tree().create_timer(config.duracao_do_destaque_s, false).timeout
	if geracao != _geracao:
		return
	_esvaziar_chips_com_fade()


func _mostrar_chips(chips: Array[Control]) -> void:
	if _tween_chips != null and _tween_chips.is_valid():
		_tween_chips.kill()
	if chips.is_empty():
		return
	_tween_chips = create_tween().set_parallel(true)
	for i in range(chips.size()):
		var chip: Control = chips[i]
		chip.modulate.a = 0.0
		_chips.add_child(chip)
		_tween_chips.tween_property(chip, "modulate:a", 1.0, 0.18).set_delay(0.08 * i)


func _esvaziar_chips_com_fade() -> void:
	if _tween_chips != null and _tween_chips.is_valid():
		_tween_chips.kill()
	if _chips.get_child_count() == 0:
		_depois_do_fade()
		return
	_tween_chips = create_tween().set_parallel(true)
	for chip in _chips.get_children():
		_tween_chips.tween_property(chip, "modulate:a", 0.0, 0.3)
	_tween_chips.chain().tween_callback(_depois_do_fade)


func _depois_do_fade() -> void:
	_limpar_chips()
	if not _rotulo_combo.visible:
		_painel_bonus.visible = false


func _pulsar_painel(ja_visivel: bool) -> void:
	if _tween_painel != null and _tween_painel.is_valid():
		_tween_painel.kill()
	var f: float = clampf(config.fator(), 0.0, 1.5)
	_painel_bonus.pivot_offset = _painel_bonus.size / 2.0
	_painel_bonus.scale = Vector2.ONE * (1.0 + (0.05 if ja_visivel else 0.1) * f)
	_tween_painel = create_tween()
	_tween_painel.tween_property(_painel_bonus, "scale", Vector2.ONE, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _atualizar_rotulo_combo(combo: int) -> void:
	if not config.indicador_de_combo_ativo or combo < 1:
		_rotulo_combo.visible = false
		return
	_rotulo_combo.visible = true
	_rotulo_combo.text = "COMBO ×%d" % combo
	# combo 1 ainda não rende nada: fica discreto. Do 2º em diante ganha cor e cresce
	_rotulo_combo.add_theme_color_override("font_color", COR_DESTAQUE if combo >= 2 else COR_NEUTRA)
	_rotulo_combo.add_theme_font_size_override("font_size", 28 + mini(combo, 8) * 2)


# quanto os bônus de combo e de linhas valeram em pontos. O multiplicador é aditivo, então o
# valor é fichas x bônus; relíquias que MULTIPLICAM o multiplicador depois também escalam o bônus
func _calcular_ganho_dos_bonus(contexto: ContextoPontuacao) -> int:
	var bonus: float = contexto.bonus_linhas + contexto.bonus_combo
	if bonus <= 0.0 or contexto.zerado:
		return 0
	var fator_posterior: float = 1.0
	if contexto.registro != null:
		for passo in contexto.registro.passos:
			if passo.tipo == PassoDePontuacao.Tipo.MULTIPLICAR_MULTIPLICADOR:
				fator_posterior *= passo.valor
	return int(round(contexto.fichas * bonus * fator_posterior))


func _criar_chip(texto: String, cor_fundo: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor_fundo
	estilo.set_corner_radius_all(5)
	estilo.content_margin_left = 10.0
	estilo.content_margin_right = 10.0
	estilo.content_margin_top = 3.0
	estilo.content_margin_bottom = 3.0
	chip.add_theme_stylebox_override("panel", estilo)
	
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = &"ContadorPixel"
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", 20)
	rotulo.add_theme_color_override("font_color", COR_CLARA)
	chip.add_child(rotulo)
	return chip


func _limpar_chips() -> void:
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()


func _limpar() -> void:
	_geracao += 1
	_limpar_chips()
	_rotulo_combo.visible = false
	_painel_bonus.visible = false


# ---------- faíscas da pontuação ----------

func _criar_faiscas() -> void:
	_faiscas = CPUParticles2D.new()
	_faiscas.emitting = false
	_faiscas.amount = maxi(int(round(16.0 * clampf(config.fator(config.intensidade_das_faiscas), 0.1, 3.0))), 2)
	_faiscas.lifetime = 0.55
	_faiscas.direction = Vector2.UP
	_faiscas.spread = 70.0
	_faiscas.initial_velocity_min = 70.0
	_faiscas.initial_velocity_max = 160.0
	_faiscas.gravity = Vector2(0.0, 320.0)
	_faiscas.scale_amount_min = 3.0
	_faiscas.scale_amount_max = 6.0
	_faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_faiscas.emission_sphere_radius = 22.0
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	gradiente.colors = PackedColorArray([COR_OURO, COR_DESTAQUE, Color(COR_DESTAQUE, 0.0)])
	_faiscas.color_ramp = gradiente
	camada.add_child(_faiscas)


# o animador escreve a pontuação aos poucos: enquanto o número sobe, saem faíscas
func _process(delta: float) -> void:
	_tempo += delta
	var valor: int = hud.label_pontuacao.text.to_int()
	if valor > _valor_exibido:
		if not _contando:
			_contando = true
			_posicionar_faiscas()
		_faiscas.emitting = true
		_ultima_mudanca = _tempo
	elif valor < _valor_exibido:
		_contando = false
		_faiscas.emitting = false
	_valor_exibido = valor
	
	if _contando and _tempo - _ultima_mudanca > 0.18:
		_contando = false
		_faiscas.emitting = false


func _posicionar_faiscas() -> void:
	var area: Rect2 = hud.label_pontuacao.get_global_rect()
	_faiscas.global_position = Vector2(area.position.x + minf(area.size.x * 0.4, 130.0), area.get_center().y)
