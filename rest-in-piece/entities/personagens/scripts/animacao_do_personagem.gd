
# dá vida ao painel do personagem SEM texturas novas:
#  - o retrato respira (shader que estica o desenho a partir da base)
#  - reage a linhas, Tetris, pilha alta e à ultimate (brilho, tremida, pulo, tom avermelhado)
#  - fala em balões curtos
#  - a ultimate pronta ganha destaque (moldura, barra e texto pulsando)
# Usa só o que o PainelPersonagem expõe e os signals do tabuleiro, do AutoBus e do
# ControleDeHabilidade.

class_name AnimacaoDoPersonagem
extends ComponenteDinamico

const CODIGO_SHADER: String = """
shader_type canvas_item;

uniform vec2 tamanho = vec2(100.0);
uniform float respiracao = 0.012;
uniform float velocidade = 1.7;
uniform float salto = 0.0;
uniform float tremor = 0.0;
uniform vec4 cor_flash : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform vec4 cor_tensao : source_color = vec4(0.8, 0.15, 0.25, 1.0);
uniform float tensao = 0.0;

varying vec4 cor_mod;

void vertex() {
	cor_mod = COLOR;
	float onda = sin(TIME * velocidade);
	VERTEX.y += (VERTEX.y - tamanho.y) * respiracao * onda;
	VERTEX.y -= salto;
	VERTEX.x += sin(TIME * 70.0) * tremor;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float pulso = 0.6 + 0.4 * sin(TIME * 3.0 * (1.0 + tensao));
	vec3 rgb = mix(base.rgb, cor_tensao.rgb, tensao * 0.25 * pulso);
	rgb = mix(rgb, cor_flash.rgb, flash);
	COLOR = vec4(rgb, base.a) * cor_mod;
}
"""

const EVENTOS_PRIORITARIOS: Array[String] = ["derrota", "fase_concluida", "tetris"]

const ESTILO_BALAO: StyleBox = preload("res://ui/themes/estilos/balao_fala.tres")
## onde fica a ponta do balão, na largura dele (0 = esquerda, 0.5 = meio, 1 = direita).
## Ajuste conforme o desenho do Bubble_white_down
const PONTA_X_RELATIVO: float = 0.5
## quanto o balão desce sobre o topo do painel do personagem
const SOBREPOSICAO_NO_PAINEL: float = 40.0

# humor seco e frases curtas, no tom de cada personagem. A chave é o nome em minúsculas
const FALAS: Dictionary = {
	"morgana": {
		"inicio": ["Mais uma noite de trabalho.", "Vamos enterrar essa meta."],
		"primeira_linha": ["Uma a menos. Seguimos.", "Linha enterrada."],
		"tetris": ["Isso foi um enterro em massa.", "Quatro de uma vez. Nada mal."],
		"spin": ["Giro perfeito.", "Encaixou. Que surpresa."],
		"pilha_alta": ["O topo está perto. Calma.", "Se precisar, a pá resolve."],
		"poucas_pecas": ["Poucas peças. Foco.", "O relógio da cova está correndo."],
		"ultimate_pronta": ["A pá está pronta.", "Limpeza de Cova à disposição."],
		"ultimate_usada": ["Terra revirada.", "Limpo."],
		"fase_concluida": ["Descanse em paz, fase.", "Serviço feito."],
		"derrota": ["Hoje a cova foi minha.", "Até coveiro tropeça."],
	},
	"thalrion": {
		"inicio": ["Observe o padrão.", "Tudo é cálculo."],
		"primeira_linha": ["O primeiro passo.", "Previsível."],
		"tetris": ["Exatamente como planejei.", "Quatro. Perfeito."],
		"spin": ["Uma brecha, aproveitada.", "Elegante."],
		"pilha_alta": ["Espaço em falta. Atenção.", "Isso exige cautela."],
		"poucas_pecas": ["Restam poucas peças.", "O tempo é um recurso."],
		"ultimate_pronta": ["O espectro aguarda.", "Pronto para atravessar."],
		"ultimate_usada": ["Os mortos passam.", "Sem resistência."],
		"fase_concluida": ["Como esperado.", "Próximo."],
		"derrota": ["Um erro de cálculo.", "Registrado. Aprendido."],
	},
	"aurelius": {
		"inicio": ["Hora do experimento!", "Isso vai funcionar. Acho."],
		"primeira_linha": ["Funcionou!", "Primeira reação!"],
		"tetris": ["BOOM! Digo... TETRIS!", "Quatro linhas! Eu planejei isso!"],
		"spin": ["Ops, deu certo!", "Girou! Eu juro que foi de propósito."],
		"pilha_alta": ["Isso não estava no plano!", "Hmm, está alto demais..."],
		"poucas_pecas": ["Acabando os ingredientes!", "Rápido, rápido!"],
		"ultimate_pronta": ["A poção está borbulhando!", "Pronto para transmutar!"],
		"ultimate_usada": ["Transmutação!", "Quase explodiu. Quase."],
		"fase_concluida": ["Experimento concluído!", "Funcionou de novo!"],
		"derrota": ["Eu estava quase lá!", "Anotado: não fazer isso."],
	},
	"padrao": {
		"inicio": ["Vamos lá."],
		"primeira_linha": ["Boa!"],
		"tetris": ["Quatro de uma vez!"],
		"spin": ["Belo giro!"],
		"pilha_alta": ["Cuidado com o topo."],
		"poucas_pecas": ["Poucas peças restantes."],
		"ultimate_pronta": ["Habilidade pronta."],
		"ultimate_usada": ["Habilidade usada."],
		"fase_concluida": ["Fase concluída."],
		"derrota": ["Fim de jogo."],
	},
}

