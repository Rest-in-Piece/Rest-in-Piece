
# textos que sobem perto do tabuleiro ("TRIPLA!", "TETRIS!", "T-SPIN DUPLA!", "COMBO ×3").
# São nós temporários, filhos do tabuleiro (como o EfeitoQuebraVidro), que se apagam sozinhos.

class_name CalloutsDeJogada
extends ComponenteDinamico


func _ao_iniciar() -> void:
	AutoBus.jogada_resolvida.connect(_on_jogada_resolvida)


func _on_jogada_resolvida(contexto: ContextoPontuacao) -> void:
	var intensidade: float = clampf(config.fator(config.intensidade_dos_callouts), 0.0, 1.6)
	if intensidade <= 0.01:
		return
	
	var linhas: int = contexto.linhas_destruidas
	var partes: PackedStringArray = []
	var cor: Color = COR_CLARA
	
	if contexto.teve_spin():
		partes.append(contexto.tipo_spin.to_upper())
		cor = Color(0.55, 0.85, 1.0)
	if linhas >= 2 or (linhas == 1 and (config.callout_em_linha_simples or contexto.teve_spin())):
		partes.append(ConfigInterface.nome_das_linhas(linhas))
	if linhas == 4:
		cor = COR_OURO
	
	# bomba que só explodiu blocos (nenhuma linha completa)
	if partes.is_empty() and linhas == 0 and not contexto.linhas.is_empty():
		partes.append("BOOM")
		cor = Color(1.0, 0.55, 0.2)
	
	var combo_visivel: bool = config.callout_de_combo_ativo and contexto.combo >= 2 and linhas > 0
	if partes.is_empty() and not combo_visivel:
		return
	
	var centro: Vector2 = _centro_de_referencia()
	var forca: int = mini(maxi(linhas, 1), 4)
	if not partes.is_empty():
		_lancar(" ".join(partes) + "!", int((30 + 8 * forca) * intensidade), cor, centro, 0.0, intensidade)
	if combo_visivel:
		var deslocamento: Vector2 = Vector2(0.0, 44.0 * intensidade) if not partes.is_empty() else Vector2.ZERO
		_lancar("COMBO ×%d" % contexto.combo, int(28.0 * intensidade), COR_DESTAQUE.lightened(0.15),
				centro + deslocamento, 0.08, intensidade)


# perto de onde a última peça caiu, longe das bordas pra o texto não vazar do tabuleiro
func _centro_de_referencia() -> Vector2:
	var posicoes: Array[Vector2i] = tabuleiro.posicoes_ultima_peca
	var media := Vector2(5.5, 10.0)
	if not posicoes.is_empty():
		var soma := Vector2.ZERO
		for posicao in posicoes:
			soma += Vector2(posicao)
		media = soma / float(posicoes.size())
	var celula := Vector2i(clampi(roundi(media.x), 3, 8), clampi(roundi(media.y), 4, 18))
	return tabuleiro.map_to_local(celula)


func _lancar(texto: String, tamanho: int, cor: Color, centro: Vector2, atraso: float, intensidade: float) -> void:
	var rotulo := Label.new()
	rotulo.theme = TEMA
	rotulo.theme_type_variation = &"ResultadoPixel"
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.z_index = 30
	rotulo.add_theme_font_size_override("font_size", maxi(tamanho, 12))
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", COR_FUNDO)
	rotulo.add_theme_constant_override("outline_size", 8)
	tabuleiro.add_child(rotulo)
	rotulo.reset_size()
	rotulo.pivot_offset = rotulo.size / 2.0
	rotulo.position = centro - rotulo.size / 2.0
	rotulo.modulate.a = 0.0
	rotulo.scale = Vector2(0.4, 0.4)
	
	var distancia: float = 56.0 * intensidade
	var tween: Tween = rotulo.create_tween()
	if atraso > 0.0:
		tween.tween_interval(atraso)
	tween.tween_property(rotulo, "modulate:a", 1.0, 0.06)
	tween.parallel().tween_property(rotulo, "scale", Vector2.ONE * 1.15, 0.14) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(rotulo, "scale", Vector2.ONE, 0.1)
	tween.tween_property(rotulo, "position:y", rotulo.position.y - distancia, 0.9) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rotulo, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tween.tween_callback(rotulo.queue_free)
