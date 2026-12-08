# remove o "halo" branco de retratos com transparência. Imagens exportadas com fundo branco
# deixam pixels semitransparentes (alfa entre 1 e 254) com a cor branca nas bordas; ao serem
# desenhados sobre um fundo escuro, aparecem como contorno claro.
#
# Aqui: alfa abaixo do limiar vira totalmente transparente; o resto vira opaco e, se era
# semitransparente, toma a cor média dos vizinhos totalmente opacos. O resultado fica em cache.
class_name LimpezaDeBordas
extends RefCounted

## abaixo deste alfa (0-255) o pixel some; acima, vira opaco
const LIMIAR_ALFA: int = 128

static var _cache: Dictionary = {}


static func limpar(textura: Texture2D) -> Texture2D:
	if textura == null:
		return null
	if _cache.has(textura):
		return _cache[textura]
	
	var imagem: Image = textura.get_image()
	if imagem == null or imagem.is_empty():
		return textura
	if imagem.is_compressed():
		imagem.decompress()
	imagem.convert(Image.FORMAT_RGBA8)
	
	var largura: int = imagem.get_width()
	var altura: int = imagem.get_height()
	var original: PackedByteArray = imagem.get_data()
	var dados: PackedByteArray = original.duplicate()
	
	for y in range(altura):
		for x in range(largura):
			var i: int = (y * largura + x) * 4
			var alfa: int = original[i + 3]
			if alfa == 255:
				continue
			if alfa < LIMIAR_ALFA:
				dados[i] = 0
				dados[i + 1] = 0
				dados[i + 2] = 0
				dados[i + 3] = 0
				continue
			
			var soma_r: int = 0
			var soma_g: int = 0
			var soma_b: int = 0
			var vizinhos: int = 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var vx: int = x + dx
					var vy: int = y + dy
					if vx < 0 or vy < 0 or vx >= largura or vy >= altura:
						continue
					var j: int = (vy * largura + vx) * 4
					if original[j + 3] == 255:
						soma_r += original[j]
						soma_g += original[j + 1]
						soma_b += original[j + 2]
						vizinhos += 1
			if vizinhos > 0:
				dados[i] = soma_r / vizinhos
				dados[i + 1] = soma_g / vizinhos
				dados[i + 2] = soma_b / vizinhos
			dados[i + 3] = 255
	
	var limpa := ImageTexture.create_from_image(Image.create_from_data(largura, altura, false, Image.FORMAT_RGBA8, dados))
	_cache[textura] = limpa
	return limpa
