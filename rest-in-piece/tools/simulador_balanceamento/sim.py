#!/usr/bin/env python3
"""Simulador de balanceamento do Rest in Piece.
Replica as regras de tetris.gd / game_manager.gd / gerenciador_de_reliquias.gd:
 - tabuleiro 10x20, saco de peças sem reposição, estabilização (areia -> linhas -> vidro)
 - pontuação: bloco (pontos, depois x multiplicador do bloco), linhas, relíquias, spin base
 - jogador = IA heurística (El-Tetris) com ruído (softmax) para modelar habilidade
"""
import random, math

COLS, ROWS, SX, SY = 10, 20, 5, 2
ROT = {
 'I': [[(-2,-1),(-1,-1),(0,-1),(1,-1)],[(0,-2),(0,-1),(0,0),(0,1)],[(-2,0),(-1,0),(0,0),(1,0)],[(-1,-2),(-1,-1),(-1,0),(-1,1)]],
 'T': [[(-1,0),(0,0),(0,-1),(1,0)],[(0,-1),(0,0),(0,1),(1,0)],[(-1,0),(0,0),(1,0),(0,1)],[(0,-1),(0,0),(0,1),(-1,0)]],
 'S': [[(0,0),(-1,0),(0,-1),(1,-1)],[(0,-1),(0,0),(1,0),(1,1)],[(0,0),(1,0),(0,1),(-1,1)],[(0,0),(0,1),(-1,0),(-1,-1)]],
 'J': [[(-1,-1),(-1,0),(0,0),(1,0)],[(0,1),(0,0),(0,-1),(1,-1)],[(-1,0),(0,0),(1,0),(1,1)],[(-1,1),(0,1),(0,0),(0,-1)]],
 'L': [[(-1,0),(0,0),(1,0),(1,-1)],[(0,-1),(0,0),(0,1),(1,1)],[(-1,1),(-1,0),(0,0),(1,0)],[(-1,-1),(0,-1),(0,0),(0,1)]],
 'O': [[(-1,0),(0,0),(0,-1),(-1,-1)]],
 'Z': [[(-1,-1),(0,-1),(0,0),(1,0)],[(0,0),(0,1),(1,0),(1,-1)],[(0,0),(-1,0),(0,1),(1,1)],[(0,0),(-1,0),(-1,1),(0,-1)]],
 'B': [[(0,0)]],
}
# valores ajustáveis (o experimento troca estes dicionários)
VAL = {
 'bomb_free': 0, 'glass_mult': 1.5, 'bomb_radius': 1, 'base_pts': 10, 'sand_pts': 10, 'ghost_pts': 10,
 'spin_fichas': 50, 'spin_mult': 1.0,
 'hard_drop': 1.0, 'buff_hold': 5, 'camaleao': 5, 'combo': 0.25, 'altura': 0.05,
 'mult_spin': 1.0, 'pecas_max_linhas': 4, 'pontos_spin': 50,
 'torre_zeradas': 3, 'torre_altura': 8, 'torre_mult': 2.0,
}
POOL = ['hard_drop','buff_hold','camaleao','combo','altura','mult_spin','pecas_max','pontos_spin','torre']
SETS = ['S','G','F','B']   # areia, vidro, fantasma, bomba

class Piece:
    __slots__ = ('shape','kind','extra','mult')
    def __init__(s, shape, kind='N', mult=1.0):
        s.shape, s.kind, s.extra, s.mult = shape, kind, 0, mult
    def copy(s):
        p = Piece(s.shape, s.kind, s.mult); p.extra = s.extra; return p

def initial_bag():
    b = [Piece(s) for s in 'IJLOSTZ']
    b += [Piece(s,'S') for s in 'JLOSTZ']
    b += [Piece(s,'G',VAL['glass_mult']) for s in 'IJL']
    return b

def basic_bag():
    return [Piece(s) for s in 'IJLOSTZ']

def make_set(kind, rng):
    if kind == 'B':
        return [Piece('B','B') for _ in range(3)]
    shapes = rng.sample('IJLOSTZ', 3)
    return [Piece(s, kind, VAL['glass_mult'] if kind=='G' else 1.0) for s in shapes]

