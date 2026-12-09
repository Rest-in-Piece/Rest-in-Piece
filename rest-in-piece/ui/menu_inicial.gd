extends Control
class_name MenuIncial

const CENA_DO_JOGO: String = "res://core/tetris.tscn"
const CENA_DO_TUTORIAL: String = "res://ui/tutorial/tutorial_jogavel.tscn"
const CENA_DA_SELECAO: String = "res://ui/selecao/selecao_personagem.tscn"
const VOLUME_MUSICA_MENU_DB: float = -8.0

@export var musica_do_menu: AudioStream = preload("uid://b56v0ylhyj7io")

# varredura de brilho que cruza a logo (só onde a imagem tem desenho)
const CODIGO_BRILHO: String = """
shader_type canvas_item;
uniform float progresso = -1.0;
uniform float intensidade = 0.8;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float diag = UV.x + UV.y * 0.4;
	float faixa = 1.0 - smoothstep(0.0, 0.14, abs(diag - progresso));
	c.rgb += vec3(1.0, 0.93, 0.7) * faixa * intensidade * c.a;
	COLOR = c;
}
"""

# ---------------------------------------------------------------------------------------
# CHAMARIZ DA MOSTRA: tudo abaixo é editado no Inspetor do nó raiz (MenuInicial) em
# menu_inicial.tscn. Cada efeito tem uma chave "ativo" e uma intensidade (0 = quase nada).
# ---------------------------------------------------------------------------------------
@export_category("Chamariz da mostra")
## desliga TODOS os efeitos novos de uma vez (a logo e a entrada dos botões continuam)
@export var chamariz_ativo: bool = true
## multiplica a intensidade de todos os efeitos (0 = nenhuma, 2 = o dobro)
@export_range(0.0, 2.0, 0.05) var intensidade_global: float = 1.0

@export_group("Logo: flutuar")
@export var logo_flutua_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var logo_flutua_intensidade: float = 1.0

@export_group("Logo: pulsar")
@export var logo_pulso_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var logo_pulso_intensidade: float = 1.0

@export_group("Logo: brilho de varredura")
@export var logo_brilho_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var logo_brilho_intensidade: float = 1.0
## tempo entre uma varredura e a seguinte
@export_range(1.0, 15.0, 0.5, "suffix:s") var logo_brilho_intervalo: float = 3.5

@export_group("Logo: aura luminosa")
@export var aura_ativa: bool = true
@export_range(0.0, 3.0, 0.05) var aura_intensidade: float = 1.0
@export var aura_cor: Color = Color(1.0, 0.7, 0.25)

@export_group("Brasas subindo")
@export var brasas_ativas: bool = true
@export_range(0.0, 3.0, 0.05) var brasas_intensidade: float = 1.0
@export var brasas_cor: Color = Color(1.0, 0.6, 0.2)

@export_group("Relâmpagos")
@export var relampagos_ativos: bool = true
@export_range(0.0, 3.0, 0.05) var relampagos_intensidade: float = 1.0
@export_range(1.0, 30.0, 0.5, "suffix:s") var relampagos_intervalo_minimo: float = 4.0
@export_range(1.0, 60.0, 0.5, "suffix:s") var relampagos_intervalo_maximo: float = 9.0

@export_group("Botão Modo Padrão pulsando")
@export var botao_destaque_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var botao_destaque_intensidade: float = 1.0

@export_group("Chamada para jogar")
@export var chamada_ativa: bool = true
@export_range(0.0, 3.0, 0.05) var chamada_intensidade: float = 1.0

@onready var tela_controles: Control = $TelaControles
@onready var tela_configuracoes: Control = $TelaConfiguracoes
@onready var tela_tutorial: Control = $TelaTutorial
@onready var _titulo: TextureRect = $Menu/Titulo
@onready var _botao_principal: Button = $Menu/ContainerBotoes/NovoJogo
@onready var _chamada: Label = $Menu/ChamadaParaJogar

