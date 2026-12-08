
# ajustes da INTERFACE DINÂMICA (efeitos visuais da tela principal) e do bônus de combo e de
# múltiplas linhas. Toda adição tem uma chave pra desligar e, quando faz sentido, uma intensidade.
#
# O arquivo editável é ui/dinamica/config_interface_padrao.tres (vale pra partida e pro menu).
# O GameManager também aceita outro arquivo em "Config Interface".
# Nada daqui mexe nas regras do jogo, EXCETO o grupo "Mecânica: combo e múltiplas linhas".

class_name ConfigInterface
extends Resource

const CAMINHO_PADRAO: String = "res://ui/dinamica/config_interface_padrao.tres"
const CAMINHO_EFEITO_BASE: String = "res://assets/visual_fx/pecas/resources/impacto_poeira.tres"


@export_category("Geral")
## desliga TODOS os efeitos visuais de uma vez (o bônus de combo tem chave própria, abaixo)
@export var efeitos_visuais_ativos: bool = true
## multiplica a intensidade de todos os efeitos (0 = quase parado, 2 = o dobro)
@export_range(0.0, 2.0, 0.05) var intensidade_global: float = 1.0


@export_category("Mecânica: combo e múltiplas linhas")
## cada peça seguida que completa linhas aumenta o combo. A partir do 2º, soma multiplicador
@export var bonus_combo_ativo: bool = true
## multiplicador somado por nível de combo (o 2º da sequência é nível 1, o 3º é nível 2...)
@export_range(0.0, 2.0, 0.01) var multiplicador_por_nivel_de_combo: float = 0.1
## o nível de combo que conta pro bônus nunca passa deste valor
@export_range(1, 50) var combo_maximo_para_bonus: int = 10
## completar várias linhas de uma vez soma multiplicador
@export var bonus_linhas_ativo: bool = true
## multiplicador somado por quantidade de linhas: [1 linha, 2, 3, 4]. Mais de 4 usa o último valor
@export var multiplicador_por_numero_de_linhas: Array[float] = [0.0, 0.1, 0.25, 0.5]


@export_category("Pontuação: feedback de combo e linhas")
## painel logo abaixo da pontuação mostrando o combo e o quanto cada bônus rendeu
@export var painel_de_bonus_ativo: bool = true
## mostra o contador "COMBO ×N" dentro desse painel
@export var indicador_de_combo_ativo: bool = true
## mostra quantos pontos os bônus de combo e de linhas renderam na jogada
@export var mostrar_ganho_em_pontos: bool = true
## quanto tempo os detalhes da última jogada ficam visíveis
@export_range(0.5, 10.0, 0.1, "suffix:s") var duracao_do_destaque_s: float = 3.5
## faíscas saindo do número enquanto os pontos são somados
@export var faiscas_na_pontuacao_ativas: bool = true
@export_range(0.0, 2.0, 0.05) var intensidade_das_faiscas: float = 1.0
## o número da pontuação vai ficando com a cor de destaque conforme se aproxima da meta
@export var cor_da_pontuacao_pelo_progresso_ativa: bool = true


@export_category("Meta")
## barra de progresso sob o número da meta
@export var barra_da_meta_ativa: bool = true
## frações da meta (0 a 1) marcadas na barra
@export var marcos_da_meta: Array[float] = [0.25, 0.5, 0.75]
## o painel da meta pulsa quando o progresso passa de "fracao_do_pulso"
@export var pulso_perto_da_meta_ativo: bool = true
@export_range(0.5, 0.99, 0.01) var fracao_do_pulso: float = 0.85


@export_category("Callouts de jogada")
## textos como "TRIPLA!", "TETRIS!" e "T-SPIN!" que sobem perto do tabuleiro
@export var callouts_ativos: bool = true
@export_range(0.0, 2.0, 0.05) var intensidade_dos_callouts: float = 1.0
## mostra também "LINHA!" quando só uma linha é limpa
@export var callout_em_linha_simples: bool = false
## mostra "COMBO ×N" embaixo do texto principal
@export var callout_de_combo_ativo: bool = true


@export_category("Próxima peça, reserva e peças restantes")
## as peças dos painéis flutuam de leve e ganham um halo pulsante
@export var pecas_vivas_ativas: bool = true
@export_range(0.0, 2.0, 0.05) var intensidade_das_pecas_vivas: float = 1.0
## a peça "voa" do painel da próxima peça (ou da reserva) até o tabuleiro
@export var transicao_de_peca_ativa: bool = true
@export_range(0.05, 1.0, 0.01, "suffix:s") var duracao_da_transicao: float = 0.22
## a peça guardada voa do tabuleiro até a reserva girando
@export var animacao_de_reserva_ativa: bool = true
## barra de peças restantes dentro do painel da próxima peça
@export var barra_de_pecas_ativa: bool = true


@export_category("Personagem")
## o retrato respira (movimento sutil, sem texturas novas)
@export var retrato_vivo_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var intensidade_da_respiracao: float = 1.0
## o retrato reage a linhas, Tetris, pilha alta e ultimate (tremida, brilho, pulo)
@export var reacoes_do_personagem_ativas: bool = true
@export_range(0.0, 2.0, 0.05) var intensidade_das_reacoes: float = 1.0
## o personagem "fala" em balões curtos
@export var baloes_de_fala_ativos: bool = true
@export_range(1.0, 60.0, 0.5, "suffix:s") var intervalo_entre_baloes: float = 7.0
@export_range(1.0, 10.0, 0.1, "suffix:s") var duracao_do_balao: float = 3.2
## a moldura, a barra e o texto da ultimate pulsam quando ela está pronta
@export var ultimate_em_destaque_ativa: bool = false
## o personagem "se assusta" quando restam estas linhas livres (ou menos) no topo
@export_range(1, 10) var linhas_livres_para_susto: int = 4
## o retrato ganha tom avermelhado pulsante quando a pilha está alta (desligado a pedido)
@export var personagem_reage_a_tensao: bool = false


