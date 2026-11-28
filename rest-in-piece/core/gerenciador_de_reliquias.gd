
# guarda as relíquias do jogador e repassa os eventos do jogo pra elas, na ordem
# em que foram adquiridas. Não sabe nada de tabuleiro nem de HUD.

class_name GerenciadorDeReliquias
extends RefCounted

signal reliquias_alteradas

const MAX_RELIQUIAS: int = 5

var reliquias: Array[Reliquia] = []

# só vale DURANTE processar_pontuacao: pontos das linhas que já terminaram. Eles ainda não
# estão em contexto.fichas, mas já contam no acumulador mostrado ao jogador
var _soma_linhas_fechadas: float = 0.0


func adquirir(reliquia: Reliquia) -> bool:
	if reliquias.size() >= MAX_RELIQUIAS:
		return false
	
	# usa uma cópia pra que o estado da relíquia não vaze pro arquivo .tres
	reliquias.append(reliquia.duplicate() as Reliquia)
	reliquias_alteradas.emit()
	return true

func remover(reliquia: Reliquia):
	reliquias.erase(reliquia)
	reliquias_alteradas.emit()

func evoluir(reliquia: Reliquia) -> bool:
	if not reliquias.has(reliquia) or not reliquia.pode_evoluir():
		return false
	
	reliquia.nivel += 1
	reliquias_alteradas.emit()
	return true

func limpar():
	reliquias.clear()
	reliquias_alteradas.emit()


func aplicar_regras(regras: RegrasJogo):
	for reliquia in reliquias:
		reliquia.modificar_regras(regras)

func aplicar_pecas_do_saco(pecas: Array[Peca]):
	for reliquia in reliquias:
		reliquia.modificar_pecas_do_saco(pecas)

func processar_armazenamento(peca_armazenada: Peca):
	for reliquia in reliquias:
		reliquia.ao_armazenar_peca(peca_armazenada)


# único ponto de saída das ativações FORA da pontuação (travamento e tempo). O ícone da
# relíquia é sempre avisado; os quadradinhos afetados só vão pro AutoBus se a relíquia
# tiver algum efeito visual pra eles.
# Na PONTUAÇÃO as ativações não saem daqui: vão pro registro e o AnimadorDePontuacao as
# emite no momento certo da animação (ver RegistroDePontuacao)
func notificar_ativacao(reliquia: Reliquia, posicoes_afetadas: Array[Vector2i] = []) -> void:
	AutoBus.reliquia_ativada.emit(reliquia)
	
	if posicoes_afetadas.is_empty() or not reliquia.tem_efeitos_na_peca():
		return
	AutoBus.reliquia_afetou_blocos.emit(reliquia, posicoes_afetadas)


# efeitos visuais que as relíquias dão a uma peça (os da própria Peca são somados à parte)
func obter_efeitos_visuais(peca: Peca) -> Array[EfeitoVisual]:
	var efeitos: Array[EfeitoVisual] = []
	for reliquia in reliquias:
		efeitos = EfeitoVisual.combinar(efeitos, reliquia.obter_efeitos_visuais_para(peca))
	return efeitos


# ordem da pontuação: quadradinhos (esquerda -> direita) -> linha -> pontos da jogada -> jogada.
# Além de calcular, grava tudo em contexto.registro (a partitura da animação)
func processar_pontuacao(contexto: ContextoPontuacao):
	if contexto.registro == null:
		contexto.registro = RegistroDePontuacao.new()
	_soma_linhas_fechadas = 0.0
	
	# bônus que o jogo aplicou ANTES das relíquias (ex: bônus base de spin)
	_registrar_alteracoes(contexto, null, 0.0)
	
	for linha in contexto.linhas:
		_processar_blocos_da_linha(contexto, linha)
		_processar_linha(contexto, linha)
		_soma_linhas_fechadas += linha.pontos
		contexto.registro.registrar_fim_de_linha()
	
	contexto.somar_pontos_das_linhas()
	_soma_linhas_fechadas = 0.0
	
	for reliquia in reliquias:
		contexto.ativou_reliquia = false
		reliquia.ao_pontuar(contexto)
		
		if contexto.ativou_reliquia:
			contexto.registro.registrar_ativacao(reliquia, contexto.posicoes_peca)
		_registrar_alteracoes(contexto, reliquia, 0.0)