static var _shader: Shader

var _painel: Control
var _retrato: TextureRect
var _barra: ProgressBar
var _rotulo_recarga: Label
var _moldura: Control
var _material: ShaderMaterial
var _controle: ControleDeHabilidade
var _personagem_chave: String = "padrao"

var _balao: PanelContainer
var _rotulo_balao: Label
var _tween_balao: Tween
var _ultimo_balao_ms: int = -100000
var _ultima_fala: String = ""

var _tweens: Dictionary = {}
var _tempo: float = 0.0
var _pronta: bool = true
var _destaque_ligado: bool = false
var _cor_base_recarga: Color = Color.WHITE
var _nervoso: bool = false
var _tensao_atual: float = 0.0
var _primeira_linha_dita: bool = false
var _geracao_fase: int = 0
var _alerta_de_pecas_dado: Dictionary = {}
var _texto_pecas: String = ""


func _ao_iniciar() -> void:
	_painel = hud.get_node_or_null("PainelPersonagem") as Control
	if _painel == null:
		set_process(false)
		return
	_retrato = _painel.get("_retrato") as TextureRect
	_barra = _painel.get("_barra") as ProgressBar
	_rotulo_recarga = _painel.get("_label_recarga") as Label
	if _retrato == null:
		set_process(false)
		return
	_moldura = _retrato.get_parent() as Control
	if _rotulo_recarga != null:
		_cor_base_recarga = _rotulo_recarga.get_theme_color("font_color")
	
	var gerenciador_do_personagem: Node = jogo.get_node_or_null("PersonagemDaPartida")
	if gerenciador_do_personagem != null:
		var personagem: Personagem = gerenciador_do_personagem.personagem
		if personagem != null and FALAS.has(personagem.nome.to_lower()):
			_personagem_chave = personagem.nome.to_lower()
		_controle = gerenciador_do_personagem.controle
	
	if config.retrato_vivo_ativo or config.reacoes_do_personagem_ativas:
		_criar_material()
	if config.baloes_de_fala_ativos:
		_criar_balao()
	
	tabuleiro.linhas_destruidas.connect(_on_linhas_destruidas)
	tabuleiro.spin_realizado.connect(_on_spin_realizado)
	tabuleiro.blocos_fixados_alterados.connect(_on_blocos_fixados_alterados)
	tabuleiro.jogo_iniciado.connect(_on_jogo_iniciado)
	AutoBus.fase_concluida.connect(_on_fase_concluida)
	AutoBus.partida_perdida.connect(_on_partida_perdida)
	if _controle != null:
		_controle.recarga_alterada.connect(_on_recarga_alterada)
		_controle.habilidade_ativada.connect(_on_habilidade_ativada)
	
	set_process(true)


# ---------- retrato ----------

func _criar_material() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO_SHADER
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_retrato.material = _material
	_retrato.resized.connect(_atualizar_tamanho)
	_atualizar_tamanho()
	var respiracao: float = 0.0
	if config.retrato_vivo_ativo:
		respiracao = 0.012 * clampf(config.fator(config.intensidade_da_respiracao), 0.0, 3.0)
	_material.set_shader_parameter("respiracao", respiracao)


func _atualizar_tamanho() -> void:
	_material.set_shader_parameter("tamanho", _retrato.size)


# anima um parâmetro do shader de 0 até o pico e de volta. Reiniciável: um novo pulso do mesmo
# parâmetro cancela o anterior
func _pulso(parametro: StringName, pico: float, subida: float, descida: float) -> void:
	if _material == null:
		return
	var anterior: Tween = _tweens.get(parametro)
	if anterior != null and anterior.is_valid():
		anterior.kill()
	var tween: Tween = create_tween()
	_tweens[parametro] = tween
	tween.tween_method(_definir_parametro.bind(parametro), 0.0, pico, subida)
	tween.tween_method(_definir_parametro.bind(parametro), pico, 0.0, descida)


