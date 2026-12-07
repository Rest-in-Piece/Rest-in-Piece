# Reutiliza a partida, seus sinais e sua física. Cenários e progressão ficam só no treino.
extends "res://core/game_manager.gd"

enum Etapa { BOAS_VINDAS, MOVIMENTO, ROTACAO, RESERVA, QUEDA, LINHA, FANTASMA,
	AREIA, BOMBA, VIDRO, COFRE, RELIQUIA, FINAL }

const TOTAL_ETAPAS: int = 11
const PASTA_PECAS: String = "res://entities/pecas/"
const TITULOS: Array[String] = ["Aprenda jogando", "Mova a peça", "Gire para encaixar",
	"Use a reserva", "Faça uma queda imediata", "Complete uma linha", "Atravesse com a Fantasma",
	"Preencha com Areia", "Abra espaço com a Bomba", "Conheça o Vidro", "Guarde pontos no Cofre",
	"Combine uma relíquia", "Tutorial concluído!"]
const OBJETIVOS: Array[String] = ["Treine no tabuleiro de verdade, no seu ritmo.",
	"Mova pelo menos uma vez para cada lado.", "Faça uma rotação da peça.",
	"Guarde a peça atual e observe a reserva.", "Leve a peça até a silhueta usando a queda imediata.",
	"Encaixe a I no espaço marcado e elimine a linha.", "Preencha a casa marcada no fundo atravessando os blocos.",
	"Faça a Areia ocupar o buraco marcado.", "Destrua os blocos preparados com uma Bomba.",
	"Coloque a O comum sobre os blocos de vidro.", "Acumule fichas e elimine o último bloco do Cofre.",
	"Use a queda imediata e complete a linha com a relíquia equipada.",
	"Você praticou os controles e os efeitos do Rest in Piece."]
const NOMES_TECLAS: Dictionary = {
	KEY_ESCAPE: "Esc", KEY_SPACE: "Espaço", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}

@onready var painel_guia: PanelContainer = $Guia/Painel
@onready var progresso_guia: Label = %ProgressoGuia
@onready var titulo_guia: Label = %TituloGuia
@onready var objetivo_guia: Label = %ObjetivoGuia
@onready var instrucoes_guia: Label = %InstrucoesGuia
@onready var resultado_guia: Label = %ResultadoGuia
@onready var teclas_guia: VBoxContainer = %TeclasGuia
@onready var botao_continuar: Button = %ContinuarGuia
@onready var botao_repetir: Button = %RepetirGuia
@onready var botao_pular: Button = %PularGuia
@onready var botao_menu_guia: Button = %MenuGuia
@onready var alvos: TileMapLayer = $TabuleiroTileMap/AlvosTutorial

var etapa: Etapa = Etapa.BOAS_VINDAS
var etapa_concluida: bool = false
var _carregando: bool = true
var _esquerda_feita: bool = false
var _direita_feita: bool = false
var _posicao_anterior: Vector2i
var _rotacao_anterior: int = 0
var _limpou_linha: bool = false
var _explodiu_blocos: bool = false
var _quebrou_vidro: bool = false
var _reserva_cofre: ReservaDePontos
var _pulso_continuar: Tween


func _ready() -> void:
	hud.avisos_de_risco_habilitados = false
	pausar_tempo_ao_pontuar = false
	super._ready()
	alvos.tile_set = tabuleiro.tile_set
	botao_continuar.pressed.connect(_avancar_etapa)
	botao_repetir.pressed.connect(_repetir_etapa)
	botao_pular.pressed.connect(_pular_etapa)
	botao_menu_guia.pressed.connect(_voltar_ao_menu)
	tabuleiro.peca_armazenada_alterada.connect(_quando_reserva_usada)
	tabuleiro.peca_travada.connect(_quando_peca_posicionada)
	tabuleiro.linhas_destruidas.connect(func(_linhas): _limpou_linha = true)
	tabuleiro.blocos_explodidos.connect(func(_linhas): _explodiu_blocos = true)
	tabuleiro.blocos_quebrados.connect(func(_quantidade): _quebrou_vidro = true)
	Configuracoes.controles_alterados.connect(_atualizar_textos)
	get_viewport().size_changed.connect(_organizar_guia.call_deferred)
	painel_guia.minimum_size_changed.connect(_organizar_guia.call_deferred)
	_carregar_etapa(Etapa.BOAS_VINDAS)
	_organizar_guia.call_deferred()


