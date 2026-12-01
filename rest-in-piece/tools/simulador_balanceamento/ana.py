import json, sys, statistics as st
def q(xs,p):
    xs=sorted(xs); i=min(len(xs)-1,max(0,int(p*len(xs)))); return xs[i]
for name in sys.argv[1:]:
    d=json.load(open('res_%s.json'%name)); print(name,len(d),'runs')
    print('fase  rel  p10   p25   med   p75   p90   mortes%')
    for n in range(18):
        sc=[r[n][0] for r in d]
        print('%3d  %.1f %5d %5d %5d %5d %5d  %3.0f'%(n+1, st.mean(r[n][4] for r in d), q(sc,.1),q(sc,.25),q(sc,.5),q(sc,.75),q(sc,.9),100*st.mean(r[n][3] for r in d)))
