import numpy as np, wave
SR=48000
def T(d): return np.arange(int(d*SR))/SR
def adsr(d,a,tau):
    t=T(d); e=np.minimum(t/a,1.0)**1.5*np.exp(-np.maximum(t-a,0)/tau); f=int(.02*SR); e[-f:]*=np.linspace(1,0,f); return e
def glide(f0,f1,d,k=6.0):  # eased glide that settles on f1 (like a breath landing)
    t=T(d); s=1-np.exp(-k*t/d); s/=s[-1]; return f0*(f1/f0)**s
def osc(fr,detune=0.0): return np.sin(2*np.pi*np.cumsum(fr*(1+detune))/SR)
def fm(fr,ratio,index,d,tau):  # soft bell / glass body
    t=T(d); mod=index*np.exp(-t/tau)*np.sin(2*np.pi*np.cumsum(fr*ratio)/SR)
    return np.sin(2*np.pi*np.cumsum(fr)/SR+mod)
def noise_breath(d,a,tau,cut=3000):
    n=np.random.default_rng(7).standard_normal(int(d*SR)); y=np.zeros_like(n); al=np.exp(-2*np.pi*cut/SR); p=0
    for i,x in enumerate(n): p=al*p+(1-al)*x; y[i]=p
    return y*adsr(d,a,tau)
def reverb(x,mix=.25,decay=.45):
    out=np.zeros(len(x)+int(.9*SR)); out[:len(x)]=x; w=np.zeros_like(out)
    for ms,g in [(29.7,.0),(37.1,.0),(41.1,.0),(43.7,.0)]:
        D=int(ms/1000*SR); g=10**(-3*ms/1000/decay); y=out.copy()
        for i in range(D,len(y)): y[i]+=g*y[i-D]
        w+=y
    w-=4*out; return out*(1-mix)+w/4*mix*2
def stereo(x, width=0.004):  # tiny Haas spread for an open, expensive feel
    d=int(width*SR); L=np.concatenate([x,np.zeros(d)]); R=np.concatenate([np.zeros(d),x]); return np.stack([L,R])
def place(L,o,p):
    s=int(o*SR); n=min(len(p),len(L)-s); L[s:s+n]+=p[:n]
def finish(x,db=-11):
    x=reverb(x); s=stereo(x); s*=10**(db/20)/np.max(np.abs(s)); return s
def save(n,s):
    w=wave.open(n+'.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(s.T,-1,1)*32767).astype('<i2').tobytes()); w.close()
def body(f0,f1,d,amp): fr=glide(f0,f1,d,10); return amp*osc(fr)*adsr(d,.004,.05)

