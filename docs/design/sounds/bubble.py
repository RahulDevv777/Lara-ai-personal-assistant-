from lib import *
def canvas(d=.9): return np.zeros(int(d*SR))
def keep(n,w,s): save(n+'_wake',w); save(n+'_sleep',s)
def hold(fr,d): return np.concatenate([fr,np.full(max(0,int(d*SR)-len(fr)),fr[-1])])[:int(d*SR)]
# N2 "Bubble": a round soft bubble that rises with a gentle wobble, then settles
def bubble(up):
    x=canvas(.7); d=.4; t=T(d); base=glide(380,760,d,5) if up else glide(700,350,d,5)
    fr=base*(1+.025*np.sin(2*np.pi*14*t)*np.exp(-t/.12))
    place(x,0,.55*osc(fr)*adsr(d,.015,.1)); return finish(x,-13)
keep('N2',bubble(True),bubble(False))