var _controles_pelas_configuracoes: bool = false
var _controles_pelo_tutorial: bool = false

var _tempo: float = 0.0
var _entrada_concluida: bool = false
var _y_base: float = 0.0
var _material_logo: ShaderMaterial
var _aura: Sprite2D
var _brasas: CPUParticles2D
var _flash: ColorRect
var _tween_flash: Tween
var _proximo_relampago: float = 0.0


func _ready() -> void:
	FundoVivo.instalar_no_menu(self)
	_tocar_musica_do_menu()
	_decorar_titulo()
	tela_controles.fechou.connect(_quando_controles_fechados)
	tela_configuracoes.fechou.connect(_quando_configuracoes_fechadas)
	tela_configuracoes.editar_controles_solicitado.connect(_editar_controles_pelas_configuracoes)
	tela_tutorial.fechou.connect(_quando_tutorial_fechado)
	tela_tutorial.editar_controles_solicitado.connect(_editar_controles_pelo_tutorial)
	for _botao in $Menu/ContainerBotoes.get_children():
		if _botao is Button:
			_botao.pressed.connect(_quando_botao_menu_precionado.bind(_botao))
	set_process(chamariz_ativo)


func _f(local: float) -> float:
	return intensidade_global * local


# música em loop no bus "Musica" (respeita o slider de volume das configurações).
# O player é filho do menu: ao trocar de cena ele some junto e a música para sozinha.
func _tocar_musica_do_menu() -> void:
	var stream: AudioStream = musica_do_menu.duplicate()
	if stream is AudioStreamMP3:
		stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = "MusicaDoMenu"
	player.stream = stream
	player.bus = &"Musica"
	player.volume_db = -60.0
	add_child(player)
	player.play()
	create_tween().tween_property(player, "volume_db", VOLUME_MUSICA_MENU_DB, 2.0)


# entrada da logo e dos botões; depois disso os efeitos do chamariz assumem (_process)
func _decorar_titulo() -> void:
	var subtitulo: Label = $Menu/Subtitulo
	subtitulo.modulate.a = 0.0
	_chamada.modulate.a = 0.0
	_chamada.visible = chamariz_ativo and chamada_ativa

	var botoes: Array[Node] = $Menu/ContainerBotoes.get_children()
	for botao in botoes:
		if botao is Button:
			botao.modulate.a = 0.0

	await get_tree().process_frame  # espera o layout para pegar tamanho e posição finais
	_titulo.pivot_offset = _titulo.size / 2.0
	_chamada.pivot_offset = _chamada.size / 2.0
	_y_base = _titulo.position.y
	_titulo.position.y = _y_base - 40.0
	_titulo.modulate.a = 0.0
	if chamariz_ativo:
		_criar_efeitos()

	var entrada := create_tween().set_parallel(true)
	entrada.tween_property(_titulo, "position:y", _y_base, 0.9) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(_titulo, "modulate:a", 1.0, 0.7)
	entrada.tween_property(subtitulo, "modulate:a", 1.0, 1.2).set_delay(0.5)
	var atraso: float = 0.35
	for botao in botoes:
		if botao is Button:
			entrada.tween_property(botao, "modulate:a", 1.0, 0.35).set_delay(atraso)
			atraso += 0.07

	await entrada.finished
	_entrada_concluida = true


# ---------- criação dos efeitos ----------

