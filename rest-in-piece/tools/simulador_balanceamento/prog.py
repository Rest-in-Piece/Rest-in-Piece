import sim, random, json, sys, time
from sim import *
FINAL = dict(glass_mult=1.25, sand_pts=12, ghost_pts=14, hard_drop=0.4, buff_hold=5, camaleao=6, combo=1.0, altura=0.2,
         mult_spin=3.0, pontos_spin=150, pecas_max_linhas=2, torre_zeradas=1, torre_altura=3, torre_mult=3.0, bomb_free=1)
# (P, velocidade_inicial) das 18 fases do modo Padrão
PHASES = [(30,1.0),(30,1.0),(30,1.2),(28,1.2),(27,1.4),(26,1.5),(26,2.5),(26,3.5),(26,4.5),
          (26,4.5),(26,4.5),(26,4.5),(24,4.8),(22,4.8),(21,5.0),(21,5.2),(21,5.6),(21,6.0)]
RANK_R = ['altura','camaleao','hard_drop','buff_hold','pontos_spin','mult_spin','pecas_max','combo','torre']
RANK_S = ['G','F','S','B']
def one_run(seed, skill, phases, f_rel=0.7, smart=False):
    sim.VAL.update(FINAL)
    rng = random.Random(seed); random.seed(seed+777)
    relics = [Relic('combo')]; bag = initial_bag(); out = []
    for n,(P,spd) in enumerate(phases):
        tor = any(r.name=='torre' for r in relics)
        res = play_phase(bag, relics, P, spd, skill, rng, mode=('adapt' if tor else None), prefill=(1 if tor else 0))
        out.append([res['score'], res['lines'], res['used'], int(res['died']), len(relics), sum(1 for p in bag if p.kind!='N' and p.kind!='S' or False)])
        offers = rng.sample(POOL, 3)
        if len(relics) < 5 and rng.random() < f_rel:
            pick = min(offers, key=lambda x: RANK_R.index(x)) if smart else rng.choice(offers)
            relics.append(Relic(pick))
        else:
            kinds = rng.sample(SETS, 3)
            pick = min(kinds, key=lambda x: RANK_S.index(x)) if smart else rng.choice(kinds)
            bag += make_set(pick, rng)
    return out
if __name__ == '__main__':
    skill, N, smart, path = sys.argv[1], int(sys.argv[2]), sys.argv[3]=='1', sys.argv[4]
    res = []
    t = time.time()
    for i in range(N):
        res.append(one_run(i, skill, PHASES, smart=smart))
        if i % 10 == 9:
            json.dump(res, open(path,'w')); print(i+1, '%.0fs'%(time.time()-t), flush=True)
    json.dump(res, open(path,'w'))
