#!/usr/bin/env python3
"""Aplica as pequenas edições que a interface dinâmica faz em arquivos existentes:

  contexto_pontuacao.gd  : campos de combo/bônus + rótulo nos passos de multiplicador
  passo_de_pontuacao.gd  : campo "rotulo"
  animador_de_pontuacao.gd: a bolha do multiplicador mostra o rótulo ("TRIPLA +0.25")
  game_manager.gd        : config_interface, combo, bônus de combo/linhas, instala a interface
  interface_partida.gd   : painéis da direita e da esquerda abrem espaço pros novos elementos
  menu_inicial.gd        : fundo vivo atrás do menu
  tests/test_cofre.gd    : desliga o bônus nos testes que conferem pontuação exata (opcional)

Uso (na pasta do projeto, onde está project.godot):  python3 tools/aplicar_interface_dinamica.py
É idempotente: rodar de novo não duplica nada. Faça commit antes.
Se um trecho não for encontrado, o script avisa qual e NÃO altera aquele arquivo.
"""
import pathlib
import sys

raiz = pathlib.Path(__file__).resolve().parent.parent
falhas = 0


def editar(caminho_relativo, edicoes, opcional=False):
    """edicoes: lista de (ancora, novo_texto, marcador). A edição só roda se o marcador
    ainda não estiver no arquivo; a âncora precisa aparecer exatamente uma vez."""
    global falhas
    caminho = raiz / caminho_relativo
    if not caminho.exists():
        if not opcional:
            print("%s: arquivo não encontrado" % caminho_relativo)
            falhas += 1
        return
    texto = caminho.read_text(encoding="utf-8")
    original = texto
    for ancora, novo, marcador in edicoes:
        if marcador in texto:
            continue
        quantidade = texto.count(ancora)
        if quantidade != 1:
            print("%s: âncora encontrada %d vez(es), esperava 1:\n    %r" % (caminho_relativo, quantidade, ancora[:90]))
            falhas += 1
            return  # não grava nada parcial neste arquivo
        texto = texto.replace(ancora, novo)
    if texto != original:
        caminho.write_text(texto, encoding="utf-8")
        print("%s: ok" % caminho_relativo)
    else:
        print("%s: já aplicado" % caminho_relativo)


# ---------------------------------------------------------------- contexto_pontuacao.gd
editar("contexto_pontuacao/contexto_pontuacao.gd", [
    ("# uma jogada zerada ignora qualquer ganho posterior (como a LinhaPontuada)\nvar zerado: bool = false\n",
     "# uma jogada zerada ignora qualquer ganho posterior (como a LinhaPontuada)\nvar zerado: bool = false\n"
     "\n"
     "# combo e bônus de múltiplas linhas (preenchidos pelo GameManager; a interface só LÊ, pra\n"
     "# mostrar quanto cada um valeu). Valores em ConfigInterface\n"
     "var combo: int = 0  # peças seguidas que completaram linhas, contando esta (0 = sem combo)\n"
     "var combo_perdido: int = 0  # combo que esta jogada quebrou (0 = não quebrou nenhum)\n"
     "var bonus_linhas: float = 0.0  # multiplicador somado por completar várias linhas\n"
     "var bonus_combo: float = 0.0  # multiplicador somado pelo combo\n",
     "var bonus_combo"),
    ("func adicionar_multiplicador(valor: float):\n\tif zerado:\n\t\treturn\n\tmultiplicador += valor\n"
     "\tativou_reliquia = true\n\t_registrar_alteracao(PassoDePontuacao.Tipo.SOMAR_MULTIPLICADOR, valor)\n",
     "# \"rotulo\" aparece na bolha da animação (ex: \"COMBO ×3\"). Vazio = só o número\n"
     "func adicionar_multiplicador(valor: float, rotulo: String = \"\"):\n\tif zerado:\n\t\treturn\n\tmultiplicador += valor\n"
     "\tativou_reliquia = true\n\t_registrar_alteracao(PassoDePontuacao.Tipo.SOMAR_MULTIPLICADOR, valor, rotulo)\n",
     "valor: float, rotulo: String = \"\"):"),
    ("func _registrar_alteracao(tipo: PassoDePontuacao.Tipo, valor: float) -> void:",
     "func _registrar_alteracao(tipo: PassoDePontuacao.Tipo, valor: float, rotulo: String = \"\") -> void:",
     "valor: float, rotulo: String = \"\") -> void:"),
    ("\tpasso.multiplicador_apos = multiplicador\n\talteracoes.append(passo)",
     "\tpasso.multiplicador_apos = multiplicador\n\tpasso.rotulo = rotulo\n\talteracoes.append(passo)",
     "passo.rotulo = rotulo"),
])