# Não lê nem altera o modo escolhido para as partidas normais.
func iniciar_novo_jogo() -> void:
	modo_infinito = false
	indice_fase = 0
	_fase_atual = Fase.new()
	_fase_atual.nome = "Tutorial"
	_fase_atual.meta = 1_000_000_000
	_fase_atual.pecas_maximas = 1_000_000
	_fase_atual.velocidade_inicial = 0.8
	_fase_atual.aceleracao = 0
	_fase_atual.total_etapas_fixacao = 18
	bolsa_de_pecas.clear()
	for formato in ["i", "j", "l", "o", "s", "t", "z"]:
		bolsa_de_pecas.append(_peca("peca_" + formato))
	gerenciador_reliquias.limpar()
	_iniciar_fase()


func _atualizar_hud_pecas() -> void:
	hud.label_pecas.text = "%d / ∞" % pecas_posicionadas


func _process(delta: float) -> void:
	super._process(delta)
	if _carregando:
		return
	if etapa_concluida:
		tabuleiro.congelar()
		return
	match etapa:
		Etapa.MOVIMENTO:
			_esquerda_feita = _esquerda_feita or tabuleiro.pos_atual.x < _posicao_anterior.x
			_direita_feita = _direita_feita or tabuleiro.pos_atual.x > _posicao_anterior.x
			resultado_guia.text = "Esquerda: %s   Direita: %s" % ["OK" if _esquerda_feita else "…", "OK" if _direita_feita else "…"]
			if _esquerda_feita and _direita_feita:
				_concluir_etapa("Muito bem! Você controla a posição horizontal da peça.")
		Etapa.ROTACAO:
			if tabuleiro.indice_rotacao != _rotacao_anterior:
				_concluir_etapa("A rotação mudou o encaixe. Os dois sentidos de giro estão disponíveis nos controles.")
		Etapa.QUEDA:
			if tabuleiro.casas_descidas_hard_drop > 0:
				_concluir_etapa("A peça chegou ao ponto indicado pela silhueta. Use essa projeção para planejar seus encaixes.")
		Etapa.COFRE:
			if _reserva_cofre != null and not _reserva_cofre.resgatada:
				resultado_guia.text = "Cofre: %d fichas guardadas." % _reserva_cofre.saldo
				if _reserva_cofre.saldo > 0:
					instrucoes_guia.text = "Agora use %s para soltar as Bombas sobre o Cofre. Continue até destruir seu último bloco e resgatar o saldo." % _teclas("cair_imediatamente")
	_posicao_anterior = tabuleiro.pos_atual
	_rotacao_anterior = tabuleiro.indice_rotacao
	_atualizar_destaques()


