extends Node

signal alteradas
signal controles_alterados

const CAMINHO_ARQUIVO: String = "user://configuracoes.cfg"
const VOLUMES_PADRAO: Dictionary = {"Master": 1.0, "Musica": 1.0, "Efeitos": 1.0}
const MAX_TECLAS_POR_ACAO: int = 3
const ACOES_CONTROLE: Dictionary = {
	"pausar": "Pausar ou retomar o jogo",
	"mover_esquerda": "Mover para a esquerda",
	"mover_direita": "Mover para a direita",
	"rotacionar_sentido_horario": "Rotacionar no sentido horário",
	"rotacionar_sentido_anti_horario": "Rotacionar no sentido anti-horário",
	"acelerar_queda": "Acelerar a queda",
	"cair_imediatamente": "Queda imediata",
	"armazenar_peca": "Armazenar ou trocar uma peça",
	"materializar_fantasma": "Materializar a peça Fantasma",
	"ativar_habilidade": "Usar a habilidade do personagem",
}

var volumes: Dictionary = VOLUMES_PADRAO.duplicate()
var tela_cheia: bool = true
var _teclas_padrao: Dictionary = {}

var _salvamento: Timer
var _alteracoes_pendentes: bool = false
var _tamanho_janela := Vector2i(1280, 720)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_salvamento = Timer.new()
	_salvamento.one_shot = true
	_salvamento.wait_time = 0.35
	_salvamento.timeout.connect(salvar)
	add_child(_salvamento)
	for acao in ACOES_CONTROLE:
		_teclas_padrao[acao] = obter_teclas(acao)
	carregar()


func carregar() -> void:
	var arquivo := ConfigFile.new()
	var erro: Error = arquivo.load(CAMINHO_ARQUIVO)
	if erro != OK and erro != ERR_FILE_NOT_FOUND:
		push_warning("Não foi possível ler as configurações: %s" % error_string(erro))
	for canal in VOLUMES_PADRAO:
		var valor: Variant = arquivo.get_value("audio", canal, VOLUMES_PADRAO[canal])
		volumes[canal] = clampf(float(valor), 0.0, 1.0) if valor is float or valor is int else VOLUMES_PADRAO[canal]
	var modo_padrao: int = ProjectSettings.get_setting("display/window/size/mode", Window.MODE_WINDOWED)
	var cheia: Variant = arquivo.get_value("exibicao", "tela_cheia", modo_padrao in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN])
	tela_cheia = cheia if cheia is bool else modo_padrao in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_carregar_controles(arquivo)
	_aplicar_audio()
	_aplicar_exibicao()
	alteradas.emit()


func definir_volume(canal: String, volume: float) -> void:
	if not volumes.has(canal):
		return
	volumes[canal] = clampf(volume, 0.0, 1.0)
	_aplicar_volume(canal)
	_registrar_alteracao()


func definir_tela_cheia(ativada: bool) -> void:
	tela_cheia = ativada
	_aplicar_exibicao()
	_registrar_alteracao()


func restaurar_padrao() -> void:
	volumes = VOLUMES_PADRAO.duplicate()
	var modo_padrao: int = ProjectSettings.get_setting("display/window/size/mode", Window.MODE_WINDOWED)
	tela_cheia = modo_padrao in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_aplicar_audio()
	_aplicar_exibicao()
	_registrar_alteracao()


func _aplicar_audio() -> void:
	for canal in volumes:
		_aplicar_volume(canal)


func _aplicar_volume(canal: String) -> void:
	var indice: int = AudioServer.get_bus_index(canal)
	if indice == -1:
		return
	var volume: float = volumes[canal]
	AudioServer.set_bus_mute(indice, is_zero_approx(volume))
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(volume, 0.0001)))


func _aplicar_exibicao() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var janela: Window = get_window()
	if tela_cheia:
		if janela.mode == Window.MODE_WINDOWED:
			_tamanho_janela = janela.size
		janela.mode = Window.MODE_FULLSCREEN
	elif janela.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		janela.mode = Window.MODE_WINDOWED
		janela.borderless = false
		var area: Rect2i = DisplayServer.screen_get_usable_rect(janela.current_screen)
		janela.size = Vector2i(mini(_tamanho_janela.x, maxi(64, area.size.x - 64)), mini(_tamanho_janela.y, maxi(64, area.size.y - 64)))
		janela.position = area.position + (area.size - janela.size) / 2


