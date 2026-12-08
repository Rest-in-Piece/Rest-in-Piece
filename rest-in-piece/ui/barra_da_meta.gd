
# progresso da meta: barra (assets BarTrack + BarFill_sage) com marcos sob o número da meta, cor
# do número da pontuação indo pro destaque conforme o progresso e pulso do painel perto da meta.
# Lê o que o HUD MOSTRA (não o valor lógico), então a barra acompanha a animação de contagem.

class_name BarraDaMeta
extends ComponenteDinamico

const ESTILO_TRILHO: EstiloPixelArt = preload("res://ui/themes/estilos/barra_trilho.tres")
const ESTILO_PREENCHIMENTO: EstiloPixelArt = preload("res://ui/themes/estilos/barra_preenchimento.tres")

var _painel: Control
var _barra: Control
var _trilho: EstiloPixelArt
var _preenchimento: EstiloPixelArt
var _exibido: float = 0.0
var _brilho: float = 0.0
var _tempo: float = 0.0
var _cor_base_pontuacao: Color
var _em_pulso: bool = false


func _ao_iniciar() -> void:
	_painel = hud.get_node_or_null("PainelMeta") as Control
	_cor_base_pontuacao = hud.label_pontuacao.get_theme_color("font_color")
	if config.barra_da_meta_ativa and _painel != null:
		_criar_barra()
	var algo_ativo: bool = config.barra_da_meta_ativa or config.cor_da_pontuacao_pelo_progresso_ativa \
			or config.pulso_perto_da_meta_ativo
	set_process(algo_ativo)


func _criar_barra() -> void:
	# cópias: o brilho muda a modulação do preenchimento, e o recurso é compartilhado
	_trilho = ESTILO_TRILHO.duplicate() as EstiloPixelArt
	_preenchimento = ESTILO_PREENCHIMENTO.duplicate() as EstiloPixelArt
	
	_barra = Control.new()
	_barra.name = "BarraDaMeta"
	_barra.custom_minimum_size = Vector2(0.0, _trilho.tamanho_natural().y)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.find_child("Conteudo", true, false).add_child(_barra)
	_barra.draw.connect(_desenhar)


func _process(delta: float) -> void:
	_tempo += delta
	var meta: int = hud.label_meta.text.to_int()
	var pontos: int = hud.label_pontuacao.text.to_int()
	var alvo: float = clampf(float(pontos) / float(meta), 0.0, 1.0) if meta > 0 else 0.0
	
	var antes: float = _exibido
	_exibido = lerpf(_exibido, alvo, 1.0 - exp(-delta * 9.0))
	if absf(_exibido - alvo) < 0.0008:
		_exibido = alvo
	
	# cruzou um marco: a barra dá um clarão
	for marco in config.marcos_da_meta:
		if antes < marco and _exibido >= marco:
			_brilho = 1.0
	_brilho = maxf(_brilho - delta * 2.5, 0.0)
	
	var mudou: bool = not is_equal_approx(antes, _exibido)
	if config.cor_da_pontuacao_pelo_progresso_ativa and mudou:
		_pintar_pontuacao()
	_atualizar_pulso()
	
	if _barra != null and (mudou or _brilho > 0.0 or _em_pulso):
		_barra.queue_redraw()


func _pintar_pontuacao() -> void:
	var forca: float = smoothstep(0.0, 1.0, _exibido) * clampf(config.intensidade_global, 0.0, 1.0)
	var cor: Color = _cor_base_pontuacao.lerp(COR_DESTAQUE, forca)
	hud.label_pontuacao.add_theme_color_override("font_color", cor)


func _atualizar_pulso() -> void:
	var deve_pulsar: bool = config.pulso_perto_da_meta_ativo and _painel != null \
			and _exibido >= config.fracao_do_pulso and _exibido < 1.0
	if deve_pulsar:
		var onda: float = 0.5 + 0.5 * sin(_tempo * 5.0)
		var tom: Color = Color.WHITE.lerp(Color(1.0, 0.8, 0.88), onda * clampf(config.intensidade_global, 0.0, 1.0))
		_painel.modulate = Color(tom.r, tom.g, tom.b, _painel.modulate.a)
	elif _em_pulso and _painel != null:
		_painel.modulate = Color(1.0, 1.0, 1.0, _painel.modulate.a)
	_em_pulso = deve_pulsar


func _desenhar() -> void:
	var tamanho: Vector2 = _barra.size
	_barra.draw_style_box(_trilho, Rect2(Vector2.ZERO, tamanho))
	
	if _exibido > 0.0:
		# o 9-slice precisa de uma largura mínima pras bordas não se sobreporem
		var minimo: float = float(_preenchimento.margem_esquerda + _preenchimento.margem_direita) * _preenchimento.escala
		var largura: float = maxf(tamanho.x * _exibido, minimo)
		
		# perto de 100% o verde esquenta pro dourado; o clarão dos marcos e o pulso clareiam
		var tom: Color = Color.WHITE.lerp(Color(1.4, 1.2, 0.6), smoothstep(0.85, 1.0, _exibido))
		if _em_pulso:
			tom = tom.lerp(Color(1.3, 1.3, 1.3), 0.4 * (0.5 + 0.5 * sin(_tempo * 8.0)))
		tom = tom.lerp(Color(1.5, 1.5, 1.5), _brilho * 0.5)
		_preenchimento.modulacao = tom
		_barra.draw_style_box(_preenchimento, Rect2(Vector2.ZERO, Vector2(minf(largura, tamanho.x), tamanho.y)))
	
	for marco in config.marcos_da_meta:
		var x: float = tamanho.x * marco
		var atingido: bool = _exibido >= marco
		var cor_marco: Color = Color(COR_CLARA, 0.9) if atingido else Color(COR_ARDOSIA, 0.55)
		_barra.draw_rect(Rect2(x - 1.0, 0.0, 2.0, tamanho.y), cor_marco)
