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
