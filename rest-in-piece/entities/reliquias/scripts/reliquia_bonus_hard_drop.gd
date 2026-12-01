
# "ao usar o hard drop, cada quadradinho da peça posicionada guarda pontos a mais por cada
# casa que a peça desceu. Os pontos só são recebidos quando o quadradinho pontuar"
class_name ReliquiaBonusHardDrop
extends Reliquia

## pontos guardados em CADA um dos 4 quadradinhos, por casa descida. Aceita fração (0.4 =
## 2 pontos a cada 5 casas); o total do quadradinho é arredondado. Um valor por nível
@export var pontos_por_casa_por_nivel: Array[float] = [0.4, 0.6, 0.8]

func ao_travar_peca(travamento: TravamentoDePeca) -> void:
	if travamento.casas_hard_drop <= 0:
		return
	
	var pontos_por_casa: float = escolher_por_nivel(pontos_por_casa_por_nivel)
	var pontos_por_bloco: int = roundi(pontos_por_casa * travamento.casas_hard_drop)
	if pontos_por_bloco <= 0:
		return
	travamento.adicionar_pontos_por_bloco(pontos_por_bloco)
