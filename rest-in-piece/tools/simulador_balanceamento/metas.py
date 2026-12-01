import json, sys
D={n:json.load(open('res_%s.json'%n)) for n in ['casual','medio','bom','expert']}
def evalm(M, show=True):
    out={}
    for n,d in D.items():
        alive=[True]*len(d); surv=[]; succ=[]
        for ph in range(18):
            ok=[r[ph][0]>=M[ph] for r in d]
            succ.append(sum(ok)/len(d))
            alive=[a and o for a,o in zip(alive,ok)]
            surv.append(sum(alive)/len(d))
        out[n]=(succ,surv)
    if show:
        print('fase meta  '+'  '.join('%-13s'%n for n in D))
        for ph in range(18):
            print('%3d %5d  '%(ph+1,M[ph])+'  '.join('%3.0f%% (%3.0f%%)  '%(100*out[n][0][ph],100*out[n][1][ph]) for n in D))
    return out
if __name__=='__main__':
    M=json.loads(sys.argv[1]); evalm(M)
