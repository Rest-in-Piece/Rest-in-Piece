# Saldo de UMA colocação no tabuleiro, compartilhado por seus blocos. Não pertence ao
# recurso Peca, que pode voltar a ser sorteado enquanto os blocos antigos ainda existem.
class_name ReservaDePontos
extends RefCounted

var fichas_por_peca: int = 0
var saldo: int = 0
var resgatada: bool = false


func acumular() -> void:
	if not resgatada:
		saldo += maxi(fichas_por_peca, 0)


func resgatar() -> int:
	if resgatada:
		return 0
	resgatada = true
	var valor: int = saldo
	saldo = 0
	return valor