# ---------------- relíquias ----------------
class Relic:
    def __init__(s, name):
        s.name = name; s.combo = 0; s.holds = 0; s.acc = 0
    # hooks (commit=False nas prévias da IA)
    def on_lock(s, trav): pass
    def on_line(s, ctx, ln):
        n = s.name
        if n == 'altura':
            if not ln.zero: ctx.mult += VAL['altura'] * ln.h
        elif n == 'torre':
            if ln.zero: return
            if ln.h <= VAL['torre_zeradas']:
                ln.pts = 0.0; ln.zero = True; return
            if ln.h >= VAL['torre_altura']: ctx.mult += VAL['torre_mult']
    def on_move(s, ctx, commit):
        n = s.name
        if n == 'combo':
            if ctx.lines_done == 0:
                if commit: s.combo = 0
                return
            ctx.mult += VAL['combo'] * s.combo
            if commit: s.combo += 1
        elif n == 'mult_spin':
            if ctx.spin: ctx.mult += VAL['mult_spin']
        elif n == 'pontos_spin':
            if ctx.spin: ctx.fichas += VAL['pontos_spin']
        elif n == 'pecas_max':
            if ctx.lines_done == 0: return
            acc = s.acc + ctx.lines_done
            k = max(1, int(VAL['pecas_max_linhas']))
            while acc >= k:
                acc -= k; ctx.extra_pieces += 1
            if commit: s.acc = acc
        elif n == 'buff_hold':
            if commit and ctx.stored is not None and s.holds <= 3:
                ctx.stored.extra += VAL['buff_hold']

class Line:
    __slots__ = ('h','complete','blocks','pts','zero')
    def __init__(s, h, complete, blocks):
        s.h, s.complete, s.blocks, s.pts, s.zero = h, complete, blocks, 0.0, False

class Ctx:
    __slots__ = ('fichas','mult','spin','lines_done','extra_pieces','stored')

def score_move(lines, spin, relics, stored, commit):
    c = Ctx(); c.fichas = 0.0; c.mult = 1.0; c.spin = spin
    c.lines_done = sum(1 for l in lines if l.complete); c.extra_pieces = 0; c.stored = stored
    if spin:
        c.fichas += VAL['spin_fichas']; c.mult += VAL['spin_mult']
    for ln in lines:
        p = 0.0
        for (pts, m) in ln.blocks:
            p += pts; p *= m
        ln.pts = p; ln.zero = False
        for r in relics: r.on_line(c, ln)
    c.fichas += sum(l.pts for l in lines)
    for r in relics: r.on_move(c, commit)
    return int(round(c.fichas * c.mult)), c.extra_pieces

# ---------------- tabuleiro ----------------
def new_board():
    return [[None]*(COLS+2) for _ in range(ROWS+2)]

def valid(b, cells, x, y):
    for dx, dy in cells:
        yy = y+dy; xx = x+dx
        if yy < 1 or yy > ROWS or xx < 1 or xx > COLS or b[yy][xx] is not None:
            return False
    return True

def placements(b, shape):
    out = {}
    for cells in ROT[shape]:
        mx = min(dx for dx,_ in cells); Mx = max(dx for dx,_ in cells)
        y0 = max(SY, 1 - min(dy for _,dy in cells))
        for x in range(1-mx, COLS-Mx+1):
            if not valid(b, cells, x, y0): continue
            y = y0
            while valid(b, cells, x, y+1): y += 1
            key = tuple(sorted((x+dx, y+dy) for dx,dy in cells))
            if key not in out: out[key] = y - SY
    return out

def ghost_placements(b, shape):
    out = {}
    for cells in ROT[shape]:
        for x in range(-1, COLS+2):
            for y in range(0, ROWS+2):
                ab = [(x+dx, y+dy) for dx,dy in cells]
                if any(a < 1 or a > COLS or c < 1 or c > ROWS for a,c in ab): continue
                free = tuple(sorted(p for p in ab if b[p[1]][p[0]] is None))
                if free: out[free] = 0
    return out

