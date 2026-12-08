
# "a cada x segundos a peça em jogo vira uma cópia de outra peça do saco, e essa cópia
# ganha pontos por quadradinho (só nesta instância, a bolsa não é alterada). Se a nova
# peça não couber, tenta outras. Se nenhuma couber, mantém a peça atual"
# Pouco antes de transformar, a peça pisca de leve (aviso visual configurável).
class_name ReliquiaCamaleao
extends Reliquia

# quantas peças diferentes são tentadas antes de desistir da transformação
const TENTATIVAS_MAXIMAS: int = 3

## a cada quantos segundos a peça em jogo se transforma. Um valor por nível
@export var intervalo_em_segundos_por_nivel: Array[float] = [3.0, 2.5, 2.0]
## pontos por quadradinho somados à cópia. Um valor por nível
@export var pontos_extras_por_nivel: Array[int] = [6, 10, 15]

@export_category("Aviso visual (antes da transformação)")
## quantos segundos ANTES da transformação o aviso dura. 0 desliga o aviso
@export_range(0.0, 3.0, 0.05, "suffix:s") var aviso_duracao_segundos: float = 0.8
## quantas piscadas acontecem dentro dessa duração. 0 desliga o aviso
@export_range(0, 10) var aviso_numero_de_piscadas: int = 3
## brilho máximo de cada piscada (0 a 1). Valores baixos deixam o efeito sutil
@export_range(0.0, 1.0, 0.01) var aviso_intensidade: float = 0.3
@export var aviso_cor: Color = Color(1.0, 0.95, 0.8)

# estado da relíquia (sem @export, então cada cópia começa zerada). O tempo corre
# continuamente: travar uma peça ou usar o hold não reinicia a contagem
var segundos_acumulados: float = 0.0

func ao_passar_tempo(contexto: ContextoDeTempo) -> void:
	var intervalo_em_segundos: float = escolher_por_nivel(intervalo_em_segundos_por_nivel)
	if intervalo_em_segundos <= 0.0:
		return
	
	# o tempo não corre enquanto a peça está apoiada: evita transformar a peça entre o
	# hard drop e a fixação
	if contexto.peca_apoiada:
		return
	
	segundos_acumulados += contexto.delta
	_pedir_aviso_visual(contexto, intervalo_em_segundos)
	if segundos_acumulados < intervalo_em_segundos:
		return
	
	# o intervalo é consumido mesmo que a troca falhe: a próxima tentativa é daqui a um intervalo
	segundos_acumulados -= intervalo_em_segundos
	
	var candidatas: Array[Peca] = _sortear_candidatas(contexto)
	if candidatas.is_empty():
		return
	
	contexto.propor_substituicao(candidatas, self)


# dentro da janela final, "n" piscadas suaves (cada uma sobe e desce). A relíquia só PEDE o
# brilho pelo contexto; quem desenha é o AvisoDeTransformacao
func _pedir_aviso_visual(contexto: ContextoDeTempo, intervalo_em_segundos: float) -> void:
	if aviso_intensidade <= 0.0 or aviso_numero_de_piscadas <= 0 or aviso_duracao_segundos <= 0.0:
		return
	var janela: float = minf(aviso_duracao_segundos, intervalo_em_segundos)
	var restante: float = intervalo_em_segundos - segundos_acumulados
	if restante > janela or restante <= 0.0:
		return
	var progresso: float = 1.0 - restante / janela
	var piscada: float = absf(sin(progresso * PI * float(aviso_numero_de_piscadas)))
	contexto.definir_aviso(piscada * aviso_intensidade, aviso_cor)


# até TENTATIVAS_MAXIMAS cópias de formatos diferentes entre si e diferentes do atual
func _sortear_candidatas(contexto: ContextoDeTempo) -> Array[Peca]:
	var pecas_embaralhadas: Array[Peca] = contexto.pecas_do_saco.duplicate()
	pecas_embaralhadas.shuffle()
	
	var pontos_extras: int = escolher_por_nivel(pontos_extras_por_nivel)
	var formatos_usados: Array[String] = [contexto.peca_atual.tipo_peca]
	var candidatas: Array[Peca] = []
	
	for peca_do_saco in pecas_embaralhadas:
		if peca_do_saco.tipo_peca in formatos_usados:
			continue
		formatos_usados.append(peca_do_saco.tipo_peca)
		
		var copia: Peca = peca_do_saco.criar_copia()
		copia.pontos_extras += pontos_extras
		candidatas.append(copia)
		
		if candidatas.size() >= TENTATIVAS_MAXIMAS:
			break
	
	return candidatas
