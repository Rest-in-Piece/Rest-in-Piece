
# vida nos painéis de próxima peça e reserva:
#  - as peças flutuam de leve e ganham um halo pulsante por trás
#  - a peça "voa" do painel de onde veio (próxima ou reserva) até o tabuleiro
#  - ao guardar uma peça (hold), ela voa do tabuleiro até a reserva, girando
# O HUD reposiciona os mapas das prévias (centralizar_previas); o balanço soma por cima disso.

class_name AnimacoesDasPecas
extends ComponenteDinamico

const TAMANHO_HALO: float = 150.0
const ESCALA_TABULEIRO: float = 1.28
const ESCALA_PROXIMA: float = 1.0
const ESCALA_RESERVA: float = 0.89

static var _textura_halo: GradientTexture2D

var _tempo: float = 0.0
var _estado_proxima: Dictionary = {"base": Vector2.ZERO, "aplicado": Vector2.INF}
var _estado_reserva: Dictionary = {"base": Vector2.ZERO, "aplicado": Vector2.INF}
var _halo_proxima: Sprite2D
var _halo_reserva: Sprite2D
var _ultimo_turno: int = -1
var _primeira_do_jogo: bool = true
var _reserva_ocupada: bool = false
var _proxima_veio_da_reserva: bool = false


func _ao_iniciar() -> void:
	set_process(config.pecas_vivas_ativas)
	if config.pecas_vivas_ativas:
		_halo_proxima = _criar_halo(hud.tile_map_proxima_peca)
		_halo_reserva = _criar_halo(hud.tile_map_peca_armazenada)
	tabuleiro.jogo_iniciado.connect(_on_jogo_iniciado)
	if config.transicao_de_peca_ativa:
		tabuleiro.peca_em_jogo_desenhada.connect(_on_peca_em_jogo_desenhada)
	tabuleiro.peca_armazenada_alterada.connect(_on_peca_armazenada_alterada)


func _on_jogo_iniciado() -> void:
	# a primeira peça da fase não vem de nenhum painel: nada de voo
	_primeira_do_jogo = true
	_reserva_ocupada = false
	_proxima_veio_da_reserva = false


# ---------- balanço e halo ----------

func _process(delta: float) -> void:
	_tempo += delta
	var f: float = config.fator(config.intensidade_das_pecas_vivas)
	_animar_mapa(hud.tile_map_proxima_peca, hud.area_proxima_peca, _estado_proxima, _halo_proxima, f, 0.0)
	_animar_mapa(hud.tile_map_peca_armazenada, hud.area_peca_armazenada, _estado_reserva, _halo_reserva, f, 1.7)


func _animar_mapa(mapa: TileMapLayer, area: Control, estado: Dictionary, halo: Sprite2D, f: float, fase: float) -> void:
	# se outro script reposicionou o mapa (centralizar_previas), essa é a nova base
	if mapa.position != estado["aplicado"]:
		estado["base"] = mapa.position
	var base: Vector2 = estado["base"]
	var novo: Vector2 = base + Vector2(0.0, sin(_tempo * 2.4 + fase) * 3.0 * f)
	mapa.position = novo
	estado["aplicado"] = novo
	
	if halo != null:
		var vazio: bool = mapa.get_used_rect().size == Vector2i.ZERO
		halo.visible = not vazio
		halo.global_position = area.get_global_rect().get_center()
		var pulso: float = 0.5 + 0.5 * sin(_tempo * 2.0 + fase)
		halo.modulate = Color(COR_DESTAQUE, (0.10 + 0.08 * pulso) * clampf(f, 0.0, 1.5))


# o halo fica logo ANTES do mapa na árvore: atrás das peças, na frente do painel
func _criar_halo(mapa: TileMapLayer) -> Sprite2D:
	var halo := Sprite2D.new()
	halo.texture = _obter_textura_halo()
	halo.scale = Vector2.ONE * (TAMANHO_HALO / 128.0)
	halo.modulate = Color(COR_DESTAQUE, 0.0)
	hud.add_child(halo)
	hud.move_child(halo, mapa.get_index())
	return halo