func _carregar_etapa(nova_etapa: Etapa, dica: String = "") -> void:
	_carregando = true
	etapa = nova_etapa
	etapa_concluida = false
	_esquerda_feita = false
	_direita_feita = false
	_limpou_linha = false
	_explodiu_blocos = false
	_quebrou_vidro = false
	_reserva_cofre = null
	alvos.clear()
	if etapa == Etapa.FINAL:
		_concluir_etapa("Você já pode escolher um modo no menu. Durante a partida, Esc abre a pausa e as descrições dos seus efeitos.")
		_atualizar_textos()
		_carregando = false
		return
	gerenciador_reliquias.limpar()
	_iniciar_fase()
	tabuleiro.limpar_peca()
	tabuleiro.limpar_grid()
	var principal: Peca = _peca("peca_t")
	var proxima: Peca = _peca("peca_i")
	var origem := Vector2i(5, 2)
	match etapa:
		Etapa.QUEDA:
			principal = _peca("peca_i")
		Etapa.LINHA, Etapa.RELIQUIA:
			principal = _peca("peca_i")
			for x in [1, 2, 3, 4, 9, 10]:
				_colocar_bloco(Vector2i(x, 20), _peca("peca_j"))
			for x in range(5, 9):
				_marcar(Vector2i(x, 20))
			if etapa == Etapa.RELIQUIA:
				origem.x = 7
				gerenciador_reliquias.adquirir(load("res://entities/reliquias/resources/vamos_usar/reliquia_bonus_hard_drop.tres"))
		Etapa.FANTASMA:
			principal = _peca("peca_fantasma_o")
			for posicao in [Vector2i(4, 12), Vector2i(5, 12), Vector2i(4, 19), Vector2i(5, 19), Vector2i(4, 20)]:
				_colocar_bloco(posicao, _peca("peca_j"))
			_marcar(Vector2i(5, 20))
		Etapa.AREIA:
			principal = _peca("peca_areia_l")
			for x in [4, 5]:
				for y in range(17, 21):
					_colocar_bloco(Vector2i(x, y), _peca("peca_j"))
			_marcar(Vector2i(6, 20))
		Etapa.BOMBA:
			principal = _peca("peca_bomba")
			for posicao in [Vector2i(4, 19), Vector2i(6, 19), Vector2i(4, 20), Vector2i(5, 20), Vector2i(6, 20)]:
				_colocar_bloco(posicao, _peca("peca_j"))
			_marcar(Vector2i(5, 19))
		Etapa.VIDRO:
			principal = _peca("peca_o")
			_incluir_peca_na_bolsa(_peca("peca_vidro_o"))
			for x in [4, 5]:
				for y in [19, 20]:
					_colocar_bloco(Vector2i(x, y), _peca("peca_vidro_o"))
		Etapa.COFRE:
			principal = _peca("peca_o")
			proxima = _peca("peca_bomba")
			origem.x = 8
			var cofre: Peca = _peca("peca_cofre_o")
			_incluir_peca_na_bolsa(cofre)
			_reserva_cofre = ReservaDePontos.new()
			_reserva_cofre.fichas_por_peca = cofre.fichas_guardadas_por_peca
			for x in [4, 5]:
				for y in [19, 20]:
					_colocar_bloco(Vector2i(x, y), cofre, _reserva_cofre)
	_incluir_peca_na_bolsa(principal)
	tabuleiro.peca = principal
	tabuleiro.peca_atlas = principal.coords_no_atlas
	tabuleiro.prox_peca = proxima
	tabuleiro.prox_peca_atlas = proxima.coords_no_atlas
	tabuleiro.pecas_do_saco.assign([proxima])
	tabuleiro.saco_atual.assign([proxima])
	tabuleiro.pos_inicial = origem
	tabuleiro.proxima_peca_sorteada.emit(proxima, proxima.coords_no_atlas)
	tabuleiro.criar_peca()
	_posicao_anterior = tabuleiro.pos_atual
	_rotacao_anterior = tabuleiro.indice_rotacao
	_carregando = false
	if etapa == Etapa.BOAS_VINDAS:
		_concluir_etapa("Clique em COMEÇAR para praticar. Você pode repetir ou pular uma etapa a qualquer momento.")
	else:
		resultado_guia.text = dica
	_atualizar_textos()
	hud.atualizar_rotulo_da_fase("TUTORIAL GUIADO")
	hud.label_meta.text = "TREINO"
	hud.ajustar_valores_numericos()


func _peca(arquivo: String) -> Peca:
	return (load(PASTA_PECAS + arquivo + ".tres") as Peca).criar_copia()


