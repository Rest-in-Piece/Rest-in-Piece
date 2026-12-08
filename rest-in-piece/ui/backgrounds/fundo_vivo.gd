
# fundo animado feito só por código (sem texturas): poeira, vagalumes, neblina e silhuetas de
# lápides com parallax lento. Serve pra partida (dentro do FundoInterface do HUD) e pro menu
# (FundoVivo.instalar_no_menu). Fica sempre atrás de tudo e ignora o mouse.

class_name FundoVivo
extends Control

var config: ConfigInterface
var _tempo: float = 0.0
var _longe: Control
var _perto: Control
var _neblinas: Array[TextureRect] = []
var _poeira: CPUParticles2D
var _vagalumes: CPUParticles2D

## desligado pela AtmosferaDinamica quando há textura de fundo (tira o cemitério)
var sem_silhuetas: bool = false

static func criar(nova_config: ConfigInterface) -> FundoVivo:
	var fundo := FundoVivo.new()
	fundo.name = "FundoVivo"
	fundo.config = nova_config
	return fundo


# o menu não tem GameManager: usa o arquivo de configuração padrão
static func instalar_no_menu(menu: Control) -> void:
	var configuracao: ConfigInterface = ConfigInterface.carregar_padrao()
	if not configuracao.efeitos_visuais_ativos or not configuracao.fundo_vivo_ativo \
			or not configuracao.fundo_vivo_no_menu_ativo:
		return
	var fundo: FundoVivo = FundoVivo.criar(configuracao)
	menu.add_child(fundo)
	menu.move_child(fundo, 1)  # logo depois do painel de fundo


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if config == null:
		config = ConfigInterface.new()
	modulate.a = clampf(config.intensidade_global, 0.0, 1.0)
	
	if config.silhuetas_ativas and not sem_silhuetas:
		_longe = _criar_camada_de_silhuetas(Color(0.0, 0.205, 0.265, 0.9), 22, 0.7, 11)
	if config.neblina_ativa:
		_criar_neblinas()
	if config.silhuetas_ativas and not sem_silhuetas:
		_perto = _criar_camada_de_silhuetas(Color(0.0, 0.16, 0.21, 0.85), 11, 1.15, 29)
	if config.particulas_do_fundo_ativas:
		_criar_particulas()
	
	resized.connect(_ao_redimensionar)
	_ao_redimensionar()
	set_process(_longe != null or not _neblinas.is_empty())


func _process(delta: float) -> void:
	_tempo += delta
	if _longe != null:
		_longe.position.x = -80.0 + sin(_tempo * 0.10) * 30.0
	if _perto != null:
		_perto.position.x = -80.0 + sin(_tempo * 0.14 + 1.0) * 55.0
	for i in range(_neblinas.size()):
		var neblina: TextureRect = _neblinas[i]
		neblina.position.x = -size.x * 0.15 + sin(_tempo * (0.05 + 0.03 * i) + i * 2.0) * 90.0
		neblina.modulate.a = 0.05 + 0.03 * (0.5 + 0.5 * sin(_tempo * 0.2 + i))


func _ao_redimensionar() -> void:
	var tela: Vector2 = size
	if _longe != null:
		_longe.size = Vector2(tela.x + 160.0, 240.0)
		_longe.position = Vector2(-80.0, tela.y - 240.0)
		_longe.queue_redraw()
	if _perto != null:
		_perto.size = Vector2(tela.x + 160.0, 240.0)
		_perto.position = Vector2(-80.0, tela.y - 240.0)
		_perto.queue_redraw()
	for i in range(_neblinas.size()):
		_neblinas[i].size = Vector2(tela.x * 1.3, 280.0)
		_neblinas[i].position.y = tela.y - 330.0 - i * 120.0
	for particulas in [_poeira, _vagalumes]:
		if particulas != null:
			particulas.position = tela / 2.0
			particulas.emission_rect_extents = tela / 2.0


# ---------- silhuetas ----------

func _criar_camada_de_silhuetas(cor: Color, quantidade: int, escala: float, semente: int) -> Control:
	var camada := Control.new()
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada)
	camada.draw.connect(_desenhar_silhuetas.bind(camada, cor, quantidade, escala, semente))
	return camada


