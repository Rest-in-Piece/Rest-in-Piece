
# godot --headless --path . --script res://tests/test_modo_infinito.gd
# Confere que as curvas padrão do modo Infinito nunca saem dos limites configurados.
extends SceneTree


func _init() -> void:
	var config := ConfigModoInfinito.new()
	var falhas: int = 0
	var meta_anterior: int = 0
	
	# 300 fases cobre o piso/teto de todos os parâmetros; a 10000ª testa o limite técnico
	var numeros: Array[int] = []
	for n in range(1, 301):
		numeros.append(n)
	numeros.append(10000)
	
	for numero in numeros:
		var fase: Fase = config.gerar_fase(numero)
		
		if fase.meta < meta_anterior:
			falhas += _falhar("fase %d: a meta diminuiu (%d < %d)" % [numero, fase.meta, meta_anterior])
		meta_anterior = fase.meta
		
		if fase.meta <= 0:
			falhas += _falhar("fase %d: meta inválida (%d)" % [numero, fase.meta])
		if fase.pecas_maximas < config.pecas_minimas or fase.pecas_maximas > config.pecas_iniciais:
			falhas += _falhar("fase %d: limite de peças fora da faixa (%d)" % [numero, fase.pecas_maximas])
		if fase.velocidade_inicial > config.velocidade_maxima:
			falhas += _falhar("fase %d: velocidade acima do teto (%f)" % [numero, fase.velocidade_inicial])
		if fase.aceleracao > config.aceleracao_maxima:
			falhas += _falhar("fase %d: aceleração acima do teto (%f)" % [numero, fase.aceleracao])
		if fase.total_etapas_fixacao < config.total_etapas_fixacao_minimo:
			falhas += _falhar("fase %d: fixação abaixo do mínimo (%f)" % [numero, fase.total_etapas_fixacao])
		if fase.max_resets_fixacao < config.max_resets_fixacao_minimo:
			falhas += _falhar("fase %d: resets abaixo do mínimo (%d)" % [numero, fase.max_resets_fixacao])
	
	if config.gerar_fase(1).meta != config.meta_inicial:
		falhas += _falhar("a fase 1 deveria usar a meta inicial")
	
	print(config.gerar_previa(20))
	print("test_modo_infinito: %s" % ("OK" if falhas == 0 else "%d falha(s)" % falhas))
	quit(1 if falhas > 0 else 0)


func _falhar(mensagem: String) -> int:
	push_error(mensagem)
	return 1
