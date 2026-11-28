
# um efeito sonoro com UMA ÚNICA voz: se o som ainda está tocando, um novo pedido é ignorado
# (nunca sobrepõe, então o áudio não estoura). Cada vez que toca, o tom e o volume variam um
# pouco pra não ficar repetitivo.

class_name SomUnico
extends AudioStreamPlayer

## variação aleatória do pitch (0.06 = entre -6% e +6%)
var variacao_de_tom: float = 0.06
## variação aleatória do volume, em dB
var variacao_de_volume_db: float = 1.5
## volume base, em dB
var volume_base_db: float = 0.0


# "deslocamento_de_tom" soma ao pitch (usado pra o som ficar mais agudo conforme a intensidade
# da animação sobe). Devolve false se não tocou (sem som configurado ou voz ocupada)
func tocar_com_variacao(deslocamento_de_tom: float = 0.0) -> bool:
	if stream == null or playing:
		return false
	
	pitch_scale = maxf(0.1, 1.0 + deslocamento_de_tom + randf_range(-variacao_de_tom, variacao_de_tom))
	volume_db = volume_base_db + randf_range(-variacao_de_volume_db, variacao_de_volume_db)
	play()
	return true
