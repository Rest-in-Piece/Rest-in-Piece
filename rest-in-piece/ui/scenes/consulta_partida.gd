extends PanelContainer

const AGRUPAMENTO_RELIQUIAS = preload("res://ui/reliquias/agrupamento_reliquias.gd")

@onready var titulo_reliquias: Label = %TituloReliquias
@onready var titulo_pecas: Label = %TituloPecas
@onready var lista_reliquias: VBoxContainer = %ListaReliquias
@onready var lista_pecas: VBoxContainer = %ListaPecas
@onready var rolagem_reliquias: ScrollContainer = %RolagemReliquias
@onready var rolagem_pecas: ScrollContainer = %RolagemPecas


# Recebe somente o inventário da partida. Consultar os cartões não altera os recursos.
func atualizar(reliquias: Array[Reliquia], pecas: Array[Peca], tile_set: TileSet) -> void:
	_limpar(lista_reliquias)
	_limpar(lista_pecas)
	rolagem_reliquias.scroll_vertical = 0
	rolagem_pecas.scroll_vertical = 0

	var total_reliquias: int = 0
	for grupo in AGRUPAMENTO_RELIQUIAS.agrupar(reliquias):
		var reliquia: Reliquia = grupo["reliquia"]
		var quantidade: int = grupo["quantidade"]
		total_reliquias += quantidade
		var cartao: PanelContainer = _criar_cartao(reliquia.nome,
				AGRUPAMENTO_RELIQUIAS.descrever_niveis(grupo["reliquias"]),
				reliquia.descricao, reliquia.textura, Color.WHITE, quantidade)
		lista_reliquias.add_child(cartao)
	titulo_reliquias.text = "RELÍQUIAS (%d)" % total_reliquias
	if lista_reliquias.get_child_count() == 0:
		lista_reliquias.add_child(_texto_vazio("Você ainda não adquiriu relíquias nesta partida."))

	var grupos: Dictionary = {}
	for peca in pecas:
		if peca == null or not _eh_especial(peca):
			continue
		var nome_tipo: String = peca.nome_do_tipo_especial if not peca.nome_do_tipo_especial.is_empty() else peca.nome
		var chave: String = nome_tipo + "\n" + peca.descricao
		if not grupos.has(chave):
			grupos[chave] = {"peca": peca, "nome": nome_tipo, "quantidade": 0, "formatos": []}
		var grupo: Dictionary = grupos[chave]
		grupo["quantidade"] += 1
		if peca.tipo_peca != "BOMBA" and not grupo["formatos"].has(peca.tipo_peca):
			grupo["formatos"].append(peca.tipo_peca)

	var chaves: Array = grupos.keys()
	chaves.sort()
	for chave in chaves:
		var grupo: Dictionary = grupos[chave]
		var peca: Peca = grupo["peca"]
		var quantidade: int = grupo["quantidade"]
		var detalhe: String = "%d %s na bolsa" % [quantidade, "peça" if quantidade == 1 else "peças"]
		var formatos: Array = grupo["formatos"]
		formatos.sort()
		if not formatos.is_empty():
			detalhe += " · " + ", ".join(formatos)
		var textura: Texture2D = null
		if tile_set != null and tile_set.has_source(peca.id_fonte_tiles):
			textura = TexturaDePeca.criar(peca, tile_set)
		lista_pecas.add_child(_criar_cartao(grupo["nome"], detalhe,
				_descricao_da_peca(peca), textura, peca.obter_cor_visual()))
	titulo_pecas.text = "PEÇAS ESPECIAIS (%d)" % grupos.size()
	if grupos.is_empty():
		lista_pecas.add_child(_texto_vazio("Sua bolsa ainda não contém peças especiais."))


func _eh_especial(peca: Peca) -> bool:
	return not peca.nome_do_tipo_especial.is_empty() or not peca.efeitos.is_empty() \
			or peca.fichas_guardadas_por_peca > 0 or peca.tipo_peca == "BOMBA"


func _descricao_da_peca(peca: Peca) -> String:
	var descricao: String = peca.descricao
	if descricao.is_empty():
		for efeito in peca.efeitos:
			if efeito != null and not efeito.descricao.is_empty():
				if not descricao.is_empty():
					descricao += "\n"
				descricao += efeito.descricao
	# Os recursos antigos citam F literalmente; a consulta respeita o remapeamento.
	if peca.nome_do_tipo_especial == "Fantasma":
		var teclas: PackedStringArray = []
		for codigo in Configuracoes.obter_teclas("materializar_fantasma"):
			teclas.append(OS.get_keycode_string(codigo))
		descricao = descricao.replace('"F"', '"%s"' % " ou ".join(teclas))
	return descricao


func _criar_cartao(titulo: String, detalhe: String, descricao: String,
		textura: Texture2D, cor: Color = Color.WHITE, quantidade: int = 1) -> PanelContainer:
	var cartao := PanelContainer.new()
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("002f3d")
	estilo.border_color = Color("66324c")
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 18.0
	estilo.content_margin_right = 18.0
	estilo.content_margin_top = 18.0
	estilo.content_margin_bottom = 18.0
	cartao.add_theme_stylebox_override("panel", estilo)
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	cartao.add_child(conteudo)
	var cabecalho := HBoxContainer.new()
	conteudo.add_child(cabecalho)
	if textura != null:
		var imagem := TextureRect.new()
		imagem.custom_minimum_size = Vector2(72, 64)
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		imagem.texture = textura
		imagem.modulate = cor
		cabecalho.add_child(imagem)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.add_theme_constant_override("separation", 4)
	cabecalho.add_child(textos)
	textos.add_child(_rotulo(titulo, &"TituloClaro", 28))
	textos.add_child(_rotulo(detalhe, &"Secundario", 20))
	if quantidade > 1:
		var marcador := PanelContainer.new()
		marcador.name = "MarcadorQuantidade"
		marcador.custom_minimum_size = Vector2(38, 28)
		marcador.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		marcador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color("cc2649")
		fundo.set_corner_radius_all(4)
		marcador.add_theme_stylebox_override("panel", fundo)
		var contador: Label = _rotulo("%dx" % quantidade, &"SecundarioPixel", 22)
		contador.name = "Quantidade"
		contador.autowrap_mode = TextServer.AUTOWRAP_OFF
		contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		contador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contador.add_theme_color_override("font_color", Color("fafafc"))
		marcador.add_child(contador)
		cabecalho.add_child(marcador)
	conteudo.add_child(_rotulo(descricao if not descricao.is_empty() else "Sem descrição disponível.", &"Claro", 24))
	return cartao


func _rotulo(texto: String, variacao: StringName, tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = variacao
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rotulo


func _texto_vazio(texto: String) -> Label:
	return _rotulo(texto, &"Secundario", 24)


func _limpar(lista: VBoxContainer) -> void:
	for filho in lista.get_children():
		lista.remove_child(filho)
		filho.queue_free()