@export_category("Atmosfera")
## camada de fundo animada (poeira, vagalumes, neblina e silhuetas de lápides)
@export var fundo_vivo_ativo: bool = true
@export var particulas_do_fundo_ativas: bool = true
@export_range(6, 200) var quantidade_de_particulas: int = 48
@export var neblina_ativa: bool = true
@export var silhuetas_ativas: bool = true
## o mesmo fundo vivo atrás do menu inicial
@export var fundo_vivo_no_menu_ativo: bool = true
## as bordas da tela ficam avermelhadas e pulsam quando a pilha sobe
@export var vinheta_de_tensao_ativa: bool = false
@export_range(0.0, 2.0, 0.05) var intensidade_da_vinheta: float = 1.0
## altura da pilha (em linhas) em que a tensão começa a subir
@export_range(1, 19) var altura_de_tensao_minima: int = 8
## altura da pilha (em linhas) em que a tensão chega ao máximo
@export_range(2, 20) var altura_de_tensao_maxima: int = 18
## a moldura do tabuleiro brilha ao limpar linhas e bate como um coração quando há tensão
@export var moldura_reativa_ativa: bool = true
## a moldura do tabuleiro também "bate" conforme a altura da pilha (desligado a pedido)
@export var moldura_bate_com_tensao: bool = false


@export_category("Entrada da fase")
## os painéis deslizam até o lugar quando uma fase começa
@export var entrada_de_fase_ativa: bool = true
## "FASE 01" aparece grande no começo da fase
@export var splash_da_fase_ativo: bool = true


@export_category("Juice de jogo")
## clarão atravessando a linha que foi limpa
@export var flash_ao_limpar_linha_ativo: bool = true
@export var particulas_ao_limpar_linha_ativas: bool = true
## o tabuleiro treme ao limpar linhas
@export var tremor_de_tela_ativo: bool = true
@export_range(0.0, 3.0, 0.05) var intensidade_do_tremor: float = 1.0
## pausa de uma fração de segundo em Tetris e spin
@export var hit_stop_ativo: bool = true
@export_range(0.01, 0.2, 0.005, "suffix:s") var duracao_do_hit_stop: float = 0.045
## toda peça que trava levanta poeira (reaproveita o efeito visual "efeito_visual_base")
@export var vfx_base_ao_travar_ativo: bool = true
## deixe vazio pra usar impacto_poeira.tres
@export var efeito_visual_base: EfeitoVisual


@export_category("Dicas")
## dicas curtas na primeira partida (mover, queda imediata, reserva)
@export var dicas_contextuais_ativas: bool = true


@export_category("Fundo de teste")
## TESTE: textura no fundo da partida. Vazio = comportamento anterior (com o cemitério).
## Preenchida: o cemitério (silhuetas de lápides) some automaticamente
@export var textura_de_fundo: Texture2D
## escurece/colore a textura (branco = original; cinza escurece)
@export var cor_da_textura_de_fundo: Color = Color(1, 1, 1, 1)


static func carregar_padrao() -> ConfigInterface:
	if ResourceLoader.exists(CAMINHO_PADRAO):
		var carregada := load(CAMINHO_PADRAO) as ConfigInterface
		if carregada != null:
			return carregada
	return ConfigInterface.new()


# multiplicador somado por completar "linhas" linhas de uma vez
func obter_bonus_por_linhas(linhas: int) -> float:
	if not bonus_linhas_ativo or linhas <= 0 or multiplicador_por_numero_de_linhas.is_empty():
		return 0.0
	var indice: int = clampi(linhas - 1, 0, multiplicador_por_numero_de_linhas.size() - 1)
	return maxf(multiplicador_por_numero_de_linhas[indice], 0.0)


# "combo" é quantas peças seguidas completaram linhas (1 = a primeira). Só a partir da 2ª soma
func obter_bonus_por_combo(combo: int) -> float:
	if not bonus_combo_ativo or combo < 2:
		return 0.0
	var nivel: int = mini(combo - 1, combo_maximo_para_bonus)
	return multiplicador_por_nivel_de_combo * nivel


# intensidade final de um efeito: a dele x a global
func fator(intensidade_local: float = 1.0) -> float:
	return intensidade_global * intensidade_local


func obter_efeito_visual_base() -> EfeitoVisual:
	if not efeitos_visuais_ativos or not vfx_base_ao_travar_ativo:
		return null
	if efeito_visual_base != null:
		return efeito_visual_base
	if ResourceLoader.exists(CAMINHO_EFEITO_BASE):
		return load(CAMINHO_EFEITO_BASE) as EfeitoVisual
	return null


static func nome_das_linhas(linhas: int) -> String:
	match linhas:
		1:
			return "LINHA"
		2:
			return "DUPLA"
		3:
			return "TRIPLA"
		4:
			return "TETRIS"
	return "%d LINHAS" % linhas
