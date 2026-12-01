#!/usr/bin/env python3
"""Aplica as duas edições pequenas que o balanceamento faz em arquivos grandes:

  1. core/game_manager.gd : peças que não consomem limite (bomba) não contam em pecas_posicionadas
  2. core/tetris.tscn     : o GameManager passa a listar as 18 fases do modo Padrão

Uso (na pasta do projeto, onde está project.godot):  python3 tools/aplicar_balanceamento.py
É idempotente: rodar de novo não duplica nada. Faça commit antes.
"""
import re, sys, pathlib

raiz = pathlib.Path(__file__).resolve().parent.parent
FASES_UID = {5: "cngb4ir7f6hfw", 6: "bhlprohd3eylm", 7: "6bydw7lnxoqk", 8: "b4a0vh6pnv06d"}


def editar_game_manager() -> None:
    caminho = raiz / "core" / "game_manager.gd"
    texto = caminho.read_text(encoding="utf-8")
    if "consome_limite_de_pecas" in texto:
        print("game_manager.gd: já aplicado")
        return
    antigo = "\tpecas_posicionadas += 1\n"
    if texto.count(antigo) != 1:
        sys.exit("game_manager.gd: não achei 'pecas_posicionadas += 1' exatamente uma vez; edite à mão")
    novo = ("\t# a bomba não completa linhas e não gasta uma das peças do limite\n"
            "\tif peca.consome_limite_de_pecas():\n"
            "\t\tpecas_posicionadas += 1\n")
    caminho.write_text(texto.replace(antigo, novo), encoding="utf-8")
    print("game_manager.gd: ok")


def editar_cena() -> None:
    caminho = raiz / "core" / "tetris.tscn"
    texto = caminho.read_text(encoding="utf-8")
    if 'id="fase_18"' in texto:
        print("tetris.tscn: já aplicado")
        return
    padrao = re.compile(r'^fases = Array\[ExtResource\("([^"]+)"\)\]\(\[(.*?)\]\)$', re.M)
    achado = padrao.search(texto)
    if not achado:
        sys.exit("tetris.tscn: não achei a linha 'fases = Array[...]'; arraste fase_1..fase_18 no inspetor")
    script_id, itens = achado.group(1), achado.group(2)
    ids_existentes = re.findall(r'ExtResource\("([^"]+)"\)', itens)
    if len(ids_existentes) != 4:
        sys.exit("tetris.tscn: esperava 4 fases na lista, achei %d; arraste fase_1..fase_18 no inspetor" % len(ids_existentes))
    novas_ext, novos_ids = [], []
    for n in range(5, 19):
        uid = ' uid="uid://%s"' % FASES_UID[n] if n in FASES_UID else ""
        novas_ext.append('[ext_resource type="Resource"%s path="res://levels/fase_%d.tres" id="fase_%d"]' % (uid, n, n))
        novos_ids.append('ExtResource("fase_%d")' % n)
    nova_linha = 'fases = Array[ExtResource("%s")]([%s])' % (
        script_id, ", ".join(['ExtResource("%s")' % i for i in ids_existentes] + novos_ids))
    texto = texto.replace(achado.group(0), nova_linha)
    # as novas ext_resource entram logo depois da última ext_resource existente
    ultimas = list(re.finditer(r'^\[ext_resource [^\n]*\]$', texto, re.M))
    fim = ultimas[-1].end()
    texto = texto[:fim] + "\n" + "\n".join(novas_ext) + texto[fim:]
    caminho.write_text(texto, encoding="utf-8")
    print("tetris.tscn: ok (18 fases)")


editar_game_manager()
editar_cena()