func _definir_parametro(valor: float, parametro: StringName) -> void:
	_material.set_shader_parameter(parametro, valor)


func _flash(cor: Color, forca: float) -> void:
	if _material == null:
		return
	_material.set_shader_parameter("cor_flash", cor)
	_pulso(&"flash", clampf(forca, 0.0, 0.9), 0.04, 0.28)


func _definir_tensao(alvo: float) -> void:
	if _material == null or is_equal_approx(alvo, _tensao_atual):
		return
	var inicio: float = _tensao_atual
	_tensao_atual = alvo
	var anterior: Tween = _tweens.get(&"tensao")
	if anterior != null and anterior.is_valid():
		anterior.kill()
	var tween: Tween = create_tween()
	_tweens[&"tensao"] = tween
	tween.tween_method(_definir_parametro.bind(&"tensao"), inicio, alvo, 0.4)


# ---------- reações ----------

func _fator_reacoes() -> float:
	if not config.reacoes_do_personagem_ativas:
		return 0.0
	return clampf(config.fator(config.intensidade_das_reacoes), 0.0, 1.5)


func _on_linhas_destruidas(linhas: Array[LinhaPontuada]) -> void:
	var total: int = linhas.size()
	var f: float = _fator_reacoes()
	if f > 0.0:
		_flash(COR_OURO if total >= 4 else COR_CLARA, (0.35 + 0.1 * total) * f)
		_pulso(&"tremor", (1.0 + total) * f, 0.05, 0.25)
		if total >= 2:
			_pulso(&"salto", (3.0 + 2.0 * total) * f, 0.08, 0.25)
	
	if total >= 4:
		_falar("tetris")
	elif not _primeira_linha_dita:
		_primeira_linha_dita = true
		_falar("primeira_linha")


func _on_spin_realizado(_tipo_spin: String) -> void:
	var f: float = _fator_reacoes()
	if f > 0.0:
		_flash(Color(0.55, 0.85, 1.0), 0.4 * f)
		_pulso(&"salto", 5.0 * f, 0.07, 0.22)
	_falar("spin")


func _on_blocos_fixados_alterados() -> void:
	var livres: int = tabuleiro.LINHAS
	for posicao: Vector2i in tabuleiro.blocos_fixados:
		livres = mini(livres, posicao.y - 1)
	var nervoso: bool = livres <= config.linhas_livres_para_susto
	
	if nervoso != _nervoso:
		_nervoso = nervoso
		if nervoso:
			var f: float = _fator_reacoes()
			if f > 0.0:
				_pulso(&"salto", 7.0 * f, 0.08, 0.22)
			_falar("pilha_alta")
	
	if config.personagem_reage_a_tensao and _fator_reacoes() > 0.0:
		var alvo: float = 0.0
		if nervoso:
			alvo = 1.0 if livres <= 2 else 0.6
		_definir_tensao(alvo)


func _on_habilidade_ativada(_habilidade: HabilidadeDePersonagem) -> void:
	var f: float = _fator_reacoes()
	if f > 0.0:
		_flash(Color(0.6, 0.95, 1.0), 0.6 * f)
		_pulso(&"salto", 8.0 * f, 0.08, 0.3)
		_pulso(&"tremor", 2.0 * f, 0.05, 0.3)
	_falar("ultimate_usada")


func _on_recarga_alterada(restante: float, _total: float) -> void:
	var pronta: bool = restante <= 0.0
	var ficou_pronta: bool = pronta and not _pronta
	_pronta = pronta
	if not ficou_pronta:
		return
	# a recarga também volta a zero quando uma fase começa: espera um instante e confere se foi isso
	var geracao: int = _geracao_fase
	await get_tree().create_timer(0.1, false).timeout
	if geracao != _geracao_fase:
		return
	_falar("ultimate_pronta")
	var f: float = _fator_reacoes()
	if f > 0.0:
		_flash(COR_CLARA, 0.4 * f)


func _on_jogo_iniciado() -> void:
	_geracao_fase += 1
	var geracao: int = _geracao_fase
	_primeira_linha_dita = false
	_alerta_de_pecas_dado.clear()
	_nervoso = false
	_definir_tensao(0.0)
	if jogo.indice_fase == 0:
		await get_tree().create_timer(1.0, false).timeout
		if geracao == _geracao_fase:
			_falar("inicio")


func _on_fase_concluida(_pontuacao: int) -> void:
	_falar("fase_concluida")


func _on_partida_perdida(_pontuacao: int) -> void:
	_falar("derrota")


# ---------- ultimate em destaque e alerta de peças ----------

func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_destaque_da_ultimate()
	_verificar_pecas_restantes()


