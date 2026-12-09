

# esse script define e coordena a lógica do jogo. O jogador destruiu linhas? O 
# game_manager.gd calcula os pontos e chama os sinais para outros scripts executarem
# suas próprias lógicas. Não coordena física e nem interface visual.

extends Node

## fases da partida, em ordem (1 - 2 - 3...). A primeira é a que começa
@export var fases: Array[Fase]

## relíquias que podem aparecer na tela de recompensas (quando a fase não define as suas)
@export var reliquias_disponiveis: Array[Reliquia]

## relíquias que o jogador já começa a partida (útil pra testar no editor)
@export var reliquias_iniciais: Array[Reliquia]

@export_category("Efeitos sonoros")
@export var som_completar_linha: Array[AudioStreamMP3]
@export var som_passar_fase: Array[AudioStreamMP3]
## tocado uma vez quando a partida termina em derrota
@export var som_derrota: AudioStream = preload("res://assets/audio/sound_fx/mori_sound-fx-error-piano-514787.mp3")
## ajuste de volume de cada SFX, em dB (0 = original, negativo = mais baixo)
@export_range(-40.0, 30.0, 0.5, "suffix:dB") var volume_completar_linha_db: float = 0.0
@export_range(-40.0, 30.0, 0.5, "suffix:dB") var volume_passar_fase_db: float = 0.0
@export_range(-40.0, 30.0, 0.5, "suffix:dB") var volume_derrota_db: float = 0.0

@export_category("Recompensa de peças")
## Tipos especiais que podem aparecer na recompensa de peças. Arraste peças especiais
## modelo (ex: peca_areia_l.tres): só os efeitos e o visual são aproveitados, o formato é sorteado.
## Cada conjunto oferecido é de UM tipo, então tipos repetidos (mesmo nome) contam como um só
@export var tipos_especiais_de_peca: Array[Peca]

@export_category("Modo Infinito")
## parâmetros de escala do modo Infinito. Vazio = usa os valores padrão do ConfigModoInfinito
@export var config_modo_infinito: ConfigModoInfinito
## marque pra jogar o Infinito rodando a cena direto no editor (ignora o menu)
@export var forcar_modo_infinito: bool = false
## imprime no console (só em build de debug) a tabela das primeiras fases
@export var imprimir_previa_ao_iniciar: bool = false

@export_category("Interface dinâmica")
@export var config_interface: ConfigInterface

@export_category("Animação de pontuação")
## true: o tabuleiro congela enquanto os pontos são acumulados. false: o jogo continua rodando
## e a animação fica por cima
@export var pausar_tempo_ao_pontuar: bool = true
## só congela se a jogada tiver pelo menos esta quantidade de linhas (completas ou explodidas).
## Jogadas sem linhas (ex: relíquia que dá pontos na hora) nunca congelam
@export_range(1, 4) var linhas_minimas_para_pausar: int = 1
@export_range(0.25, 3.0, 0.05) var velocidade_da_animacao: float = 1.0
## quanto a intensidade sobe a cada linha animada (velocidade, balanço, pops e tom do som)
@export_range(0.0, 1.0, 0.05) var intensidade_por_linha: float = 0.35
@export var cor_fichas: Color = Color(0.16, 0.45, 0.92)
@export var cor_multiplicador: Color = Color(0.8, 0.14902, 0.286275)
## pontos deslocando até o acumulador (0,93 s)
@export var som_deslocamento_pontos: AudioStream
## acumulador x multiplicador (0,69 s)
@export var som_uniao_fichas_e_multiplicador: AudioStream
## resultado + pontuação atual (0,83 s)
@export var som_uniao_com_pontuacao: AudioStream
@export_range(-40.0, 30.0, 0.5, "suffix:dB") var volume_sons_pontuacao_db: float = 0.0
## variação aleatória do tom a cada disparo (0.06 = ±6%)
@export_range(0.0, 0.3, 0.01) var variacao_de_tom_sons: float = 0.06



const QUANTIDADE_DE_RECOMPENSAS: int = 3
const QUANTIDADE_DE_CONJUNTOS: int = 3
const PECAS_POR_CONJUNTO: int = 3
## a bolsa inicial tem N cópias de cada formato comum (I, J, L, O, S, T, Z) e nada além disso
const COPIAS_INICIAIS_POR_FORMATO: int = 2

@onready var tabuleiro: TileMapLayer = $TabuleiroTileMap
@onready var hud: CanvasLayer = %HUD
@onready var sound_fx: AudioStreamPlayer2D = $SoundFX

# variáveis lógicas
var pontuacao: int = 0
var velocidade_atual: float = 1.0
var estatisticas: EstatisticasPartida = EstatisticasPartida.new()
var _motivo_derrota: String = ""