func _registrar_alteracao() -> void:
	_alteracoes_pendentes = true
	_salvamento.start()
	alteradas.emit()


func salvar() -> void:
	if not _alteracoes_pendentes:
		return
	_salvamento.stop()
	var arquivo := ConfigFile.new()
	for canal in volumes:
		arquivo.set_value("audio", canal, volumes[canal])
	arquivo.set_value("exibicao", "tela_cheia", tela_cheia)
	for acao in ACOES_CONTROLE:
		arquivo.set_value("controles", acao, obter_teclas(acao))
	var erro: Error = arquivo.save(CAMINHO_ARQUIVO)
	if erro == OK:
		_alteracoes_pendentes = false
	else:
		push_warning("Não foi possível salvar as configurações: %s" % error_string(erro))


func _exit_tree() -> void:
	salvar()


func obter_teclas(acao: String) -> Array[int]:
	var teclas: Array[int] = []
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey:
			var codigo: int = evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode
			if not teclas.has(codigo):
				teclas.append(codigo)
	return teclas


func definir_tecla(acao: String, indice: int, codigo: int) -> String:
	if not ACOES_CONTROLE.has(acao) or codigo <= 0:
		return "Selecione uma tecla válida."
	var teclas: Array[int] = obter_teclas(acao)
	if indice < 0 or indice > teclas.size() or indice >= MAX_TECLAS_POR_ACAO:
		return "Esta ação já possui três teclas."
	if acao == "pausar" and indice == 0:
		return "Esc permanece reservado para pausar e voltar."
	if codigo == KEY_ESCAPE:
		return "Esc permanece reservado para pausar e voltar."
	for outra_acao in ACOES_CONTROLE:
		if outra_acao != acao and obter_teclas(outra_acao).has(codigo):
			return "Esta tecla já está em: %s." % ACOES_CONTROLE[outra_acao]
	if teclas.has(codigo) and (indice == teclas.size() or teclas[indice] != codigo):
		return "Esta tecla já está nesta ação."
	if indice == teclas.size():
		teclas.append(codigo)
	else:
		teclas[indice] = codigo
	_aplicar_teclas(acao, teclas)
	_registrar_alteracao()
	controles_alterados.emit()
	return ""


func remover_tecla(acao: String, indice: int) -> String:
	if not ACOES_CONTROLE.has(acao):
		return "Ação inválida."
	var teclas: Array[int] = obter_teclas(acao)
	if indice < 0 or indice >= teclas.size():
		return "Tecla inválida."
	if acao == "pausar" and indice == 0:
		return "Esc permanece reservado para pausar e voltar."
	if teclas.size() <= 1:
		return "Mantenha pelo menos uma tecla para esta ação."
	teclas.remove_at(indice)
	_aplicar_teclas(acao, teclas)
	_registrar_alteracao()
	controles_alterados.emit()
	return ""


func restaurar_controles() -> void:
	for acao in ACOES_CONTROLE:
		_aplicar_teclas(acao, _teclas_padrao[acao])
	_registrar_alteracao()
	controles_alterados.emit()


func _aplicar_teclas(acao: String, teclas: Array) -> void:
	# Preserva eventos de mouse ou controle que possam existir na mesma ação.
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey:
			InputMap.action_erase_event(acao, evento)
	for codigo in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = codigo
		evento.device = -1
		InputMap.action_add_event(acao, evento)


func _carregar_controles(arquivo: ConfigFile) -> void:
	var atribuicoes: Dictionary = {}
	var ocupadas: Dictionary = {}
	var validas: bool = true
	for acao in ACOES_CONTROLE:
		var teclas: Variant = arquivo.get_value("controles", acao, _teclas_padrao[acao])
		if not teclas is Array or teclas.is_empty() or teclas.size() > MAX_TECLAS_POR_ACAO:
			validas = false
			break
		atribuicoes[acao] = teclas.duplicate()
		for codigo in teclas:
			if not codigo is int or codigo <= 0 or ocupadas.has(codigo):
				validas = false
				break
			if codigo == KEY_ESCAPE and acao != "pausar":
				validas = false
				break
			ocupadas[codigo] = acao
		if acao == "pausar" and teclas[0] != KEY_ESCAPE:
			validas = false
	if not validas:
		atribuicoes = _teclas_padrao.duplicate(true)
	for acao in ACOES_CONTROLE:
		_aplicar_teclas(acao, atribuicoes[acao])
	controles_alterados.emit()