func _desenhar_silhuetas(camada: Control, cor: Color, quantidade: int, escala: float, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var base_y: float = camada.size.y
	var passo: float = camada.size.x / float(quantidade)
	camada.draw_rect(Rect2(0.0, base_y - 12.0 * escala, camada.size.x, 12.0 * escala), cor)
	for i in range(quantidade):
		var x: float = passo * (float(i) + rng.randf_range(0.1, 0.9))
		var largura: float = rng.randf_range(34.0, 62.0) * escala
		var altura: float = rng.randf_range(54.0, 110.0) * escala
		match rng.randi_range(0, 2):
			0:  # lápide arredondada
				camada.draw_rect(Rect2(x, base_y - altura, largura, altura), cor)
				camada.draw_circle(Vector2(x + largura * 0.5, base_y - altura), largura * 0.5, cor)
			1:  # lápide reta
				camada.draw_rect(Rect2(x, base_y - altura, largura, altura), cor)
			_:  # cruz
				var espessura: float = largura * 0.28
				camada.draw_rect(Rect2(x + largura * 0.5 - espessura * 0.5, base_y - altura * 1.15,
						espessura, altura * 1.15), cor)
				camada.draw_rect(Rect2(x + largura * 0.05, base_y - altura * 0.9, largura * 0.9, espessura), cor)


# ---------- neblina ----------

func _criar_neblinas() -> void:
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradiente.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_LINEAR
	textura.fill_from = Vector2(0.0, 0.0)
	textura.fill_to = Vector2(0.0, 1.0)
	textura.width = 64
	textura.height = 128
	
	for i in range(2):
		var neblina := TextureRect.new()
		neblina.texture = textura
		neblina.mouse_filter = Control.MOUSE_FILTER_IGNORE
		neblina.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		neblina.stretch_mode = TextureRect.STRETCH_SCALE
		neblina.self_modulate = Color(0.7, 0.9, 1.0)
		neblina.modulate.a = 0.06
		add_child(neblina)
		_neblinas.append(neblina)


# ---------- partículas ----------

func _criar_particulas() -> void:
	var total: int = config.quantidade_de_particulas
	
	_poeira = _nova_particula(maxi(int(total * 0.65), 4), 14.0)
	_poeira.initial_velocity_min = 4.0
	_poeira.initial_velocity_max = 12.0
	_poeira.scale_amount_min = 1.5
	_poeira.scale_amount_max = 3.0
	var gradiente_poeira := Gradient.new()
	gradiente_poeira.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradiente_poeira.colors = PackedColorArray([Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.3), Color(0.8, 0.9, 1.0, 0.0)])
	_poeira.color_ramp = gradiente_poeira
	
	_vagalumes = _nova_particula(maxi(int(total * 0.35), 3), 10.0)
	_vagalumes.initial_velocity_min = 5.0
	_vagalumes.initial_velocity_max = 15.0
	_vagalumes.tangential_accel_min = 6.0
	_vagalumes.tangential_accel_max = 14.0
	_vagalumes.scale_amount_min = 2.5
	_vagalumes.scale_amount_max = 4.5
	var gradiente_vagalumes := Gradient.new()
	gradiente_vagalumes.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	var amarelo := Color(0.85, 1.0, 0.45)
	gradiente_vagalumes.colors = PackedColorArray([Color(amarelo, 0.0), Color(amarelo, 0.85),
			Color(amarelo, 0.15), Color(amarelo, 0.85), Color(amarelo, 0.0)])
	_vagalumes.color_ramp = gradiente_vagalumes


func _nova_particula(quantidade: int, vida: float) -> CPUParticles2D:
	var particulas := CPUParticles2D.new()
	particulas.amount = quantidade
	particulas.lifetime = vida
	particulas.preprocess = vida
	particulas.local_coords = false
	particulas.direction = Vector2.UP
	particulas.spread = 60.0
	particulas.gravity = Vector2.ZERO
	particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas.emission_rect_extents = Vector2(960.0, 540.0)
	add_child(particulas)
	return particulas
