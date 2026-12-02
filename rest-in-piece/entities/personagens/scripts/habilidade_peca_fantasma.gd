# Thalrion: a peça comum em jogo vira uma peça fantasma. Reaproveita o EfeitoFantasma
class_name HabilidadePecaFantasma
extends HabilidadeDePersonagem

## arraste aqui o efeito_fantasma.tres
@export var efeito_fantasma: EfeitoDePeca


func ativar(partida: Node) -> bool:
	var atual: Peca = partida.tabuleiro.peca
	if efeito_fantasma == null or not _e_peca_comum(atual):
		return false

	# cópia: a peça original da bolsa não é alterada
	var fantasma: Peca = atual.criar_copia()
	fantasma.efeitos.append(efeito_fantasma)
	fantasma.nome_do_tipo_especial = "Fantasma"
	return partida.substituir_por_habilidade(fantasma)


# comum = sem efeitos, sem fichas guardadas (Cofre), sem formato fixo e que não seja bomba
func _e_peca_comum(p: Peca) -> bool:
	return p.efeitos.is_empty() and p.fichas_guardadas_por_peca == 0 \
			and not p.formato_fixo and p.tipo_peca != "BOMBA"
