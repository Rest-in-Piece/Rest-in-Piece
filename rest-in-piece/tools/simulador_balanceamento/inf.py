import sim, random, json, sys, time, math
from sim import *
import prog
from prog import RANK_R, RANK_S
def meta_inf(n):  # fase n (1-based), ConfigModoInfinito padrão
    p=n-1; bruto=300*1.25**p+50*p
    return max(int(math.floor(bruto/50+0.5))*50,1)
def cfg_inf(n):
    p=n-1
    P=max(30-(p//3),20); spd=min(1.0+0.2*p,4.0)
    return P,spd
def run_inf(seed, skill, smart, f_rel=0.7, extra=None):
    sim.VAL.update(prog.FINAL)
    if extra: sim.VAL.update(extra)
    rng=random.Random(seed); random.seed(seed+777)
    relics=[Relic('combo')]; bag=initial_bag(); n=0
    while n<40:
        n+=1; P,spd=cfg_inf(n)
        tor=any(r.name=='torre' for r in relics)
        res=play_phase(bag,relics,P,spd,skill,rng,meta=meta_inf(n),mode=('adapt' if tor else None),prefill=(1 if tor else 0))
        if res['score']<meta_inf(n): return n   # morreu na fase n
        offers=rng.sample(POOL,3)
        if len(relics)<5 and rng.random()<f_rel:
            pick=min(offers,key=lambda x:RANK_R.index(x)) if smart else rng.choice(offers)
            relics.append(Relic(pick))
        else:
            kinds=rng.sample(SETS,3)
            pick=min(kinds,key=lambda x:RANK_S.index(x)) if smart else rng.choice(kinds)
            bag+=make_set(pick,rng)
    return n
if __name__=='__main__':
    skill,N,smart,path=sys.argv[1],int(sys.argv[2]),sys.argv[3]=='1',sys.argv[4]
    extra=json.loads(sys.argv[5]) if len(sys.argv)>5 else None
    r=[run_inf(i,skill,smart,extra=extra) for i in range(N)]
    json.dump(r,open(path,'w'))
    import statistics as st
    r.sort(); print(skill,'smart' if smart else 'rand','morte mediana fase',st.median(r),'p25',r[len(r)//4],'p75',r[3*len(r)//4],flush=True)