# ---------------------------------------------------------------- passo_de_pontuacao.gd
editar("contexto_pontuacao/passo_de_pontuacao.gd", [
    ("var multiplicador_apos: float = 1.0",
     "var multiplicador_apos: float = 1.0\n"
     "## texto que acompanha o número na bolha (ex: \"TRIPLA\", \"COMBO ×3\"). Vazio = só o número\n"
     "var rotulo: String = \"\"",
     "var rotulo: String"),
])

# ---------------------------------------------------------------- animador_de_pontuacao.gd
editar("ui/pontuacao/animador_de_pontuacao.gd", [
    ("\t\t\t_lancar_bolha(\"+\" + _formatar_multiplicador(passo.valor), cor_multiplicador,",
     "\t\t\t_lancar_bolha(_prefixo_do_rotulo(passo) + \"+\" + _formatar_multiplicador(passo.valor), cor_multiplicador,",
     "_prefixo_do_rotulo(passo) +"),
    ("# acumulador e multiplicador se aproximam, colidem e viram o produto\n",
     "# \"TRIPLA \", \"COMBO ×3 \"... (vazio quando o passo não tem rótulo)\n"
     "func _prefixo_do_rotulo(passo: PassoDePontuacao) -> String:\n"
     "\treturn \"\" if passo.rotulo.is_empty() else passo.rotulo + \" \"\n"
     "\n\n"
     "# acumulador e multiplicador se aproximam, colidem e viram o produto\n",
     "func _prefixo_do_rotulo"),
])

# ---------------------------------------------------------------- game_manager.gd
BLOCO_FUNCOES = '''# ---------- interface dinâmica e bônus de combo ----------

# arquivo de configuração: o exportado, ou o padrão (ui/dinamica/config_interface_padrao.tres)
func obter_config_interface() -> ConfigInterface:
	if config_interface == null:
		config_interface = ConfigInterface.carregar_padrao()
	return config_interface


# efeitos visuais de uma peça vindos de fora dela: os das relíquias + o efeito base de todo
# travamento (poeira), se ligado na config. É o que a CamadaDeEfeitosVisuais consulta
func _obter_efeitos_visuais_da_peca(peca: Peca) -> Array[EfeitoVisual]:
	var efeitos: Array[EfeitoVisual] = gerenciador_reliquias.obter_efeitos_visuais(peca)
	var base: EfeitoVisual = obter_config_interface().obter_efeito_visual_base()
	if base == null:
		return efeitos
	var extras: Array[EfeitoVisual] = [base]
	return EfeitoVisual.combinar(efeitos, extras)


# combo e múltiplas linhas somam um pouco de multiplicador (valores em ConfigInterface).
# Aplicado ANTES das relíquias, como o bônus base de spin, pra elas poderem ampliá-lo.
# "combo_atual" conta as peças seguidas que completaram linhas. Uma peça que não completa
# linhas zera o combo, exceto as que não gastam o limite de peças (bomba)
func _aplicar_bonus_de_combo_e_linhas(contexto: ContextoPontuacao, peca: Peca) -> void:
	var linhas: int = contexto.linhas_destruidas
	if linhas > 0:
		combo_atual += 1
	elif peca.consome_limite_de_pecas():
		contexto.combo_perdido = combo_atual
		combo_atual = 0
	contexto.combo = combo_atual
	if linhas <= 0:
		return
	
	var configuracao: ConfigInterface = obter_config_interface()
	var bonus_linhas: float = configuracao.obter_bonus_por_linhas(linhas)
	if bonus_linhas > 0.0:
		contexto.bonus_linhas = bonus_linhas
		contexto.adicionar_multiplicador(bonus_linhas, ConfigInterface.nome_das_linhas(linhas))
	
	var bonus_combo: float = configuracao.obter_bonus_por_combo(combo_atual)
	if bonus_combo > 0.0:
		contexto.bonus_combo = bonus_combo
		contexto.adicionar_multiplicador(bonus_combo, "COMBO ×%d" % combo_atual)


'''

