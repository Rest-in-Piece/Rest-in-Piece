# barra simples feita só por código (trilho + preenchimento arredondados). Usada na meta, nas
# peças restantes e na recarga da ultimate. É fina de propósito, pra não fazer os painéis crescerem
class_name EstiloBarra
extends RefCounted

const ALTURA: float = 10.0
const RAIO: int = 4
const COR_TRILHO: Color = Color(0.2, 0.219608, 0.305882, 0.3)
const COR_PREENCHIMENTO: Color = Color(0.42, 0.58, 0.4)


static func criar(cor: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(RAIO)
	return estilo