var _congelamentos: int = 0
var indice_fase: int = 0
var modo_infinito: bool = false
# a fase em andamento (do .tres no modo Padrão, gerada no Infinito)
var _fase_atual: Fase
var fase: Fase:
	get:
		return _fase_atual

var gerenciador_reliquias: GerenciadorDeReliquias = GerenciadorDeReliquias.new()

# regras em vigor (Fase + relíquias), recriadas em _aplicar_regras
var regras_atuais: RegrasJogo

# peças que o jogador possui na partida. Cada elemento é uma CÓPIA, pra que buffs
# permanentes de uma peça não afetem as outras do mesmo tipo (nem o arquivo .tres)
var bolsa_de_pecas: Array[Peca] = []
# a bolsa depois de as relíquias alterarem uma cópia (de onde o tabuleiro sorteia)
var pecas_do_saco_atual: Array[Peca] = []

var peca_armazenada: Peca

var _aviso_de_transformacao: AvisoDeTransformacao

# limite de peças da fase
var pecas_posicionadas: int = 0
var pecas_extras_da_partida: int = 0  # somadas ao limite por efeitos (ex: relíquias)


# informações da jogada atual, consumidas quando a peça trava
var linhas_pendentes: Array[LinhaPontuada] = []
var tipo_spin_pendente: String = ""
var combo_atual: int = 0
# Reservas que existiam antes da colocação atual e suas posições para a animação.
var _reservas_da_jogada: Dictionary = {}

func _ready():
	assert(not fases.is_empty(), "defina ao menos uma fase em 'fases' no GameManager")
	
	# personagem escolhido na seleção (devolve false se foi preciso voltar a ela)
	if not PersonagemDaPartida.instalar(self):
		return
	var personagem_da_partida: Node = get_node_or_null("PersonagemDaPartida")
	if personagem_da_partida != null:
		personagem_da_partida.controle.habilidade_ativada.connect(_on_habilidade_ativada)
		
		
	
	tabuleiro.linhas_destruidas.connect(_on_linhas_destruidas)
	tabuleiro.blocos_explodidos.connect(_on_blocos_explodidos)
	tabuleiro.fim_de_jogo.connect(_on_fim_de_jogo)
	tabuleiro.blocos_fixados_alterados.connect(_atualizar_risco_pilha)
	tabuleiro.proxima_peca_sorteada.connect(hud.atualizar_proxima_peca)
	tabuleiro.peca_armazenada_alterada.connect(hud.atualizar_peca_armazenada)
	tabuleiro.peca_armazenada_alterada.connect(_on_peca_armazenada_alterada)
	tabuleiro.spin_realizado.connect(_on_spin_realizado)
	tabuleiro.peca_travando.connect(gerenciador_reliquias.processar_travamento)
	tabuleiro.peca_travando.connect(_on_peca_travando)
	tabuleiro.peca_travada.connect(_on_peca_travada)
	gerenciador_reliquias.reliquias_alteradas.connect(_aplicar_regras)
	gerenciador_reliquias.reliquias_alteradas.connect(_atualizar_hud_reliquias)
	
	hud.solicitou_novo_jogo.connect(iniciar_novo_jogo)
	hud.recompensa_reliquia_escolhida.connect(_on_recompensa_reliquia_escolhida)
	hud.transicao_de_fase_concluida.connect(_avancar_para_proxima_fase)
	hud.recompensa_conjunto_escolhido.connect(_on_recompensa_conjunto_escolhido)
	hud.recompensa_peca_removida.connect(_on_recompensa_peca_removida)
	
	EfeitosDeReliquiaNoTabuleiro.instalar(tabuleiro)
	_aviso_de_transformacao = AvisoDeTransformacao.instalar(tabuleiro)
	CamadaDeEfeitosVisuais.instalar(tabuleiro, _obter_efeitos_visuais_da_peca)
	InterfaceDinamica.instalar(self)
	
	_configurar_animacao_pontuacao()
	iniciar_novo_jogo()


func _process(delta: float):
	if tabuleiro.jogo_rodando and not tabuleiro.congelado and not estatisticas.encerrada:
		estatisticas.tempo_ativo += delta
	if not tabuleiro.jogo_rodando or tabuleiro.congelado or gerenciador_reliquias.reliquias.is_empty():
		_mostrar_aviso_de_transformacao(0.0, Color.WHITE)
		return
	
	var contexto := ContextoDeTempo.new()
	contexto.delta = delta
	contexto.peca_atual = tabuleiro.peca
	contexto.pecas_do_saco = pecas_do_saco_atual
	contexto.peca_apoiada = not tabuleiro.pode_mover(Vector2i.DOWN)
	
	gerenciador_reliquias.processar_tempo(contexto)
	_mostrar_aviso_de_transformacao(contexto.aviso_intensidade, contexto.aviso_cor)
	
	_aplicar_substituicao_de_peca(contexto)