editar("core/game_manager.gd", [
    ('@export_category("Animação de pontuação")',
     '@export_category("Interface dinâmica")\n'
     '## efeitos visuais da interface e bônus de combo/múltiplas linhas, com chaves pra desligar cada um.\n'
     '## Vazio = usa ui/dinamica/config_interface_padrao.tres\n'
     '@export var config_interface: ConfigInterface\n'
     '\n'
     '@export_category("Animação de pontuação")',
     "var config_interface: ConfigInterface"),
    ("# Reservas que existiam antes da colocação atual e suas posições para a animação.",
     "# peças seguidas que completaram linhas (zera na fase nova e quando uma peça não completa nenhuma)\n"
     "var combo_atual: int = 0\n"
     "# Reservas que existiam antes da colocação atual e suas posições para a animação.",
     "var combo_atual"),
    ("\tCamadaDeEfeitosVisuais.instalar(tabuleiro, gerenciador_reliquias.obter_efeitos_visuais)\n",
     "\tCamadaDeEfeitosVisuais.instalar(tabuleiro, _obter_efeitos_visuais_da_peca)\n"
     "\tInterfaceDinamica.instalar(self)\n",
     "InterfaceDinamica.instalar(self)"),
    ('\ttipo_spin_pendente = ""\n\tpeca_armazenada = null',
     '\ttipo_spin_pendente = ""\n\tcombo_atual = 0\n\tpeca_armazenada = null',
     "\tcombo_atual = 0\n\tpeca_armazenada = null"),
    ("\t_aplicar_bonus_base_de_spin(contexto)\n\t_resgatar_reservas_eliminadas(contexto)",
     "\t_aplicar_bonus_base_de_spin(contexto)\n\t_aplicar_bonus_de_combo_e_linhas(contexto, peca)\n\t_resgatar_reservas_eliminadas(contexto)",
     "_aplicar_bonus_de_combo_e_linhas(contexto, peca)"),
    ("# todo spin concede um bônus base, com ou sem relíquias e com ou sem linhas destruídas.",
     BLOCO_FUNCOES + "# todo spin concede um bônus base, com ou sem relíquias e com ou sem linhas destruídas.",
     "func obter_config_interface"),
])

# ---------------------------------------------------------------- interface_partida.gd
editar("ui/interface_partida.gd", [
    ("const ESPACO: float = 32.0\n",
     "const ESPACO: float = 32.0\n"
     "# onde começam o painel de informação da relíquia e os avisos, abaixo do painel de bônus\n"
     "const Y_PAINEL_INFERIOR_ESQUERDO: float = 492.0\n",
     "Y_PAINEL_INFERIOR_ESQUERDO"),
    ('\t_definir_rect("Panel", direito, Vector2(LARGURA_PAINEL, 256))',
     '\t_definir_rect("Panel", direito, Vector2(LARGURA_PAINEL, 280))',
     'Vector2(LARGURA_PAINEL, 280)'),
    ('\t_definir_rect("PainelReserva", direito + Vector2(0, 272), Vector2(LARGURA_PAINEL, 176))',
     '\t_definir_rect("PainelReserva", direito + Vector2(0, 296), Vector2(LARGURA_PAINEL, 176))',
     'direito + Vector2(0, 296)'),
    ("\ttooltip.position = esquerdo + Vector2(0, 412)",
     "\ttooltip.position = esquerdo + Vector2(0, Y_PAINEL_INFERIOR_ESQUERDO)",
     "Vector2(0, Y_PAINEL_INFERIOR_ESQUERDO)"),
    ("esquerdo + Vector2(-LARGURA_PAINEL - ESPACO, 412))",
     "esquerdo + Vector2(-LARGURA_PAINEL - ESPACO, Y_PAINEL_INFERIOR_ESQUERDO))",
     "ESPACO, Y_PAINEL_INFERIOR_ESQUERDO"),
])

# ---------------------------------------------------------------- menu_inicial.gd
editar("ui/menu_inicial.gd", [
    ("func _ready() -> void:\n\ttela_controles.fechou.connect(_quando_controles_fechados)",
     "func _ready() -> void:\n\tFundoVivo.instalar_no_menu(self)\n\ttela_controles.fechou.connect(_quando_controles_fechados)",
     "FundoVivo.instalar_no_menu"),
])

# ---------------------------------------------------------------- tests/test_cofre.gd
editar("tests/test_cofre.gd", [
    ("\tjogo.pausar_tempo_ao_pontuar = false\n\troot.add_child(jogo)",
     "\tjogo.pausar_tempo_ao_pontuar = false\n"
     "\t# o teste confere pontuação exata: sem o bônus de combo e de linhas\n"
     "\tjogo.config_interface = ConfigInterface.new()\n"
     "\tjogo.config_interface.bonus_combo_ativo = false\n"
     "\tjogo.config_interface.bonus_linhas_ativo = false\n"
     "\troot.add_child(jogo)",
     "jogo.config_interface = ConfigInterface.new()"),
], opcional=True)

if falhas:
    print("\n%d edição(ões) pendente(s): edite à mão conforme docs/interface_dinamica.txt" % falhas)
    sys.exit(1)
print("\ntudo aplicado")