static func _obter_textura_halo() -> GradientTexture2D:
	if _textura_halo == null:
		var gradiente := Gradient.new()
		gradiente.offsets = PackedFloat32Array([0.0, 1.0])
		gradiente.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		_textura_halo = GradientTexture2D.new()
		_textura_halo.gradient = gradiente
		_textura_halo.fill = GradientTexture2D.FILL_RADIAL
		_textura_halo.fill_from = Vector2(0.5, 0.5)
		_textura_halo.fill_to = Vector2(1.0, 0.5)
		_textura_halo.width = 128
		_textura_halo.height = 128
	return _textura_halo


# ---------- voos ----------

# uma peça nova entrou em jogo (criar_peca incrementa o turno antes de desenhar)
func _on_peca_em_jogo_desenhada(peca: Peca, posicoes: Array[Vector2i]) -> void:
	if tabuleiro.turno_atual == _ultimo_turno:
		return
	_ultimo_turno = tabuleiro.turno_atual
	
	var da_reserva: bool = _proxima_veio_da_reserva
	_proxima_veio_da_reserva = false
	if _primeira_do_jogo:
		_primeira_do_jogo = false
		return
	if posicoes.is_empty() or peca == null:
		return
	
	var origem_area: Control = hud.area_peca_armazenada if da_reserva else hud.area_proxima_peca
	var escala_origem: float = ESCALA_RESERVA if da_reserva else ESCALA_PROXIMA
	var destino: Vector2 = _centro_no_tabuleiro(posicoes)
	_criar_voo(peca, origem_area.get_global_rect().get_center(), destino,
			escala_origem, ESCALA_TABULEIRO, config.duracao_da_transicao, 0.0)


func _on_peca_armazenada_alterada(peca_guardada: Peca, _atlas: Vector2i) -> void:
	# se a reserva estava vazia, a peça nova vem da próxima; senão vem da reserva
	_proxima_veio_da_reserva = _reserva_ocupada
	_reserva_ocupada = true
	if not config.animacao_de_reserva_ativa or peca_guardada == null:
		return
	
	# neste ponto a peça antiga já foi apagada, mas pos_atual e peca_ativa ainda são dela
	var celulas: Array[Vector2i] = []
	for deslocamento in tabuleiro.peca_ativa:
		celulas.append(tabuleiro.pos_atual + deslocamento)
	if celulas.is_empty():
		return
	_criar_voo(peca_guardada, _centro_no_tabuleiro(celulas),
			hud.area_peca_armazenada.get_global_rect().get_center(),
			ESCALA_TABULEIRO, ESCALA_RESERVA, 0.3, PI)


func _centro_no_tabuleiro(celulas: Array[Vector2i]) -> Vector2:
	var soma := Vector2.ZERO
	for celula in celulas:
		soma += tabuleiro.to_global(tabuleiro.map_to_local(celula))
	return soma / float(celulas.size())


func _criar_voo(peca: Peca, de: Vector2, para: Vector2, escala_de: float, escala_para: float,
		duracao: float, giro: float) -> void:
	var textura: Texture2D = TexturaDePeca.criar(peca, tabuleiro.tile_set)
	if textura == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = textura
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.self_modulate = peca.obter_cor_visual()
	sprite.scale = Vector2.ONE * escala_de
	camada.add_child(sprite)
	sprite.global_position = de
	
	var f: float = clampf(config.fator(), 0.3, 2.0)
	var tempo: float = duracao / f
	var tween: Tween = sprite.create_tween().set_parallel(true)
	tween.tween_property(sprite, "global_position", para, tempo) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "scale", Vector2.ONE * escala_para, tempo)
	if giro != 0.0:
		tween.tween_property(sprite, "rotation", giro, tempo)
	tween.tween_property(sprite, "modulate:a", 0.0, tempo * 0.6).set_delay(tempo * 0.4)
	tween.chain().tween_callback(sprite.queue_free)