func _mostrar_aviso_de_transformacao(intensidade: float, cor: Color) -> void:
	if _aviso_de_transformacao != null:
		_aviso_de_transformacao.definir(intensidade, cor)


# tenta as candidatas propostas pela relíquia, em ordem, até alguma caber no tabuleiro.
# Se nenhuma couber, a peça atual é mantida

func _aplicar_substituicao_de_peca(contexto: ContextoDeTempo):
	# peça criada pela habilidade do personagem não é trocada pelas relíquias (ex: Camaleão)
	if tabuleiro.peca.has_meta(PersonagemDaPartida.META_PECA_PROTEGIDA):
		return
	
	for candidata in contexto.candidatas_substituicao:
		if tabuleiro.substituir_peca_atual(candidata):
					# a relíquia só é considerada ativa se a troca de fato aconteceu
					AutoBus.reliquia_ativada.emit(contexto.reliquia_proponente)
					return

# começa uma PARTIDA do zero: volta pra primeira fase e reseta bolsa de peças e relíquias.
# A bolsa inicial é EXATAMENTE a lista "pecas" exportada no tetris.gd (TabuleiroTileMap):
# cada elemento vira uma cópia na bolsa, então repetir um .tres lá = mais cópias
func iniciar_novo_jogo():
	estatisticas = EstatisticasPartida.new()
	_motivo_derrota = ""
	modo_infinito = forcar_modo_infinito or ConfigPartida.modo == ConfigPartida.Modo.INFINITO
	if modo_infinito:
		if config_modo_infinito == null:
			config_modo_infinito = ConfigModoInfinito.new()
		if imprimir_previa_ao_iniciar and OS.is_debug_build():
			print(config_modo_infinito.gerar_previa())
	
	indice_fase = 0
	# precisa vir antes das relíquias: elas disparam _aplicar_regras, que lê "fase"
	_fase_atual = _criar_fase(indice_fase)
	
	# a bolsa precisa ser resetada antes das relíquias, que disparam o recálculo
	bolsa_de_pecas.clear()
	for peca_inicial in tabuleiro.pecas.pecas:
		if peca_inicial == null:  # slot vazio no inspetor
			continue
		bolsa_de_pecas.append(peca_inicial.criar_copia())
	
	gerenciador_reliquias.limpar()
	for reliquia in reliquias_iniciais:
		gerenciador_reliquias.adquirir(reliquia)
	
	_iniciar_fase()


# começa uma FASE: zera o que é da fase (pontuação, limite de peças, velocidade, tabuleiro)
# e mantém o que é da partida (bolsa de peças e relíquias)
func _iniciar_fase():
	hud.cancelar_animacao_pontuacao()
	_resetar_congelamento()
	
	pontuacao = 0
	velocidade_atual = fase.velocidade_inicial
	linhas_pendentes = []
	tipo_spin_pendente = ""
	combo_atual = 0
	peca_armazenada = null
	_reservas_da_jogada.clear()
	pecas_posicionadas = 0
	pecas_extras_da_partida = 0
	
	# o HUD reseta os visuais (o contador de peças é atualizado em _aplicar_regras)
	hud.atualizar_pontuacao(pontuacao)
	hud.atualizar_meta(fase.meta)
	hud.atualizar_rotulo_da_fase(_obter_rotulo_da_fase())
	hud.esconder_telas_de_fim()
	hud.limpar_peca_armazenada()
	
	# dá início ao tabuleiro
	_aplicar_regras()
	tabuleiro.novo_jogo()
	hud.iniciar_avisos_partida()


# chamado pelo HUD quando a vitória e a recompensa terminaram de ser exibidas
func _avancar_para_proxima_fase():
	if not _existe_proxima_fase():
		return
	
	indice_fase += 1
	_fase_atual = _criar_fase(indice_fase)
	_iniciar_fase()


func _existe_proxima_fase() -> bool:
	return modo_infinito or indice_fase + 1 < fases.size()


func _obter_nome_da_fase() -> String:
	if fase.nome.is_empty():
		return "Fase %d" % (indice_fase + 1)
	return fase.nome


