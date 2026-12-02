# classe base das ultimates. Como os EfeitoDePeca, são SEM ESTADO: a recarga em andamento
# fica no ControleDeHabilidade, nunca aqui.
class_name HabilidadeDePersonagem
extends Resource

@export var nome: String = ""
@export_multiline var descricao: String = ""
@export_range(1.0, 300.0, 1.0, "suffix:s") var tempo_de_recarga: float = 30.0


# "partida" é o GameManager. Devolve true só se a habilidade teve efeito: quando devolve
# false, a recarga NÃO é consumida
func ativar(_partida: Node) -> bool:
	return false