func _incluir_peca_na_bolsa(peca: Peca) -> void:
	if peca.nome_do_tipo_especial.is_empty():
		return
	for outra in bolsa_de_pecas:
		if outra.nome_do_tipo_especial == peca.nome_do_tipo_especial:
			return
	bolsa_de_pecas.append(peca.criar_copia())


func _colocar_bloco(posicao: Vector2i, modelo: Peca, reserva: ReservaDePontos = null) -> void:
	var travamento := TravamentoDePeca.new()
	travamento.peca = modelo
	travamento.reserva_de_pontos = reserva
	tabuleiro.set_cell(posicao, modelo.id_fonte_tiles, modelo.coords_no_atlas)
	tabuleiro.blocos_fixados[posicao] = BlocoFixado.criar_a_partir_da_peca(modelo, travamento)


func _marcar(posicao: Vector2i) -> void:
	alvos.set_cell(posicao, 0, Vector2i(7, 0))


func _quando_reserva_usada(peca: Peca, _atlas: Vector2i) -> void:
	if not _carregando and etapa == Etapa.RESERVA and peca != null:
		_concluir_etapa("A peça guardada aparece na RESERVA, à direita. Uma nova troca fica disponível depois de posicionar a peça atual.")


func _quando_peca_posicionada(peca: Peca, casas: int) -> void:
	if _carregando or etapa_concluida:
		return
	match etapa:
		Etapa.LINHA:
			if _limpou_linha:
				_concluir_etapa("Linha eliminada! Observe a pontuação: os blocos destruídos renderam %d pontos." % pontuacao)
		Etapa.FANTASMA:
			if peca.atravessa_blocos() and tabuleiro.posicoes_ultima_peca.has(Vector2i(5, 20)):
				_concluir_etapa("Apenas a casa vazia recebeu um bloco. As casas já ocupadas foram preservadas.")
		Etapa.AREIA:
			var bloco: BlocoFixado = tabuleiro.blocos_fixados.get(Vector2i(6, 20))
			if bloco != null and bloco.efeitos.has(load("res://entities/pecas/efeitos/efeito_areia.tres")):
				_concluir_etapa("A parte sem apoio caiu sozinha até o fundo. A Areia volta a cair se perder o apoio depois.")
		Etapa.BOMBA:
			if _explodiu_blocos:
				_concluir_etapa("A Bomba abriu espaço ao explodir a área de 3 × 3. Os blocos destruídos também pontuaram.")
		Etapa.VIDRO:
			if _quebrou_vidro:
				_concluir_etapa("O Vidro quebrou com o peso da peça comum. Seu bônus de pontuação vem acompanhado dessa fragilidade.")
		Etapa.COFRE:
			tabuleiro.pos_inicial = Vector2i(5, 2)
			if _reserva_cofre != null and _reserva_cofre.resgatada:
				_concluir_etapa("O saldo foi resgatado ao eliminar o último bloco! O Cofre tem zero pontos base e guarda fichas por cada peça posicionada depois dele.")
			return
		Etapa.RELIQUIA:
			if _limpou_linha and casas > 0:
				_concluir_etapa("A Âncora Dourada adicionou bônus pela distância da queda. Sua linha valeu %d pontos. Na pausa, você pode consultar as descrições dos efeitos." % pontuacao)
	if not etapa_concluida:
		_carregar_etapa.call_deferred(etapa, "Vamos tentar novamente. Use a silhueta e as casas marcadas para planejar o encaixe.")


func _concluir_etapa(mensagem: String) -> void:
	etapa_concluida = true
	tabuleiro.congelar()
	alvos.clear()
	resultado_guia.text = mensagem
	botao_continuar.disabled = false
	botao_continuar.text = "VOLTAR AO MENU" if etapa == Etapa.FINAL else ("COMEÇAR" if etapa == Etapa.BOAS_VINDAS else "CONTINUAR")
	_atualizar_destaques()


func _avancar_etapa() -> void:
	if not etapa_concluida:
		return
	if etapa == Etapa.FINAL:
		_voltar_ao_menu()
	else:
		_carregar_etapa((int(etapa) + 1) as Etapa)