# monta as regras em vigor (Fase + relíquias) e entrega pro tabuleiro
func _aplicar_regras():
	regras_atuais = RegrasJogo.criar_a_partir_da_fase(fase, velocidade_atual)
	gerenciador_reliquias.aplicar_regras(regras_atuais)
	tabuleiro.aplicar_regras(regras_atuais)
	
	pecas_do_saco_atual = bolsa_de_pecas.duplicate()
	gerenciador_reliquias.aplicar_pecas_do_saco(pecas_do_saco_atual)
	tabuleiro.pecas_do_saco = pecas_do_saco_atual
	
	# o limite pode ter mudado (relíquias), então o HUD é atualizado junto
	_atualizar_hud_pecas()


# usada por recompensas de fim de batalha e lojas. Cada cópia é uma peça independente
func adicionar_peca_a_bolsa(peca: Peca, copias: int = 1):
	for i in range(copias):
		bolsa_de_pecas.append(peca.criar_copia())
	_aplicar_regras()


# remove PERMANENTEMENTE uma peça da bolsa (a instância exata, não "uma igual").
# Retorna false se a peça não está na bolsa
func remover_peca_da_bolsa(peca: Peca) -> bool:
	var indice: int = bolsa_de_pecas.find(peca)
	if indice == -1:
		push_warning("remover_peca_da_bolsa: a peça não está na bolsa")
		return false
	
	bolsa_de_pecas.remove_at(indice)
	_aplicar_regras()
	return true


# usada por recompensas e lojas. Retorna false se o limite de relíquias foi atingido
func adquirir_reliquia(reliquia: Reliquia) -> bool:
	return gerenciador_reliquias.adquirir(reliquia)

func _atualizar_hud_reliquias():
	hud.atualizar_reliquias(gerenciador_reliquias.reliquias)


func obter_pecas_maximas() -> int:
	return regras_atuais.pecas_maximas + pecas_extras_da_partida

func _atualizar_hud_pecas():
	hud.atualizar_pecas(pecas_posicionadas, obter_pecas_maximas())


func _atualizar_risco_pilha() -> void:
	# A peça ativa e a projeção também usam tiles; só os dados fixados indicam a pilha.
	var linhas_livres: int = tabuleiro.LINHAS
	for posicao: Vector2i in tabuleiro.blocos_fixados:
		if tabuleiro.posicao_esta_no_tabuleiro(posicao):
			linhas_livres = mini(linhas_livres, posicao.y - 1)
	hud.atualizar_altura_pilha(linhas_livres)


func _on_linhas_destruidas(linhas: Array[LinhaPontuada]):
	if not som_completar_linha.is_empty():
		sound_fx.stream = som_completar_linha.pick_random()
		sound_fx.volume_db = volume_completar_linha_db
		sound_fx.play()
	
	# a pontuação é calculada em _on_peca_travada, aqui só guardamos a informação
	linhas_pendentes.append_array(linhas)
	
	velocidade_atual += fase.aceleracao * linhas.size()
	_aplicar_regras()
	
	if linhas.size() == 4:
		if not estatisticas.encerrada:
			estatisticas.tetris += 1
		# placeholder
		print("TETRIS")


func _on_blocos_explodidos(linhas: Array[LinhaPontuada]):
	linhas_pendentes.append_array(linhas)


func _on_spin_realizado(tipo_spin: String):
	tipo_spin_pendente = tipo_spin


func _on_peca_armazenada_alterada(peca: Peca, _atlas_coords: Vector2i):
	peca_armazenada = peca
	gerenciador_reliquias.processar_armazenamento(peca)


func _on_peca_travando(travamento: TravamentoDePeca) -> void:
	_reservas_da_jogada.clear()
	for posicao in tabuleiro.blocos_fixados:
		var reserva: ReservaDePontos = tabuleiro.blocos_fixados[posicao].reserva_de_pontos
		if reserva == null or reserva.resgatada:
			continue
		if not _reservas_da_jogada.has(reserva):
			# Uma vez por peça posicionada, independentemente dos blocos restantes.
			reserva.acumular()
			_reservas_da_jogada[reserva] = []
		_reservas_da_jogada[reserva].append(posicao)
	if travamento.peca.fichas_guardadas_por_peca > 0:
		travamento.reserva_de_pontos = ReservaDePontos.new()
		travamento.reserva_de_pontos.fichas_por_peca = travamento.peca.fichas_guardadas_por_peca


func _resgatar_reservas_eliminadas(contexto: ContextoPontuacao) -> void:
	var sobreviventes: Dictionary = {}
	for bloco in tabuleiro.blocos_fixados.values():
		if bloco.reserva_de_pontos != null:
			sobreviventes[bloco.reserva_de_pontos] = true
	for reserva: ReservaDePontos in _reservas_da_jogada:
		if sobreviventes.has(reserva):
			continue
		var fichas: int = reserva.resgatar()
		if fichas > 0:
			contexto.adicionar_fichas(fichas)
			contexto.alteracoes[-1].posicoes.assign(_reservas_da_jogada[reserva])
	_reservas_da_jogada.clear()