func _atualizar_destaque_da_ultimate() -> void:
	if not config.ultimate_em_destaque_ativa or _moldura == null:
		return
	if _pronta:
		var pulso: float = 0.5 + 0.5 * sin(_tempo * 4.5)
		var f: float = clampf(config.fator(), 0.0, 1.5)
		_moldura.self_modulate = Color(1.0 + 0.9 * pulso * f, 1.0, 1.0 + 0.3 * pulso * f)
		if _barra != null:
			_barra.modulate = Color(1.0 + 0.6 * pulso * f, 1.0, 1.0)
		if _rotulo_recarga != null:
			_rotulo_recarga.add_theme_color_override("font_color", _cor_base_recarga.lerp(COR_DESTAQUE, pulso))
		_destaque_ligado = true
	elif _destaque_ligado:
		_moldura.self_modulate = Color.WHITE
		if _barra != null:
			_barra.modulate = Color.WHITE
		if _rotulo_recarga != null:
			_rotulo_recarga.remove_theme_color_override("font_color")
		_destaque_ligado = false


# lê o contador "usadas / máximas" do HUD: avisa quando restam 5 e quando resta 1
func _verificar_pecas_restantes() -> void:
	if not config.baloes_de_fala_ativos:
		return
	var texto: String = hud.label_pecas.text
	if texto == _texto_pecas:
		return
	_texto_pecas = texto
	var partes: PackedStringArray = texto.split("/")
	if partes.size() != 2 or partes[1].strip_edges().to_int() <= 0:
		return
	var restantes: int = partes[1].strip_edges().to_int() - partes[0].strip_edges().to_int()
	if (restantes == 5 or restantes == 1) and not _alerta_de_pecas_dado.has(restantes):
		_alerta_de_pecas_dado[restantes] = true
		_falar("poucas_pecas")


# ---------- balão de fala ----------

func _criar_balao() -> void:
	_balao = PanelContainer.new()
	_balao.name = "BalaoDeFala"
	_balao.theme = TEMA
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao.visible = false
	_balao.add_theme_stylebox_override("panel", ESTILO_BALAO)
	
	_rotulo_balao = Label.new()
	_rotulo_balao.theme_type_variation = &"TextoPixel"
	_rotulo_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_balao.custom_minimum_size = Vector2(260.0, 0.0)
	_rotulo_balao.add_theme_font_size_override("font_size", 22)
	_balao.add_child(_rotulo_balao)
	camada.add_child(_balao)


func _falar(evento: String, ignorar_intervalo: bool = false) -> void:
	if not config.baloes_de_fala_ativos or _balao == null:
		return
	var agora: int = Time.get_ticks_msec()
	var prioritario: bool = ignorar_intervalo or EVENTOS_PRIORITARIOS.has(evento)
	if not prioritario and float(agora - _ultimo_balao_ms) / 1000.0 < config.intervalo_entre_baloes:
		return
	
	var falas_do_personagem: Dictionary = FALAS[_personagem_chave]
	var opcoes: Array = falas_do_personagem.get(evento, [])
	if opcoes.is_empty():
		return
	var candidatas: Array = opcoes.filter(func(fala: String) -> bool: return fala != _ultima_fala)
	if candidatas.is_empty():
		candidatas = opcoes
	var texto: String = candidatas.pick_random()
	
	_ultimo_balao_ms = agora
	_ultima_fala = texto
	_mostrar_balao(texto)


func _mostrar_balao(texto: String) -> void:
	if _tween_balao != null and _tween_balao.is_valid():
		_tween_balao.kill()
	_rotulo_balao.text = texto
	_balao.visible = true
	_balao.reset_size()
	
	# o balão fica ACIMA do retrato (a ponta do asset aponta pra baixo)
	var area: Rect2 = _painel.get_global_rect()
	var tela: Vector2 = camada.get_viewport_rect().size
	var alvo_x: float = area.get_center().x
	var x: float = clampf(alvo_x - _balao.size.x * PONTA_X_RELATIVO, 8.0, tela.x - _balao.size.x - 8.0)
	var y: float = area.position.y - _balao.size.y + SOBREPOSICAO_NO_PAINEL
	_balao.position = Vector2(x, y)
	_balao.pivot_offset = Vector2(alvo_x - x, _balao.size.y)
	_balao.scale = Vector2(0.6, 0.6)
	_balao.modulate.a = 0.0
	
	_tween_balao = create_tween()
	_tween_balao.tween_property(_balao, "modulate:a", 1.0, 0.12)
	_tween_balao.parallel().tween_property(_balao, "scale", Vector2.ONE, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_balao.tween_interval(config.duracao_do_balao)
	_tween_balao.tween_property(_balao, "modulate:a", 0.0, 0.25)
	_tween_balao.tween_callback(_esconder_balao)


func _esconder_balao() -> void:
	_balao.visible = false