func _criar_efeitos() -> void:
	var menu: Control = $Menu
	
	if logo_brilho_ativo:
		var shader := Shader.new()
		shader.code = CODIGO_BRILHO
		_material_logo = ShaderMaterial.new()
		_material_logo.shader = shader
		_titulo.material = _material_logo
	
	if aura_ativa:
		var gradiente := Gradient.new()
		gradiente.offsets = PackedFloat32Array([0.0, 1.0])
		gradiente.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var textura := GradientTexture2D.new()
		textura.gradient = gradiente
		textura.fill = GradientTexture2D.FILL_RADIAL
		textura.fill_from = Vector2(0.5, 0.5)
		textura.fill_to = Vector2(1.0, 0.5)
		textura.width = 128
		textura.height = 128
		_aura = Sprite2D.new()
		_aura.texture = textura
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_aura.material = material
		_aura.modulate = Color(aura_cor, 0.0)
		menu.add_child(_aura)
		menu.move_child(_aura, _titulo.get_index())  # atrás da logo
		# a imagem ocupa só parte do retângulo do nó (KEEP_ASPECT): mede o tamanho real
		var tam_textura: Vector2 = _titulo.texture.get_size() if _titulo.texture != null else Vector2(480, 134)
		var imagem: Vector2 = tam_textura * minf(_titulo.size.x / tam_textura.x, _titulo.size.y / tam_textura.y)
		_aura.scale = Vector2(imagem.x * 1.5, imagem.y * 2.6) / 128.0
	
	if brasas_ativas:
		_brasas = CPUParticles2D.new()
		_brasas.amount = maxi(int(round(70.0 * clampf(_f(brasas_intensidade), 0.1, 3.0))), 4)
		_brasas.lifetime = 6.0
		_brasas.preprocess = 6.0
		_brasas.local_coords = false
		_brasas.direction = Vector2.UP
		_brasas.spread = 18.0
		_brasas.initial_velocity_min = 40.0
		_brasas.initial_velocity_max = 120.0
		_brasas.gravity = Vector2(0.0, -6.0)
		_brasas.scale_amount_min = 2.0
		_brasas.scale_amount_max = 5.0
		_brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_brasas.color_ramp = EfeitoVisual.gradiente_de_alfa(brasas_cor, 0.0, clampf(0.9 * _f(brasas_intensidade), 0.1, 1.0), 0.0)
		var material_brasas := CanvasItemMaterial.new()
		material_brasas.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_brasas.material = material_brasas
		add_child(_brasas)
		move_child(_brasas, menu.get_index())  # atrás do menu
		resized.connect(_posicionar_brasas)
		_posicionar_brasas()
	
	if relampagos_ativos:
		_flash = ColorRect.new()
		_flash.color = Color(0.8, 0.9, 1.0)
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.modulate.a = 0.0
		add_child(_flash)
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		move_child(_flash, menu.get_index())  # atrás do menu, pra não apagar a logo
		_agendar_relampago()


func _posicionar_brasas() -> void:
	_brasas.position = Vector2(size.x / 2.0, size.y + 10.0)
	_brasas.emission_rect_extents = Vector2(size.x / 2.0, 10.0)


# ---------- atualização a cada quadro ----------

func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_relampago(delta)
	if not _entrada_concluida:
		return
	
	if logo_flutua_ativo:
		_titulo.position.y = _y_base + sin(_tempo * 1.9) * 7.0 * _f(logo_flutua_intensidade)
	if logo_pulso_ativo:
		var pulso: float = 0.5 + 0.5 * sin(_tempo * 2.6)
		_titulo.scale = Vector2.ONE * (1.0 + 0.03 * _f(logo_pulso_intensidade) * pulso)
	
	if _material_logo != null:
		var fase: float = fmod(_tempo, logo_brilho_intervalo)
		var duracao: float = 1.0
		var progresso: float = -1.0
		if fase < duracao:
			progresso = lerpf(-0.3, 1.7, fase / duracao)
		_material_logo.set_shader_parameter("progresso", progresso)
		_material_logo.set_shader_parameter("intensidade", clampf(0.8 * _f(logo_brilho_intensidade), 0.0, 3.0))
	
	if _aura != null:
		_aura.global_position = _titulo.global_position + _titulo.size / 2.0
		var onda: float = 0.6 + 0.4 * sin(_tempo * 2.2)
		_aura.modulate = Color(aura_cor, clampf(0.35 * _f(aura_intensidade) * onda, 0.0, 1.0))
	
	if botao_destaque_ativo:
		var k: float = 0.5 + 0.5 * sin(_tempo * 4.0)
		var f: float = _f(botao_destaque_intensidade)
		_botao_principal.modulate = Color(1.0 + 0.35 * f * k, 1.0 + 0.1 * f * k, 1.0 + 0.2 * f * k, _botao_principal.modulate.a)
	
	if _chamada.visible:
		var piscar: float = 0.55 + 0.45 * sin(_tempo * 3.2)
		_chamada.modulate.a = clampf(piscar * clampf(_f(chamada_intensidade), 0.0, 1.0), 0.0, 1.0)
		_chamada.scale = Vector2.ONE * (1.0 + 0.04 * _f(chamada_intensidade) * piscar)


