
# dados que valem pela SESSÃO inteira (entre partidas), mesmo trocando de cena. São só dados
# estáticos: não é um nó e não precisa ser autoload (mesma ideia do ConfigPartida).

class_name EstadoDaSessao
extends RefCounted

const CAMINHO_RECORDE: String = "user://recorde_da_mostra.cfg"

## maior total de pontos de uma partida nesta sessão (ou no arquivo, se persistido)
static var recorde: int = 0
static var recorde_carregado: bool = false
## dicas contextuais que já foram mostradas (id -> true)
static var dicas_vistas: Dictionary = {}


static func carregar_recorde() -> void:
	if recorde_carregado:
		return
	recorde_carregado = true
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_RECORDE) == OK:
		recorde = maxi(int(arquivo.get_value("recorde", "pontos", 0)), 0)


static func salvar_recorde() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("recorde", "pontos", recorde)
	var erro: Error = arquivo.save(CAMINHO_RECORDE)
	if erro != OK:
		push_warning("Não foi possível salvar o recorde: %s" % error_string(erro))


# devolve true se "total" superou o recorde (e o atualiza)
static func registrar_pontos(total: int) -> bool:
	if total <= recorde:
		return false
	recorde = total
	return true