# toda peça que trava gera uma pontuação, com ou sem linhas destruídas
func _on_peca_travada(peca: Peca, casas_hard_drop: int):
	var contexto := ContextoPontuacao.new()
	contexto.peca = peca
	contexto.peca_armazenada = peca_armazenada
	contexto.linhas = linhas_pendentes
	contexto.tipo_spin = tipo_spin_pendente
	contexto.casas_hard_drop = casas_hard_drop
	contexto.registro = RegistroDePontuacao.new()
	contexto.registro.posicoes_peca.assign(tabuleiro.posicoes_ultima_peca)
	
	linhas_pendentes = []
	tipo_spin_pendente = ""
	
	_aplicar_bonus_base_de_spin(contexto)
	_aplicar_bonus_de_combo_e_linhas(contexto, peca)
	_resgatar_reservas_eliminadas(contexto)
	gerenciador_reliquias.processar_pontuacao(contexto)
	AutoBus.jogada_resolvida.emit(contexto)
	estatisticas.registrar_jogada(contexto)   # e_colocacao = true (padrão)
	
	# a lógica é atualizada na hora; só a EXIBIÇÃO espera a animação
	pontuacao += contexto.obter_pontuacao_final()
	# a bomba não completa linhas e não gasta uma das peças do limite
	if peca.consome_limite_de_pecas():
		pecas_posicionadas += 1
	pecas_extras_da_partida += contexto.pecas_extras
	_atualizar_hud_pecas()
	
	# o congelamento precisa começar AGORA (dentro do signal), antes de o tabuleiro criar a próxima peça
	var congelou: bool = _congelar_se_necessario(contexto)
	var completou: bool = await hud.animar_pontuacao(contexto)
	if congelou:
		_descongelar_tabuleiro()
	if not completou:
		return  # cancelada: nova partida, derrota ou fim de fase
	
	# a meta vence a fase NA HORA e tem prioridade sobre o limite de peças
	if pontuacao >= fase.meta:
		_concluir_fase()
	elif pecas_posicionadas >= obter_pecas_maximas():
		_motivo_derrota = "As peças da fase acabaram antes de alcançar a meta."
		_perder_partida()


func _congelar_se_necessario(contexto: ContextoPontuacao) -> bool:
	if not contexto.registro.tem_matematica():
		return false
	# jogada que decide a fase: sempre congela, senão o jogador continuaria jogando enquanto a
	# animação decide se ele ganhou ou perdeu
	var decisiva: bool = pontuacao >= fase.meta or pecas_posicionadas >= obter_pecas_maximas()
	var quer_pausar: bool = pausar_tempo_ao_pontuar and contexto.linhas.size() >= linhas_minimas_para_pausar
	if not decisiva and not quer_pausar:
		return false
	_congelamentos += 1
	tabuleiro.congelar()
	return true

func _descongelar_tabuleiro() -> void:
	_congelamentos = maxi(_congelamentos - 1, 0)
	if _congelamentos == 0:
		tabuleiro.descongelar()

func _resetar_congelamento() -> void:
	_congelamentos = 0
	tabuleiro.descongelar()


func _configurar_animacao_pontuacao() -> void:
	var animador: AnimadorDePontuacao = hud.animador_pontuacao
	animador.converter_posicao = _posicao_da_celula_na_tela
	animador.velocidade_global = velocidade_da_animacao
	animador.intensidade_por_linha = intensidade_por_linha
	animador.cor_fichas = cor_fichas
	animador.cor_multiplicador = cor_multiplicador
	animador.configurar_sons(som_deslocamento_pontos, som_uniao_fichas_e_multiplicador,
			som_uniao_com_pontuacao, volume_sons_pontuacao_db, variacao_de_tom_sons)

func _posicao_da_celula_na_tela(celula: Vector2i) -> Vector2:
	return tabuleiro.to_global(tabuleiro.map_to_local(celula))


# todo spin concede um bônus base, com ou sem relíquias e com ou sem linhas destruídas.
# É aplicado ANTES das relíquias, pra que elas ampliem o bônus
func _aplicar_bonus_base_de_spin(contexto: ContextoPontuacao):
	if not contexto.teve_spin():
		return
	
	contexto.adicionar_fichas(regras_atuais.fichas_base_spin)
	contexto.adicionar_multiplicador(regras_atuais.multiplicador_base_spin)