func _repetir_etapa() -> void:
	_carregar_etapa(Etapa.BOAS_VINDAS if etapa == Etapa.FINAL else etapa)


func _pular_etapa() -> void:
	_carregar_etapa((int(etapa) + 1) as Etapa)


func _on_fim_de_jogo() -> void:
	_carregar_etapa.call_deferred(etapa, "O espaço acabou. Vamos repetir este desafio com o tabuleiro preparado.")


func _perder_partida() -> void:
	_on_fim_de_jogo()


func _voltar_ao_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/menu_inicial.tscn")


func _atualizar_textos() -> void:
	progresso_guia.text = "TUTORIAL • %02d / %02d" % [mini(int(etapa), TOTAL_ETAPAS), TOTAL_ETAPAS]
	titulo_guia.text = TITULOS[etapa]
	objetivo_guia.text = OBJETIVOS[etapa]
	botao_continuar.disabled = not etapa_concluida
	botao_continuar.text = "VOLTAR AO MENU" if etapa == Etapa.FINAL else ("COMEÇAR" if etapa == Etapa.BOAS_VINDAS else "CONTINUAR")
	botao_pular.visible = etapa > Etapa.BOAS_VINDAS and etapa < Etapa.FINAL
	botao_repetir.text = "RECOMEÇAR" if etapa == Etapa.FINAL else "REPETIR ETAPA"
	match etapa:
		Etapa.BOAS_VINDAS:
			instrucoes_guia.text = "Cada desafio libera a próxima explicação quando você realiza a ação. As peças caem devagar e o treino pode ser repetido. Use Esc para pausar."
		Etapa.MOVIMENTO:
			instrucoes_guia.text = "Use %s para ir à esquerda e %s para ir à direita. Tente os dois lados. A peça continua respeitando as bordas do tabuleiro." % [_teclas("mover_esquerda"), _teclas("mover_direita")]
		Etapa.ROTACAO:
			instrucoes_guia.text = "Use %s para girar no sentido horário ou %s para girar no sentido anti-horário. Faça um giro e observe a mudança de formato." % [_teclas("rotacionar_sentido_horario"), _teclas("rotacionar_sentido_anti_horario")]
		Etapa.RESERVA:
			instrucoes_guia.text = "Aperte %s para guardar esta peça. Observe qual entra em jogo e onde a peça guardada aparece." % _teclas("armazenar_peca")
		Etapa.QUEDA:
			instrucoes_guia.text = "A silhueta mostra onde a peça vai aterrissar. Aperte %s para descer até ela. Para apenas acelerar a queda, use %s." % [_teclas("cair_imediatamente"), _teclas("acelerar_queda")]
		Etapa.LINHA:
			instrucoes_guia.text = "Faltam quatro blocos na linha de baixo. Mova a I duas casas à direita, mantendo-a horizontal, e use %s. Espere ela se fixar." % _teclas("cair_imediatamente")
		Etapa.FANTASMA:
			instrucoes_guia.text = "Esta O azul-clara atravessa a faixa de blocos. Use %s para levá-la ao fundo. Ela preenche apenas a casa livre e se fixa automaticamente; %s também permite materializar na posição atual." % [_teclas("cair_imediatamente"), _teclas("materializar_fantasma")]
		Etapa.AREIA:
			instrucoes_guia.text = "Mantenha a peça sobre os pilares e use %s. Ao travar, cada bloco cai sozinho: a parte sobre o buraco vai mais fundo." % _teclas("cair_imediatamente")
		Etapa.BOMBA:
			instrucoes_guia.text = "Use %s para deixar a Bomba entre os blocos preparados. Ao travar, ela destrói a área de 3 × 3 ao redor." % _teclas("cair_imediatamente")
		Etapa.VIDRO:
			instrucoes_guia.text = "Use %s para apoiar a O sobre o Vidro. Observe como ele quebra. Os blocos de vidro aumentam o multiplicador quando pontuam." % _teclas("cair_imediatamente")
		Etapa.COFRE:
			instrucoes_guia.text = "Um Cofre já está no fundo. Use %s para posicionar a O longe dele e acumular as primeiras fichas. Depois, você receberá Bombas para resgatar o saldo." % _teclas("cair_imediatamente")
		Etapa.RELIQUIA:
			instrucoes_guia.text = "A Âncora Dourada está equipada no topo. Ela dá bônus por cada casa da queda imediata. A I já está alinhada: use %s e observe o resultado da linha." % _teclas("cair_imediatamente")
		Etapa.FINAL:
			instrucoes_guia.text = "Nas partidas, alcance a meta antes de gastar o limite de peças. As recompensas ajudam a montar sua estratégia. O Guia do jogo no menu continua disponível para consulta."
	_atualizar_destaques()


