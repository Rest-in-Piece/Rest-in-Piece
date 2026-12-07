
# "suco" ao limpar linhas: clarão atravessando a linha, partículas, tremor do tabuleiro e uma
# pausa curtíssima (hit-stop) em Tetris e spin. Nada disso altera regras: só reage aos signals.

class_name JuiceDeLinhas
extends ComponenteDinamico

var _tween_tremor: Tween
var _tremendo: bool = false
var _base_tabuleiro: Vector2
var _hit_stop_em_andamento: bool = false


func _ao_iniciar() -> void:
	tabuleiro.linhas_destruidas.connect(_on_linhas_destruidas)
	tabuleiro.spin_realizado.connect(_on_spin_realizado)
	tabuleiro.blocos_explodidos.connect(_on_blocos_explodidos)


func _exit_tree() -> void:
	# o hit-stop mexe num valor global: nunca pode ficar preso se a cena for trocada no meio
	Engine.time_scale = 1.0
	if _tremendo and is_instance_valid(tabuleiro):
		tabuleiro.position = _base_tabuleiro


func _on_linhas_destruidas(linhas: Array[LinhaPontuada]) -> void:
	var f: float = clampf(config.fator(), 0.0, 2.0)
	if f <= 0.0:
		return
	var total: int = linhas.size()
	for linha in linhas:
		_efeito_da_linha(linha.indice_linha, total, f)
	if config.tremor_de_tela_ativo:
		_tremer((2.0 + 1.5 * total) * config.intensidade_do_tremor * f)
	if total >= 4:
		_hit_stop(1.0)


func _on_spin_realizado(_tipo_spin: String) -> void:
	_hit_stop(0.6)


func _on_blocos_explodidos(_linhas: Array[LinhaPontuada]) -> void:
	if config.tremor_de_tela_ativo:
		_tremer(4.0 * config.intensidade_do_tremor * clampf(config.fator(), 0.0, 2.0))


func _efeito_da_linha(indice_linha: int, total: int, f: float) -> void:
	# o centro da linha fica entre as colunas 5 e 6
	var centro: Vector2 = tabuleiro.map_to_local(Vector2i(5, indice_linha)) + Vector2(16.0, 0.0)
	
	if config.flash_ao_limpar_linha_ativo:
		var cor_flash: Color = Color(COR_OURO, 0.9) if total >= 4 else Color(1.0, 1.0, 1.0, 0.8)
		cor_flash.a *= clampf(f, 0.0, 1.2)
		EfeitoVisual.soltar_flash(tabuleiro, centro, Vector2(320.0, 32.0), cor_flash, 0.28)
	
	if config.particulas_ao_limpar_linha_ativas:
		var particulas := CPUParticles2D.new()
		particulas.position = centro
		particulas.z_index = 4
		particulas.emitting = false
		particulas.one_shot = true
		particulas.amount = maxi(int(round(16.0 * clampf(f, 0.3, 2.0))), 3)
		particulas.lifetime = 0.7
		particulas.explosiveness = 0.9
		particulas.direction = Vector2.UP
		particulas.spread = 85.0
		particulas.initial_velocity_min = 60.0
		particulas.initial_velocity_max = 160.0
		particulas.gravity = Vector2(0.0, 320.0)
		particulas.scale_amount_min = 2.0
		particulas.scale_amount_max = 4.5
		particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		particulas.emission_rect_extents = Vector2(150.0, 4.0)
		particulas.color_ramp = EfeitoVisual.gradiente_de_alfa(COR_OURO if total >= 4 else COR_CLARA, 1.0, 0.8, 0.0)
		tabuleiro.add_child(particulas)
		particulas.emitting = true
		particulas.finished.connect(particulas.queue_free)


func _tremer(amplitude: float) -> void:
	if amplitude <= 0.05:
		return
	if _tween_tremor != null and _tween_tremor.is_valid():
		_tween_tremor.kill()
	elif not _tremendo:
		_base_tabuleiro = tabuleiro.position
	_tremendo = true
	
	var passos: int = 6
	_tween_tremor = create_tween()
	for i in range(passos):
		var forca: float = amplitude * (1.0 - float(i) / float(passos))
		var deslocamento := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * forca
		_tween_tremor.tween_property(tabuleiro, "position", _base_tabuleiro + deslocamento, 0.03)
	_tween_tremor.tween_property(tabuleiro, "position", _base_tabuleiro, 0.04)
	_tween_tremor.tween_callback(_terminar_tremor)


func _terminar_tremor() -> void:
	_tremendo = false


# pausa de poucos frames: o timer ignora a escala de tempo, senão ele mesmo ficaria lento
func _hit_stop(fator_duracao: float) -> void:
	if not config.hit_stop_ativo or _hit_stop_em_andamento:
		return
	_hit_stop_em_andamento = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(config.duracao_do_hit_stop * fator_duracao, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_em_andamento = false