func _on_fim_de_jogo():
	_motivo_derrota = "O tabuleiro ficou sem espaço para uma nova peça."
	_perder_partida()


# pausa o jogo e entrega a sequência de vitória e recompensas ao HUD. O jogo só continua
# quando o HUD avisa (transicao_de_fase_concluida)
func _concluir_fase():
	if estatisticas.encerrada:
		return
	estatisticas.fases_concluidas += 1
	hud.cancelar_animacao_pontuacao()
	hud.atualizar_pontuacao(pontuacao)   # mostra o valor real caso tenha cortado uma animação
	_resetar_congelamento()
	
	if not som_passar_fase.is_empty():
		sound_fx.stream = som_passar_fase.pick_random()
		sound_fx.volume_db = volume_passar_fase_db
		sound_fx.play()
	
	tabuleiro.parar_jogo()
	AutoBus.fase_concluida.emit(pontuacao)
	
	if _existe_proxima_fase():
		# a bolsa vai como cópia rasa do array: as instâncias são as mesmas, então o HUD
		# devolve a peça escolhida pra remoção e ela é encontrada em remover_peca_da_bolsa
		hud.mostrar_vitoria_da_fase(_obter_nome_da_fase(), _obter_reliquias_de_recompensa(),
				_obter_conjuntos_de_pecas(), bolsa_de_pecas.duplicate(), tabuleiro.tile_set)
	else:
		hud.mostrar_vitoria_final(_obter_nome_da_fase(), _obter_resumo_da_partida(true))


# as recompensas definidas na Fase (escolha manual, pra teaser) vêm primeiro, na ordem. O que
# faltar pra completar QUANTIDADE_DE_RECOMPENSAS é sorteado do pool, sem repetir. Se o pool
# não tiver relíquias diferentes o bastante, repete relíquias pra sempre oferecer 3 opções
func _obter_reliquias_de_recompensa() -> Array[Reliquia]:
	var oferecidas: Array[Reliquia] = []
	
	for reliquia in fase.recompensas_fixas:
		if reliquia != null and oferecidas.size() < QUANTIDADE_DE_RECOMPENSAS:
			oferecidas.append(reliquia)
	
	var pool: Array[Reliquia] = _obter_pool_de_reliquias()
	
	var sorteaveis: Array[Reliquia] = []
	for reliquia in pool:
		if not oferecidas.has(reliquia):
			sorteaveis.append(reliquia)
	sorteaveis.shuffle()
	
	while oferecidas.size() < QUANTIDADE_DE_RECOMPENSAS and not sorteaveis.is_empty():
		oferecidas.append(sorteaveis.pop_back())
	
	if oferecidas.size() >= QUANTIDADE_DE_RECOMPENSAS:
		return oferecidas
	
	# o pool é pequeno demais: repete relíquias pra manter sempre 3 opções
	var repetiveis: Array[Reliquia] = pool
	if repetiveis.is_empty():
		repetiveis = oferecidas.duplicate()
	
	if repetiveis.is_empty():
		push_warning("recompensas: nenhuma relíquia disponível. Preencha 'reliquias_disponiveis' no GameManager")
		return oferecidas
	
	push_warning("recompensas: só há %d relíquia(s) diferente(s) disponível(is). Repetindo pra completar %d opções. Adicione mais relíquias em 'reliquias_disponiveis'" % [oferecidas.size() + sorteaveis.size(), QUANTIDADE_DE_RECOMPENSAS])
	while oferecidas.size() < QUANTIDADE_DE_RECOMPENSAS:
		oferecidas.append(repetiveis.pick_random())
	
	return oferecidas


# o pool sem os elementos vazios do inspetor
func _obter_pool_de_reliquias() -> Array[Reliquia]:
	var pool: Array[Reliquia] = []
	for reliquia in reliquias_disponiveis:
		if reliquia != null:
			pool.append(reliquia)
	return pool


func _on_recompensa_reliquia_escolhida(reliquia: Reliquia):
	if not gerenciador_reliquias.adquirir(reliquia):
		push_warning("limite de relíquias atingido: a recompensa foi descartada")


func _perder_partida():
	if estatisticas.encerrada:
		return
	hud.cancelar_animacao_pontuacao()
	hud.atualizar_pontuacao(pontuacao)   # mostra o valor real caso tenha cortado uma animação
	_resetar_congelamento()
	tabuleiro.parar_jogo()
	if som_derrota != null:
		sound_fx.stream = som_derrota
		sound_fx.volume_db = volume_derrota_db
		sound_fx.play()
	hud.mostrar_tela_derrota(_obter_resumo_da_partida(false))
	AutoBus.partida_perdida.emit(pontuacao)


