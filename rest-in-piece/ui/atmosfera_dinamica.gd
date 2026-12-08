
# atmosfera da tela da partida:
#  - (opcional) TEXTURA DE FUNDO de teste, definida em ConfigInterface.textura_de_fundo
#  - fundo vivo (FundoVivo) por trás de tudo, no FundoInterface do HUD
#  - (desligado por padrão) vinheta vermelha pulsando com a altura da pilha
#  - moldura do tabuleiro que brilha ao limpar linhas. O "bater como coração" com a tensão
#    só existe se ConfigInterface.moldura_bate_com_tensao estiver ligado (padrão: desligado)

class_name AtmosferaDinamica
extends ComponenteDinamico

const CODIGO_VINHETA: String = """
shader_type canvas_item;

uniform vec4 cor : source_color = vec4(0.8, 0.12, 0.25, 1.0);
uniform float intensidade = 0.0;
uniform float pulso = 2.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1.0, 0.85);
	float borda = smoothstep(0.35, 0.85, length(p));
	float batida = 0.75 + 0.25 * sin(TIME * pulso);
	COLOR = vec4(cor.rgb, borda * intensidade * batida);
}
"""

var _fundo: FundoVivo
var _textura_de_fundo: TextureRect
var _material_vinheta: ShaderMaterial
var _moldura: Control
var _tensao_alvo: float = 0.0
var _tensao: float = 0.0
var _flash: float = 0.0
var _tempo: float = 0.0
var _forca_anterior: float = 0.0


func _ao_iniciar() -> void:
	var camada_do_fundo: Node = hud.get_node_or_null("FundoInterface")
	if camada_do_fundo != null:
		var posicao_do_fundo: int = 1  # logo depois do painel "Fundo"
		if config.textura_de_fundo != null:
			_criar_textura_de_fundo(camada_do_fundo)
			posicao_do_fundo = 2
		if config.fundo_vivo_ativo:
			_fundo = FundoVivo.criar(config)
			# com a textura, o cemitério (silhuetas de lápides) sai
			_fundo.sem_silhuetas = config.textura_de_fundo != null
			camada_do_fundo.add_child(_fundo)
			camada_do_fundo.move_child(_fundo, posicao_do_fundo)
	
	if config.vinheta_de_tensao_ativa:
		_criar_vinheta()
	if config.moldura_reativa_ativa:
		_moldura = hud.get_node_or_null("FundoInterface/MolduraTabuleiro") as Control
		tabuleiro.linhas_destruidas.connect(_on_linhas_destruidas)
	
	if config.vinheta_de_tensao_ativa or (_moldura != null and config.moldura_bate_com_tensao):
		tabuleiro.blocos_fixados_alterados.connect(_atualizar_tensao_alvo)
	set_process(_material_vinheta != null or _moldura != null)


func _criar_textura_de_fundo(camada_do_fundo: Node) -> void:
	_textura_de_fundo = TextureRect.new()
	_textura_de_fundo.name = "TexturaDeFundo"
	_textura_de_fundo.texture = config.textura_de_fundo
	_textura_de_fundo.modulate = config.cor_da_textura_de_fundo
	_textura_de_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_textura_de_fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_textura_de_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_do_fundo.add_child(_textura_de_fundo)
	_textura_de_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_do_fundo.move_child(_textura_de_fundo, 1)


func _criar_vinheta() -> void:
	var camada_vinheta := CanvasLayer.new()
	camada_vinheta.name = "VinhetaDeTensao"
	camada_vinheta.layer = 3  # acima do HUD (2), abaixo do menu de pausa (10)
	add_child(camada_vinheta)
	
	var retangulo := ColorRect.new()
	retangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retangulo.color = Color.WHITE
	camada_vinheta.add_child(retangulo)
	retangulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var shader := Shader.new()
	shader.code = CODIGO_VINHETA
	_material_vinheta = ShaderMaterial.new()
	_material_vinheta.shader = shader
	retangulo.material = _material_vinheta


func _atualizar_tensao_alvo() -> void:
	if tabuleiro.blocos_fixados.is_empty():
		_tensao_alvo = 0.0
		return
	var linha_mais_alta: int = tabuleiro.LINHAS
	for posicao: Vector2i in tabuleiro.blocos_fixados:
		linha_mais_alta = mini(linha_mais_alta, posicao.y)
	var altura: int = tabuleiro.LINHAS - linha_mais_alta + 1
	var faixa: int = maxi(config.altura_de_tensao_maxima - config.altura_de_tensao_minima, 1)
	_tensao_alvo = clampf(float(altura - config.altura_de_tensao_minima) / float(faixa), 0.0, 1.0)


func _on_linhas_destruidas(linhas: Array[LinhaPontuada]) -> void:
	_flash = minf(_flash + 0.4 * linhas.size(), 1.5)


func _process(delta: float) -> void:
	_tempo += delta
	# fora da partida (recompensas, derrota) a tensão some
	var alvo: float = _tensao_alvo if tabuleiro.jogo_rodando else 0.0
	_tensao = lerpf(_tensao, alvo, 1.0 - exp(-delta * 2.5))
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	
	if _material_vinheta != null:
		var forca_vinheta: float = clampf(config.intensidade_da_vinheta * config.intensidade_global, 0.0, 2.0)
		_material_vinheta.set_shader_parameter("intensidade", _tensao * 0.6 * forca_vinheta)
		_material_vinheta.set_shader_parameter("pulso", 2.0 + 5.0 * _tensao)
	
	if _moldura != null:
		var batida: float = 0.5 + 0.5 * sin(_tempo * (2.0 + 5.0 * _tensao))
		var da_tensao: float = _tensao * batida * 0.7 if config.moldura_bate_com_tensao else 0.0
		var forca: float = (da_tensao + _flash) * clampf(config.fator(), 0.0, 1.5)
		if forca > 0.001 or _forca_anterior > 0.001:
			_moldura.self_modulate = Color(1.0 + 1.2 * forca, 1.0 + 0.5 * forca, 1.0 + 0.8 * forca)
			_forca_anterior = forca
