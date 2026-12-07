
# começo de fase: os painéis deslizam até o lugar e "FASE 01" aparece grande por um instante.
# O PainelPersonagem (e o painel de bônus) acompanham outros painéis sozinhos (ver
# PersonagemDaPartida e FeedbackDePontuacao), então aqui só somem e reaparecem (alfa).

class_name EntradaDeFase
extends ComponenteDinamico

# painel -> de que lado ele entra
const PAINEIS_QUE_DESLIZAM: Dictionary = {
	"PainelMeta": Vector2.LEFT,
	"PainelPontuacao": Vector2.LEFT,
	"Panel": Vector2.RIGHT,
	"PainelReserva": Vector2.RIGHT,
	"PanelContainer": Vector2.UP,
}
const PAINEIS_QUE_APARECEM: Array[String] = ["LabelReliquias", "LabelFaseAtual", "PainelPersonagem"]

var _geracao: int = 0


func _ao_iniciar() -> void:
	tabuleiro.jogo_iniciado.connect(_on_jogo_iniciado)


func _on_jogo_iniciado() -> void:
	_geracao += 1
	var geracao: int = _geracao
	
	if config.entrada_de_fase_ativa:
		_definir_alfa_dos_paineis(0.0)
		# a interface se organiza no fim do quadro: espera pra pegar as posições finais
		for _i in range(2):
			await get_tree().process_frame
			if geracao != _geracao:
				return
		_animar_entrada()
	
	if config.splash_da_fase_ativo:
		_mostrar_splash()


func _definir_alfa_dos_paineis(alfa: float) -> void:
	for nome in PAINEIS_QUE_DESLIZAM:
		var painel := hud.get_node_or_null(nome as String) as Control
		if painel != null:
			painel.modulate.a = alfa
	for nome in PAINEIS_QUE_APARECEM:
		var painel := hud.get_node_or_null(nome) as Control
		if painel != null:
			painel.modulate.a = alfa


func _animar_entrada() -> void:
	var f: float = clampf(config.fator(), 0.3, 2.0)
	var tween: Tween = create_tween().set_parallel(true)
	var ordem: int = 0
	
	for nome in PAINEIS_QUE_DESLIZAM:
		var painel := hud.get_node_or_null(nome as String) as Control
		if painel == null:
			continue
		var destino: Vector2 = painel.position
		var atraso: float = ordem * 0.07
		painel.position = destino + (PAINEIS_QUE_DESLIZAM[nome] as Vector2) * 70.0 * f
		tween.tween_property(painel, "position", destino, 0.45 / f).set_delay(atraso) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(painel, "modulate:a", 1.0, 0.3 / f).set_delay(atraso)
		ordem += 1
	
	for nome in PAINEIS_QUE_APARECEM:
		var painel := hud.get_node_or_null(nome) as Control
		if painel != null:
			tween.tween_property(painel, "modulate:a", 1.0, 0.4 / f).set_delay(0.3)


func _mostrar_splash() -> void:
	var texto_fase: String = hud.label_fase_atual.text.split(" / ")[0]
	var texto_meta: String = "META: %s" % hud.label_meta.text
	var tela: Vector2 = camada.get_viewport_rect().size
	
	var titulo: Label = _criar_rotulo(texto_fase, &"TituloMenu", 72)
	var subtitulo: Label = _criar_rotulo(texto_meta, &"TituloClaro", 32)
	titulo.position = Vector2((tela.x - titulo.size.x) / 2.0, tela.y * 0.36)
	subtitulo.position = Vector2((tela.x - subtitulo.size.x) / 2.0, titulo.position.y + titulo.size.y + 4.0)
	
	var f: float = clampf(config.fator(), 0.3, 2.0)
	var tween: Tween = create_tween().set_parallel(true)
	for rotulo in [titulo, subtitulo]:
		rotulo.modulate.a = 0.0
		rotulo.scale = Vector2(0.7, 0.7)
		tween.tween_property(rotulo, "modulate:a", 1.0, 0.25 / f)
		tween.tween_property(rotulo, "scale", Vector2.ONE, 0.3 / f) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(rotulo, "modulate:a", 0.0, 0.35 / f).set_delay(1.1 / f)
	tween.chain().tween_callback(_liberar_splash.bind([titulo, subtitulo]))


func _liberar_splash(rotulos: Array) -> void:
	for rotulo in rotulos:
		if is_instance_valid(rotulo):
			rotulo.queue_free()


func _criar_rotulo(texto: String, variacao: StringName, tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.theme = TEMA
	rotulo.theme_type_variation = variacao
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_outline_color", COR_FUNDO)
	rotulo.add_theme_constant_override("outline_size", 10)
	camada.add_child(rotulo)
	rotulo.reset_size()
	rotulo.pivot_offset = rotulo.size / 2.0
	return rotulo
