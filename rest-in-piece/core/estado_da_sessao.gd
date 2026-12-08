
# dados que valem pela SESSÃO inteira (entre partidas), mesmo trocando de cena. São só dados
# estáticos: não é um nó e não precisa ser autoload (mesma ideia do ConfigPartida).
#
# RECORDES: ranking (top MAX_RECORDES) com 3 caracteres de identificação, fase alcançada e
# pontuação total da partida. Fica em user://recordes.cfg (apague o arquivo pra zerar).

class_name EstadoDaSessao
extends RefCounted

const CAMINHO_RECORDES: String = "user://recordes.cfg"
const MAX_RECORDES: int = 5
const TAMANHO_INICIAIS: int = 3

## cada item: {"iniciais": String, "fase": int, "pontos": int, "infinito": bool}, do maior pro menor
static var recordes: Array[Dictionary] = []
static var recordes_carregados: bool = false
## dicas contextuais que já foram mostradas (id -> true)
static var dicas_vistas: Dictionary = {}


static func carregar_recordes() -> void:
	if recordes_carregados:
		return
	recordes_carregados = true
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_RECORDES) != OK:
		return
	var lista: Variant = arquivo.get_value("recordes", "lista", [])
	if not lista is Array:
		return
	for item in lista:
		if item is Dictionary and item.has_all(["iniciais", "fase", "pontos"]):
			recordes.append({
				"iniciais": normalizar_iniciais(str(item["iniciais"])),
				"fase": int(item["fase"]),
				"pontos": int(item["pontos"]),
				"infinito": bool(item.get("infinito", false)),
			})
	recordes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pontos"] > b["pontos"])
	if recordes.size() > MAX_RECORDES:
		recordes.resize(MAX_RECORDES)


static func salvar_recordes() -> void:
	var lista: Array = []
	lista.assign(recordes)
	var arquivo := ConfigFile.new()
	arquivo.set_value("recordes", "lista", lista)
	var erro: Error = arquivo.save(CAMINHO_RECORDES)
	if erro != OK:
		push_warning("Não foi possível salvar os recordes: %s" % error_string(erro))


# true se "pontos" entraria no ranking
static func entra_no_ranking(pontos: int) -> bool:
	carregar_recordes()
	if pontos <= 0:
		return false
	if recordes.size() < MAX_RECORDES:
		return true
	return pontos > int(recordes[-1]["pontos"])


# posição (1 = primeiro) que "pontos" ocuparia. Empates ficam atrás de quem chegou antes
static func posicao_para(pontos: int) -> int:
	carregar_recordes()
	var posicao: int = 1
	for entrada in recordes:
		if pontos > int(entrada["pontos"]):
			break
		posicao += 1
	return posicao


# guarda o recorde e devolve a posição (0 se ficou fora do ranking)
static func registrar_recorde(iniciais: String, fase: int, pontos: int, infinito: bool) -> int:
	carregar_recordes()
	var posicao: int = posicao_para(pontos)
	recordes.insert(posicao - 1, {
		"iniciais": normalizar_iniciais(iniciais),
		"fase": fase,
		"pontos": pontos,
		"infinito": infinito,
	})
	if recordes.size() > MAX_RECORDES:
		recordes.resize(MAX_RECORDES)
	salvar_recordes()
	return posicao if posicao <= MAX_RECORDES else 0


# só letras A-Z e números, em maiúsculas, no máximo TAMANHO_INICIAIS
static func filtrar_iniciais(texto: String) -> String:
	var resultado: String = ""
	for letra in texto.to_upper():
		var codigo: int = letra.unicode_at(0)
		if (codigo >= 65 and codigo <= 90) or (codigo >= 48 and codigo <= 57):
			resultado += letra
	return resultado.substr(0, TAMANHO_INICIAIS)


# igual ao filtro, mas completa com "_" até ter exatamente 3 caracteres
static func normalizar_iniciais(texto: String) -> String:
	var base: String = filtrar_iniciais(texto)
	while base.length() < TAMANHO_INICIAIS:
		base += "_"
	return base