func processar_travamento(travamento: TravamentoDePeca):
	travamento.efeitos_visuais = obter_efeitos_visuais(travamento.peca)
	
	for reliquia in reliquias:
		travamento.ativou_reliquia = false
		reliquia.ao_travar_peca(travamento)
		
		if travamento.ativou_reliquia:
			notificar_ativacao(reliquia, travamento.posicoes_peca)

func _processar_blocos_da_linha(contexto: ContextoPontuacao, linha: LinhaPontuada):
	for bloco in linha.blocos:
		for reliquia in reliquias:
			_executar_hook_do_bloco(reliquia, contexto, linha, bloco)
		
		var estava_zerada: bool = linha.zerada
		var pontos_antes: float = linha.pontos
		linha.acumular_bloco(bloco)
		
		# o quadradinho só vira "bolinha" na animação se ele de fato pontuou
		if not estava_zerada:
			var base: float = contexto.fichas + _soma_linhas_fechadas
			contexto.registro.registrar_bloco(bloco, base + pontos_antes + bloco.pontos, base + linha.pontos)

# a relíquia é considerada ativa se alterou o bloco, pra não depender de ela avisar
func _executar_hook_do_bloco(reliquia: Reliquia, contexto: ContextoPontuacao, linha: LinhaPontuada, bloco: BlocoPontuado):
	var pontos_antes: int = bloco.pontos
	var multiplicador_antes: float = bloco.multiplicador
	contexto.ativou_reliquia = false
	
	reliquia.ao_pontuar_bloco(contexto, linha, bloco)
	
	var alterou_bloco: bool = bloco.pontos != pontos_antes or bloco.multiplicador != multiplicador_antes
	if alterou_bloco or contexto.ativou_reliquia:
		# o quadradinho afetado é o próprio bloco
		var posicoes: Array[Vector2i] = []
		if reliquia.tem_efeitos_na_peca():
			posicoes.append(bloco.posicao)
		contexto.registro.registrar_ativacao(reliquia, posicoes)
	
	_registrar_alteracoes(contexto, reliquia, _soma_linhas_fechadas + linha.pontos)

func _processar_linha(contexto: ContextoPontuacao, linha: LinhaPontuada):
	for reliquia in reliquias:
		var pontos_antes: float = linha.pontos
		var estava_zerada: bool = linha.zerada
		var fichas_do_contexto_antes: float = contexto.fichas
		contexto.ativou_reliquia = false
		
		reliquia.ao_pontuar_linha(contexto, linha)
		
		var alterou_linha: bool = linha.pontos != pontos_antes or linha.zerada != estava_zerada
		if alterou_linha or contexto.ativou_reliquia:
			contexto.registro.registrar_ativacao(reliquia, _posicoes_da_linha(reliquia, linha))
		
		# o que a relíquia fez nos pontos da LINHA (bônus, linha zerada...) vira um ajuste
		# de fichas. Usa as fichas do contexto de ANTES do hook: as alterações feitas pela
		# API do contexto entram logo abaixo, em ordem
		var diferenca: float = linha.pontos - pontos_antes
		if not is_zero_approx(diferenca):
			var fichas_apos: float = fichas_do_contexto_antes + _soma_linhas_fechadas + linha.pontos
			contexto.registro.registrar_ajuste_de_fichas(reliquia, diferenca, fichas_apos)
		
		_registrar_alteracoes(contexto, reliquia, _soma_linhas_fechadas + linha.pontos)

# os quadradinhos afetados por uma relíquia de linha são todos os da linha (esquerda -> direita)
func _posicoes_da_linha(reliquia: Reliquia, linha: LinhaPontuada) -> Array[Vector2i]:
	var posicoes: Array[Vector2i] = []
	if not reliquia.tem_efeitos_na_peca():
		return posicoes
	
	for bloco in linha.blocos:
		posicoes.append(bloco.posicao)
	return posicoes


# passa pro registro as alterações que o hook acabou de fazer pelo contexto. "fichas_extras"
# é o que as linhas já acumularam e ainda não está em contexto.fichas
func _registrar_alteracoes(contexto: ContextoPontuacao, reliquia: Reliquia, fichas_extras: float) -> void:
	for passo in contexto.alteracoes:
		passo.reliquia = reliquia
		passo.fichas_apos += fichas_extras
		contexto.registro.adicionar(passo)
	contexto.alteracoes.clear()


func processar_tempo(contexto: ContextoDeTempo):
	for reliquia in reliquias:
		contexto.ativou_reliquia = false
		reliquia.ao_passar_tempo(contexto)
		
		if contexto.ativou_reliquia:
			notificar_ativacao(reliquia, contexto.posicoes_peca)