func _on_habilidade_ativada(_habilidade: HabilidadeDePersonagem) -> void:
	if not estatisticas.encerrada:
		estatisticas.habilidades_usadas += 1


func _obter_resumo_da_partida(vitoria: bool) -> Dictionary:
	estatisticas.encerrada = true
	var personagem_da_partida: Node = get_node_or_null("PersonagemDaPartida")
	return {
		"vitoria": vitoria,
		"motivo": _motivo_derrota,
		"modo_infinito": modo_infinito,
		"fase_alcancada": indice_fase + 1,
		"total_fases": fases.size(),
		"pontos_da_fase": pontuacao,
		"meta_da_fase": fase.meta,
		"estatisticas": estatisticas.obter_dados(),
		"personagem": personagem_da_partida.personagem if personagem_da_partida != null else null,
		"reliquias": gerenciador_reliquias.reliquias.duplicate(),
		"pecas": bolsa_de_pecas.duplicate(),
	}


# ---------- recompensa de peças ----------

# até QUANTIDADE_DE_CONJUNTOS conjuntos, cada um de um tipo especial DIFERENTE. Vazio se
# faltar tipo especial ou formato (a recompensa de peças não é oferecida)
func _obter_conjuntos_de_pecas() -> Array[ConjuntoDePecas]:
	var conjuntos: Array[ConjuntoDePecas] = []
	var formatos: Array[Peca] = _obter_formatos_comuns()
	
	# um modelo por tipo (pelo nome do tipo especial), sem vazios
	var tipos: Array[Peca] = []
	var nomes_vistos: Dictionary = {}
	for candidato in tipos_especiais_de_peca:
		if candidato == null:
			continue
		var chave: String = candidato.nome_do_tipo_especial if candidato.nome_do_tipo_especial != "" else candidato.nome
		if nomes_vistos.has(chave):
			continue
		nomes_vistos[chave] = true
		tipos.append(candidato)
	
	if formatos.is_empty() or tipos.is_empty():
		push_warning("recompensa de peças: preencha 'tipos_especiais_de_peca'. A recompensa não será oferecida")
		return conjuntos
	
	tipos.shuffle()
	for i in range(mini(QUANTIDADE_DE_CONJUNTOS, tipos.size())):
		conjuntos.append(_criar_conjunto(tipos[i], formatos))
	return conjuntos


# um conjunto = o tipo especial em formatos sorteados, ou cópias do seu formato fixo
func _criar_conjunto(tipo_especial: Peca, formatos: Array[Peca]) -> ConjuntoDePecas:
	var conjunto := ConjuntoDePecas.new()
	conjunto.nome_do_tipo = tipo_especial.nome_do_tipo_especial if tipo_especial.nome_do_tipo_especial != "" else tipo_especial.nome
	conjunto.descricao = tipo_especial.descricao
	
	# modelos de formato fixo (como o Cofre) e a bomba mantêm sua própria geometria
	if tipo_especial.formato_fixo or tipo_especial.tipo_peca == "BOMBA":
		for i in range(PECAS_POR_CONJUNTO):
			conjunto.pecas.append(tipo_especial.criar_copia())
		return conjunto
	
	var sorteados: Array[Peca] = formatos.duplicate()
	sorteados.shuffle()
	for i in range(mini(PECAS_POR_CONJUNTO, sorteados.size())):
		conjunto.pecas.append(_criar_peca_de_recompensa(tipo_especial, sorteados[i]))
	return conjunto


# formatos = peças comuns (sem efeitos) de "pecas" do tabuleiro, uma por tipo
func _obter_formatos_comuns() -> Array[Peca]:
	var formatos: Array[Peca] = []
	var vistos: Dictionary = {}
	for peca in tabuleiro.pecas.pecas:
		if peca == null or not peca.efeitos.is_empty() or peca.fichas_guardadas_por_peca > 0 or peca.tipo_peca == "BOMBA":
			continue
		if vistos.has(peca.tipo_peca):
			continue
		vistos[peca.tipo_peca] = true
		formatos.append(peca)
	return formatos


# o tipo especial dá efeitos e visual; o formato dá tipo_peca e os ângulos
func _criar_peca_de_recompensa(tipo_especial: Peca, formato: Peca) -> Peca:
	var peca: Peca = tipo_especial.criar_copia()
	if tipo_especial.formato_fixo or tipo_especial.tipo_peca == "BOMBA":
		return peca
	
	peca.tipo_peca = formato.tipo_peca
	peca.tabela_srs = "AUTO"
	peca.angulo_0 = _copiar_forma(formato.angulo_0)
	peca.angulo_90 = _copiar_forma(formato.angulo_90)
	peca.angulo_180 = _copiar_forma(formato.angulo_180)
	peca.angulo_270 = _copiar_forma(formato.angulo_270)
	return peca