func _atualizar_destaques() -> void:
	teclas_guia.exibir(_acoes_necessarias())
	if etapa_concluida:
		if _pulso_continuar == null or not _pulso_continuar.is_valid():
			_pulso_continuar = create_tween().set_loops()
			_pulso_continuar.tween_property(botao_continuar, "modulate", Color(1, 0.65, 0.8), 0.55)
			_pulso_continuar.tween_property(botao_continuar, "modulate", Color.WHITE, 0.55)
	else:
		if _pulso_continuar != null and _pulso_continuar.is_valid():
			_pulso_continuar.kill()
		botao_continuar.modulate = Color.WHITE


func _acoes_necessarias() -> Array[String]:
	var acoes: Array[String] = []
	if etapa_concluida:
		return acoes
	match etapa:
		Etapa.MOVIMENTO:
			if not _esquerda_feita:
				acoes.append("mover_esquerda")
			if not _direita_feita:
				acoes.append("mover_direita")
		Etapa.ROTACAO:
			acoes.assign(["rotacionar_sentido_horario", "rotacionar_sentido_anti_horario"])
		Etapa.RESERVA:
			acoes.append("armazenar_peca")
		Etapa.LINHA, Etapa.RELIQUIA:
			if tabuleiro.indice_rotacao % 2 != 0:
				acoes.assign(["rotacionar_sentido_horario", "rotacionar_sentido_anti_horario"])
			elif tabuleiro.pos_atual.x != 7:
				acoes.append("mover_direita" if tabuleiro.pos_atual.x < 7 else "mover_esquerda")
			elif tabuleiro.casas_descidas_hard_drop == 0:
				acoes.append("cair_imediatamente")
		Etapa.FANTASMA:
			if tabuleiro.casas_descidas_hard_drop == 0:
				acoes.append("cair_imediatamente")
			else:
				acoes.append("materializar_fantasma")
		Etapa.QUEDA, Etapa.AREIA, Etapa.BOMBA, Etapa.VIDRO, Etapa.COFRE:
			if tabuleiro.casas_descidas_hard_drop == 0:
				acoes.append("cair_imediatamente")
	return acoes


func _teclas(acao: String) -> String:
	var nomes: PackedStringArray = []
	for codigo in Configuracoes.obter_teclas(acao):
		nomes.append(NOMES_TECLAS.get(codigo, OS.get_keycode_string(codigo)))
	return " / ".join(nomes)


func _organizar_guia() -> void:
	var tela: Vector2 = get_viewport().get_visible_rect().size
	var origem: Vector2 = tabuleiro.position
	hud.get_node("PainelMeta").hide()
	var painel_pontos: Control = hud.get_node("PainelPontuacao")
	painel_pontos.position = origem - Vector2(452, 0)
	painel_pontos.size = Vector2(420, 176)
	painel_guia.position = Vector2(maxf(24, origem.x - 632), origem.y + 200)
	painel_guia.size = Vector2(600, maxf(0, tela.y - painel_guia.position.y - 28))
