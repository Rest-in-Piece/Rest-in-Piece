
# guarda a escolha feita no menu inicial até a cena de jogo carregar. São só dados estáticos:
# não é um nó e não precisa ser autoload.

class_name ConfigPartida
extends RefCounted

enum Modo { PADRAO, INFINITO }

static var modo: Modo = Modo.PADRAO
