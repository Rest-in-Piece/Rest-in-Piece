
@tool
# card de um tipo de relíquia equipada, com a quantidade de cópias.
# Quem mostra nome e descrição é o HUD. É @tool pra aparecer na prévia do editor.

class_name ReliquiaSlot
extends PanelContainer

signal hover_iniciado(reliquia: Reliquia)
signal hover_encerrado

## AQUI TESTE: usa o asset ItemSlotSquare_normal no card. Para REVERTER, mude para false
const USAR_ESTILO_DE_TESTE: bool = false
const ESTILO_DE_TESTE: StyleBox = preload("res://ui/themes/estilos/slot_reliquia_teste.tres")

@onready var textura_rect: TextureRect = %Textura
@onready var marcador_quantidade: PanelContainer = %MarcadorQuantidade
@onready var label_quantidade: Label = %Quantidade

var reliquia: Reliquia
var reliquias: Array[Reliquia] = []
var _tween_ativacao: Tween


func _ready() -> void:
	if USAR_ESTILO_DE_TESTE:
		add_theme_stylebox_override("panel", ESTILO_DE_TESTE)
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	
	# o AutoBus não existe no editor, e a prévia só precisa do visual
	if not Engine.is_editor_hint():
		AutoBus.reliquia_ativada.connect(_on_reliquia_ativada)


func configurar(nova_reliquia: Reliquia) -> void:
	configurar_grupo([nova_reliquia])


func configurar_grupo(copias: Array[Reliquia]) -> void:
	reliquias.assign(copias)
	reliquia = reliquias[0]
	textura_rect.texture = reliquia.textura
	label_quantidade.text = "%dx" % reliquias.size()
	marcador_quantidade.visible = reliquias.size() > 1


func _on_mouse_entered() -> void:
	if reliquia != null:
		hover_iniciado.emit(reliquia)


func _on_mouse_exited() -> void:
	hover_encerrado.emit()


# Qualquer instância do grupo pode ativar o mesmo ícone.
func _on_reliquia_ativada(reliquia_ativada: Reliquia) -> void:
	if not reliquias.has(reliquia_ativada):
		return
	
	# efeitos de card configurados na relíquia (RELIQUIA_*). Os PECA_* são do tabuleiro
	var tocou_efeito_de_card: bool = false
	for efeito in reliquia_ativada.efeitos_de_ativacao:
		if not Reliquia.efeito_eh_da_peca(efeito):
			EfeitosNaReliquia.tocar(self, efeito)
			tocou_efeito_de_card = true
	# o pop de escala brigaria com o Flip/Pulo, então só roda quando não há efeito de card
	if tocou_efeito_de_card:
		return
	
	if _tween_ativacao != null and _tween_ativacao.is_valid():
		_tween_ativacao.kill()
	
	pivot_offset = size / 2.0
	scale = Vector2(1.12, 1.12)
	_tween_ativacao = create_tween()
	_tween_ativacao.tween_property(self, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
