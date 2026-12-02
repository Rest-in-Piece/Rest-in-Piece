# liga o personagem escolhido à partida. É criado por código (instalar) como filho do
# GameManager, igual ao CamadaDeEfeitosVisuais: assim tetris.gd, hud.gd, hud.tscn e
# interface_partida.gd não precisam ser editados.
#
# As habilidades recebem ESTE objeto em "ativar(partida)" e usam só a API pública dele
# (tabuleiro, substituir_por_habilidade, criar_candidatas_de_transmutacao).
class_name PersonagemDaPartida
extends Node

## marca (Peca.set_meta) a peça criada por uma habilidade. As relíquias que trocam a peça
## em jogo (ex: Camaleão) ignoram peças marcadas
const META_PECA_PROTEGIDA: StringName = &"de_habilidade"
const CENA_DA_PARTIDA: String = "res://core/tetris.tscn"
const CENA_DA_SELECAO: String = "res://ui/selecao/selecao_personagem.tscn"
const ESPACO_ENTRE_PAINEIS: float = 16.0
const ALTURA_MINIMA_DO_PAINEL: float = 340.0

var gerenciador: Node
var tabuleiro: TileMapLayer
var personagem: Personagem
var controle: ControleDeHabilidade
var painel: PainelPersonagem


# Devolve false quando a cena está sendo trocada: nesse caso o GameManager deve sair do
# _ready (return). Devolve true em todos os outros casos, com ou sem personagem
static func instalar(game_manager: Node) -> bool:
	# o tutorial herda do GameManager, mas não tem personagem
	if game_manager.scene_file_path != CENA_DA_PARTIDA:
		return true

	if Personagem.selecionado == null:
		# testes automáticos (--headless) seguem sem personagem
		if DisplayServer.get_name() == "headless":
			return true
		# a partida foi aberta direto (F6): passa pela seleção e volta
		game_manager.get_tree().change_scene_to_file.call_deferred(CENA_DA_SELECAO)
		return false

	var instancia := PersonagemDaPartida.new()
	instancia.name = "PersonagemDaPartida"
	game_manager.add_child(instancia)
	instancia._configurar(game_manager)
	return true


func _configurar(game_manager: Node) -> void:
	gerenciador = game_manager
	tabuleiro = game_manager.tabuleiro
	personagem = Personagem.selecionado

	var hud: CanvasLayer = game_manager.hud
	painel = PainelPersonagem.new()
	painel.name = "PainelPersonagem"
	hud.add_child(painel)
	# antes do véu, pra ser escurecido junto com o resto nas telas de recompensa
	hud.move_child(painel, hud.get_node("Veu").get_index())
	painel.exibir_personagem(personagem)

	# o painel acompanha o PainelReserva: o interface_partida.gd reposiciona os dois
	var reserva := hud.get_node("PainelReserva") as Control
	reserva.item_rect_changed.connect(_alinhar_painel.bind(reserva))
	_alinhar_painel.call_deferred(reserva)

	controle = ControleDeHabilidade.new()
	controle.name = "ControleDeHabilidade"
	add_child(controle)
	controle.recarga_alterada.connect(painel.atualizar_recarga)
	controle.habilidade_falhou.connect(painel.avisar_falha)
	controle.configurar(self, personagem.habilidade)
	# cada fase começa com a ultimate pronta
	tabuleiro.jogo_iniciado.connect(controle.reiniciar)


# fica na coluna da direita, abaixo da RESERVA, até a base do tabuleiro
func _alinhar_painel(reserva: Control) -> void:
	var topo: float = reserva.position.y + reserva.size.y + ESPACO_ENTRE_PAINEIS
	var base: float = tabuleiro.position.y \
			+ (tabuleiro.LINHAS + 2) * tabuleiro.tile_set.tile_size.y * tabuleiro.scale.y
	painel.position = Vector2(reserva.position.x, topo)
	painel.size = Vector2(reserva.size.x, maxf(base - topo, ALTURA_MINIMA_DO_PAINEL))


# ---------- API usada pelas habilidades ----------

# troca a peça em jogo por uma criada pela habilidade. Devolve false se não coube
func substituir_por_habilidade(nova_peca: Peca) -> bool:
	if not tabuleiro.substituir_peca_atual(nova_peca):
		return false
	nova_peca.set_meta(META_PECA_PROTEGIDA, true)
	# dá um novo tempo de fixação, caso a peça estivesse quase travando
	tabuleiro.etapas_fixacao = 0.0
	return true


# a peça em jogo convertida em cada tipo especial possível, em ordem aleatória.
# Reaproveita a montagem da recompensa de peças do GameManager (que já trata Bomba e
# peças de formato fixo, como o Cofre)
func criar_candidatas_de_transmutacao() -> Array[Peca]:
	var atual: Peca = tabuleiro.peca
	var candidatas: Array[Peca] = []
	# a bomba não tem formato de tetraminó pra ser aproveitado
	if atual.tipo_peca == "BOMBA":
		return candidatas

	var tipos: Array[Peca] = gerenciador.tipos_especiais_de_peca.duplicate()
	tipos.shuffle()
	for tipo in tipos:
		if tipo == null:
			continue
		# não transmuta pro mesmo tipo especial que a peça já é
		if atual.nome_do_tipo_especial != "" and tipo.nome_do_tipo_especial == atual.nome_do_tipo_especial:
			continue
		var nova: Peca = gerenciador._criar_peca_de_recompensa(tipo, atual)
		# mantém os buffs que a peça atual já tinha
		nova.pontos_extras = atual.pontos_extras
		nova.multiplicador_extra = atual.multiplicador_extra
		candidatas.append(nova)
	return candidatas