def do_lock(board, piece, cells, extra_pts):
    b = [row[:] for row in board]
    pts = VAL.get({'S':'sand_pts','F':'ghost_pts'}.get(piece.kind,'base_pts'), VAL['base_pts']) + piece.extra + extra_pts
    k = 1 if piece.kind == 'G' else 2 if piece.kind == 'S' else 0
    placed = []
    for (x, y) in cells:
        if b[y][x] is None:
            b[y][x] = (pts, piece.mult, k); placed.append((x, y))
    lines = []; eroded = 0
    if piece.kind == 'B' and placed:
        ox, oy = placed[0]; r = VAL['bomb_radius']
        y0, y1 = max(1, oy-r), min(ROWS, oy+r); x0, x1 = max(1, ox-r), min(COLS, ox+r)
        for y in range(y1, y0-1, -1):
            blocks = []
            for x in range(x0, x1+1):
                c = b[y][x]
                if c is None: continue
                if (x, y) != (ox, oy): blocks.append((c[0], c[1]))
                b[y][x] = None
            if blocks: lines.append(Line(ROWS-y+1, False, blocks))
    first = True
    for _ in range(100):
        changed = False
        for y in range(ROWS-1, 0, -1):          # areia: de baixo para cima
            row = b[y]
            for x in range(1, COLS+1):
                c = row[x]
                if c is not None and c[2] == 2 and b[y+1][x] is None:
                    yy = y+1
                    while yy < ROWS and b[yy+1][x] is None: yy += 1
                    b[yy][x] = c; row[x] = None; changed = True
        comp = [y for y in range(ROWS, 0, -1) if all(b[y][x] is not None for x in range(1, COLS+1))]
        if comp:
            cs = set(comp)
            if first:
                eroded = len(comp) * sum(1 for p in placed if p[1] in cs)
            for y in comp:
                lines.append(Line(ROWS-y+1, True, [(b[y][x][0], b[y][x][1]) for x in range(1, COLS+1)]))
            rows = [b[y] for y in range(1, ROWS+1) if y not in cs]
            b = [b[0]] + [[None]*(COLS+2) for _ in comp] + rows + [b[ROWS+1]]
            changed = True
        first = False
        broken = []
        for y in range(1, ROWS+1):
            for x in range(1, COLS+1):
                c = b[y][x]
                if c is not None and c[2] == 1:
                    yy = y-1
                    while yy >= 1:
                        u = b[yy][x]
                        if u is None: break
                        if u[2] != 1: broken.append((x, y)); break
                        yy -= 1
        for (x, y) in broken: b[y][x] = None
        if broken: changed = True
        if not changed: break
    return b, lines, eroded, placed

def features(b):
    holes = colt = wells = 0
    for x in range(1, COLS+1):
        prev = True; seen = False
        for y in range(ROWS, 0, -1):
            cur = b[y][x] is not None
            if cur != prev: colt += 1
            prev = cur
        if prev: colt += 1
        seen = False
        for y in range(1, ROWS+1):
            if b[y][x] is not None: seen = True
            elif seen: holes += 1
    rowt = 0
    for y in range(1, ROWS+1):
        row = b[y]; prev = True
        for x in range(1, COLS+1):
            cur = row[x] is not None
            if cur != prev: rowt += 1
            prev = cur
        if not prev: rowt += 1
    for x in range(1, COLS+1):
        d = 0
        for y in range(1, ROWS+1):
            if b[y][x] is None and (x == 1 or b[y][x-1] is not None) and (x == COLS or b[y][x+1] is not None):
                d += 1; wells += d
            else: d = 0
    return holes, colt, rowt, wells

def max_height(b):
    for y in range(1, ROWS+1):
        if any(b[y][x] is not None for x in range(1, COLS+1)): return ROWS-y+1
    return 0

# ---------------- jogador (IA) ----------------
SKILL = {'casual': 14.0, 'medio': 9.0, 'bom': 5.0, 'expert': 1.5}
SPIN_P = {'casual': 0.02, 'medio': 0.04, 'bom': 0.07, 'expert': 0.10}