func _atualizar_relampago(delta: float) -> void:
	if _flash == null or not $Menu.visible:
		return
	_proximo_relampago -= delta
	if _proximo_relampago > 0.0:
		return
	_agendar_relampago()
	var forca: float = clampf(0.3 * _f(relampagos_intensidade), 0.0, 0.8)
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	# dois clarões rápidos e um apagar lento, como um relâmpago de verdade
	_tween_flash = create_tween()
	_tween_flash.tween_property(_flash, "modulate:a", forca, 0.04)
	_tween_flash.tween_property(_flash, "modulate:a", forca * 0.15, 0.08)
	_tween_flash.tween_property(_flash, "modulate:a", forca * 1.2, 0.04)
	_tween_flash.tween_property(_flash, "modulate:a", 0.0, 0.45)


func _agendar_relampago() -> void:
	var minimo: float = minf(relampagos_intervalo_minimo, relampagos_intervalo_maximo)
	_proximo_relampago = randf_range(minimo, maxf(relampagos_intervalo_maximo, minimo))


func _quando_botao_menu_precionado(_botao: Button) -> void:
	match _botao.name:
		"NovoJogo":
			_iniciar_partida(ConfigPartida.Modo.PADRAO)
		"ModoInfinito":
			_iniciar_partida(ConfigPartida.Modo.INFINITO)
		"Tutorial":
			get_tree().change_scene_to_file(CENA_DO_TUTORIAL)
		"Guia":
			$Menu.hide()
			tela_tutorial.abrir()
		"Inventario":
			pass
		"AbrirPacote":
			pass
		"Configuraçoes":
			$Menu.hide()
			tela_configuracoes.abrir()
		"Controles":
			_controles_pelas_configuracoes = false
			$Menu.hide()
			tela_controles.abrir()
		"Creditos":
			$Creditos.show()
			$Menu.hide()
		"Sair":
			get_tree().quit()


func _iniciar_partida(modo: ConfigPartida.Modo) -> void:
	ConfigPartida.modo = modo
	get_tree().change_scene_to_file(CENA_DA_SELECAO)


func _quando_botao_fechar_creditos_pressionado() -> void:
	$Creditos.hide()
	$Menu.show()


func _quando_controles_fechados() -> void:
	if _controles_pelo_tutorial:
		_controles_pelo_tutorial = false
		tela_tutorial.abrir(false)
		tela_tutorial.botao_editar_controles.grab_focus()
		return
	if _controles_pelas_configuracoes:
		_controles_pelas_configuracoes = false
		tela_configuracoes.abrir()
		tela_configuracoes.botao_editar_controles.grab_focus()
		return
	$Menu.show()
	$Menu/ContainerBotoes/Controles.grab_focus()


func _quando_configuracoes_fechadas() -> void:
	$Menu.show()
	$"Menu/ContainerBotoes/Configuraçoes".grab_focus()


func _editar_controles_pelas_configuracoes() -> void:
	_controles_pelas_configuracoes = true
	tela_configuracoes.hide()
	tela_controles.abrir()


func _quando_tutorial_fechado() -> void:
	$Menu.show()
	$Menu/ContainerBotoes/Guia.grab_focus()


func _editar_controles_pelo_tutorial() -> void:
	_controles_pelo_tutorial = true
	tela_tutorial.hide()
	tela_controles.abrir()
