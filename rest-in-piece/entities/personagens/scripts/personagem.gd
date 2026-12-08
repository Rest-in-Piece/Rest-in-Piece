# dados de um personagem jogável. Mesmo padrão da Peca: o Resource guarda os DADOS e o
# comportamento da ultimate fica em "habilidade" (HabilidadeDePersonagem).
class_name Personagem
extends Resource

# personagem escolhido na tela de seleção. Por ser "static", sobrevive à troca de cena
static var selecionado: Personagem

@export var nome: String = ""
@export var titulo: String = ""
@export_multiline var descricao: String = ""
@export var retrato: Texture2D
@export var habilidade: HabilidadeDePersonagem

var _retrato_limpo: Texture2D


# o retrato sem o halo branco das bordas (ver LimpezaDeBordas). Use este no lugar de "retrato"
func obter_retrato() -> Texture2D:
	if _retrato_limpo == null and retrato != null:
		_retrato_limpo = LimpezaDeBordas.limpar(retrato)
	return _retrato_limpo if _retrato_limpo != null else retrato