func _copiar_forma(origem: Array[Vector2i]) -> Array[Vector2i]:
	var copia: Array[Vector2i] = []
	copia.assign(origem)
	return copia


# lista vazia = o jogador pulou a recompensa
func _on_recompensa_conjunto_escolhido(pecas: Array[Peca]) -> void:
	for peca in pecas:
		adicionar_peca_a_bolsa(peca)


func _on_recompensa_peca_removida(peca: Peca) -> void:
	remover_peca_da_bolsa(peca)


func _criar_fase(indice: int) -> Fase:
	if modo_infinito:
		return config_modo_infinito.gerar_fase(indice + 1)
	return fases[indice]


func _obter_rotulo_da_fase() -> String:
	if modo_infinito:
		return "FASE %02d - INFINITO" % (indice_fase + 1)
	return "FASE %02d / %02d" % [indice_fase + 1, fases.size()]

func obter_config_interface() -> ConfigInterface:
	if config_interface == null:
		config_interface = ConfigInterface.carregar_padrao()
	return config_interface


func _obter_efeitos_visuais_da_peca(peca: Peca) -> Array[EfeitoVisual]:
	var efeitos: Array[EfeitoVisual] = gerenciador_reliquias.obter_efeitos_visuais(peca)
	var base: EfeitoVisual = obter_config_interface().obter_efeito_visual_base()
	if base == null:
		return efeitos
	var extras: Array[EfeitoVisual] = [base]
	return EfeitoVisual.combinar(efeitos, extras)


func _aplicar_bonus_de_combo_e_linhas(contexto: ContextoPontuacao, peca: Peca) -> void:
	var linhas: int = contexto.linhas_destruidas
	if linhas > 0:
		combo_atual += 1
	elif peca.consome_limite_de_pecas():
		contexto.combo_perdido = combo_atual
		combo_atual = 0
	contexto.combo = combo_atual
	if linhas <= 0:
		return
	
	var configuracao: ConfigInterface = obter_config_interface()
	var bonus_linhas: float = configuracao.obter_bonus_por_linhas(linhas)
	if bonus_linhas > 0.0:
		contexto.bonus_linhas = bonus_linhas
		contexto.adicionar_multiplicador(bonus_linhas, ConfigInterface.nome_das_linhas(linhas))
	
	var bonus_combo: float = configuracao.obter_bonus_por_combo(combo_atual)
	if bonus_combo > 0.0:
		contexto.bonus_combo = bonus_combo
		contexto.adicionar_multiplicador(bonus_combo, "COMBO ×%d" % combo_atual)


# pontuação que NÃO vem de uma peça travada (ultimate da Morgana). "linhas" são as linhas
# criadas pela habilidade (completa = false); o que a estabilização do tabuleiro tenha gerado
# em cascata (linhas_pendentes) entra junto. Não mexe em combo, spin nem limite de peças.
# "reservas_afetadas" é {ReservaDePontos: [posições]} dos blocos removidos (resgate do Cofre)
func pontuar_por_habilidade(linhas: Array[LinhaPontuada], posicoes: Array[Vector2i], reservas_afetadas: Dictionary) -> void:
	if estatisticas.encerrada or not tabuleiro.jogo_rodando:
		return
	
	var contexto := ContextoPontuacao.new()
	contexto.peca = tabuleiro.peca
	contexto.peca_armazenada = peca_armazenada
	contexto.linhas.append_array(linhas)
	contexto.linhas.append_array(linhas_pendentes)
	contexto.combo = combo_atual  # só pra interface não zerar o contador de combo
	contexto.registro = RegistroDePontuacao.new()
	contexto.registro.posicoes_peca.assign(posicoes)
	linhas_pendentes = []
	
	_reservas_da_jogada = reservas_afetadas
	_resgatar_reservas_eliminadas(contexto)
	gerenciador_reliquias.processar_pontuacao(contexto)
	AutoBus.jogada_resolvida.emit(contexto)
	estatisticas.registrar_jogada(contexto, false)
	
	pontuacao += contexto.obter_pontuacao_final()
	pecas_extras_da_partida += contexto.pecas_extras
	_atualizar_hud_pecas()
	
	var congelou: bool = _congelar_se_necessario(contexto)
	var completou: bool = await hud.animar_pontuacao(contexto)
	if congelou:
		_descongelar_tabuleiro()
	if not completou:
		return
	if pontuacao >= fase.meta:
		_concluir_fase()