def choose(b, piece, relics, stored, tau, mode, endgame=False):
    if piece.kind == 'F': cand = ghost_placements(b, piece.shape)
    else: cand = placements(b, piece.shape)
    if not cand: return None
    items = list(cand.items()); vals = []
    hd = VAL['hard_drop']
    has_hd = any(r.name == 'hard_drop' for r in relics)
    for cells, dist in items:
        ex = 0
        if has_hd: ex = int(round(hd * max(0, dist - 2)))
        nb, lines, er, placed = do_lock(b, piece, cells, ex)
        g = 0
        holes, colt, rowt, wells = features(nb)
        ys = [p[1] for p in cells]
        lh = ROWS - (min(ys)+max(ys))/2.0 + 1
        if mode == 'torre':
            v = -1.2*lh + 3.4*er*0.0 - 2.0*rowt - 6.0*colt - 9.0*holes - 2.5*wells
            for ln in lines:
                if ln.complete: v += (-14.0 if ln.h < VAL['torre_altura'] else 10.0)
            mx = max_height(nb)
            if mx > 15: v -= 12*(mx-15)
        else:
            v = -4.5*lh + 3.42*er - 3.22*rowt - 9.35*colt - 7.9*holes - 3.39*wells
            wsc = 0.04
            if mode == 'adapt':
                v += 3.0*lh          # aceita pilhas mais altas (peso de altura cai de -4.5 para -1.5)
                wsc = 0.12
                mx = max_height(nb)
                if mx > 16: v -= 10*(mx-16)
            if lines:
                g, _ = score_move(lines, False, relics, stored, False)
                v += wsc * g
        if piece.kind == 'B':
            v = 0.35*v + 0.4*g
        if endgame:   # últimas peças: o jogador maximiza pontos, a estrutura do tabuleiro importa pouco
            v *= 0.2
            if lines:
                v += 0.6 * g
        if piece.kind == 'G':
            v -= 1.5 * sum(1 for y in range(1, ROWS+1) for x in range(1, COLS+1) if nb[y][x] is not None and nb[y][x][2] == 1)
        vals.append(v)
    if tau <= 0.01:
        i = max(range(len(vals)), key=lambda j: vals[j])
    else:
        m = max(vals); w = [math.exp((v-m)/tau) for v in vals]
        s = sum(w); r = random.random()*s; acc = 0; i = 0
        for j, wj in enumerate(w):
            acc += wj
            if acc >= r: i = j; break
    return items[i]

def play_phase(bag, relics, P, speed, skill, rng, meta=None, mode=None, accel=0.0, prefill=0):
    """Joga uma fase. Devolve dict(score, lines, used, died)."""
    tau = SKILL[skill] * (1 + 0.12*(speed-1)) if skill in SKILL else skill
    pspin = SPIN_P.get(skill, 0.04)
    names = [r.name for r in relics]
    cham = any(n == 'camaleao' for n in names)
    buff = next((r for r in relics if r.name == 'buff_hold'), None)
    saco = []
    def draw():
        nonlocal saco
        if not saco: saco = bag[:]
        return saco.pop(rng.randrange(len(saco)))
    b = new_board(); score = 0; lines_total = 0; used = 0; extra_max = 0
    if prefill > 0:   # jogador que sacrifica 'prefill' linhas de baixo (buraco coberto na última coluna)
        for y in range(ROWS-prefill+1, ROWS+1):
            for x in range(1, COLS): b[y][x] = (VAL['base_pts'], 1.0, 0)
        b[ROWS-prefill][COLS] = (VAL['base_pts'], 1.0, 0)
    cur = draw(); nxt = draw(); stored = None; air = 0.0
    died = False; spec_pts = 0; iters = 0
    while used < P + extra_max and iters < 3*P + 30:
        # hold (só modelado quando a relíquia de buff existe)
        if buff is not None:
            if stored is None and rng.random() < 0.30:
                stored = cur; buff.holds += 1; cur = nxt; nxt = draw()
            elif stored is not None and rng.random() < 0.25:
                stored, cur = cur, stored; buff.holds += 1
        if cham:
            free = max(0.5, ROWS - max_height(b) - SY)
            t = min(rng.uniform(1.0, 3.0), free / (1.2*speed))
            air += t
            n = int(air // 3.0)
            if n > 0:
                air -= 3.0*n
                cand = [p for p in bag if p.shape != cur.shape]
                if cand:
                    cur = rng.choice(cand).copy(); cur.extra += VAL['camaleao']
        # fim de jogo no spawn
        if cur.kind != 'F':
            if not valid(b, ROT[cur.shape][0], SX, SY):
                died = True; break
        choice = choose(b, cur, relics, stored, tau, mode, (P + extra_max - used) <= 2)
        if choice is None: died = True; break
        cells, dist = choice
        # relíquia de hard drop: casas descidas no hard drop (queda natural não conta)
        casas = max(0, dist - int(1.8*speed))
        ex = 0
        for r in relics:
            if r.name == 'hard_drop': ex += int(round(VAL['hard_drop'] * casas))
        nb, lines, er, placed = do_lock(b, cur, cells, ex)
        b = nb
        spin = (cur.kind not in ('F','B')) and rng.random() < pspin
        g, xp = score_move(lines, spin, relics, stored, True)
        score += g; extra_max += xp
        if not (cur.kind == 'B' and VAL.get('bomb_free', 0)): used += 1
        iters += 1
        lines_total += sum(1 for l in lines if l.complete)
        if meta is not None and score >= meta: break
        cur = nxt; nxt = draw()
    return {'score': score, 'lines': lines_total, 'used': used, 'died': died, 'extra': extra_max}
