"""train.py [hidden1] [hidden2] [out]: a small net from logmel frames to 15 mouth classes"""
import sys,glob,numpy as np,torch,torch.nn as nn,torch.nn.functional as F
from feat import *
torch.set_num_threads(2); torch.manual_seed(1); rng=np.random.default_rng(1)
CTX=[-9,-6,-4,-2,0,1,2,4,6]          # frames of 10 ms: 60 ms ahead
NAMES=['sil','PP','FF','TH','DD','kk','CH','SS','nn','RR','aa','E','ih','oh','ou']
def load(n):
    o=[]
    for f in sorted(glob.glob('data/'+n+'_??.npz')):
        d=np.load(f); p=d['pcm'].astype(np.float32)/32768; l=d['lab']; a=0
        for k in d['n']: o.append((p[a*160:(a+k)*160],l[a:a+k])); a+=k
    return o
def spoil(x):
    """other loudness, noise, microphones, rooms"""
    x=x*10**(rng.uniform(-30,0)/20)
    if rng.random()<.5:
        b=rng.uniform(-.5,.5); x=np.append(x[0],x[1:]+b*x[:-1])
    if rng.random()<.3:
        n=int(rng.uniform(.05,.2)*SR); h=np.exp(-np.arange(n)/(n/5))*rng.standard_normal(n)*.05; h[0]=1; x=np.convolve(x,h)[:len(x)]
    n=np.sqrt(np.mean(x**2))*10**(-rng.uniform(10,60)/20); e=rng.standard_normal(len(x))
    if rng.random()<.5: e=np.append(e[0],e[1:]+.9*e[:-1])*.6
    return (x+n*e).astype(np.float32)
def norm(L):
    """loudness out: every band against the running loudest (as the live version can do it)"""
    e=L.max(1); r=np.empty_like(e); c=-4.0
    for i,v in enumerate(e):
        c=max(v,c-0.01,-4.0); r[i]=c        # falls 1 (4.3 dB) in a second
    return np.clip((L-r[:,None])/4+1,-2,2).astype(np.float32)
def stack(X):
    n=len(X); return np.concatenate([X[np.clip(np.arange(n)+c,0,n-1)] for c in CTX],1)
class Net(nn.Module):
    def __init__(s,a,b):
        super().__init__(); s.a=nn.Linear(NB,a); s.b=nn.Linear(a*len(CTX),b); s.c=nn.Linear(b,15)
    def forward(s,x):       # x: [n, ctx, NB]
        h=F.relu(s.a(x)); return s.c(F.relu(s.b(h.flatten(1))))
def feats(sets,times,bad):
    X=[];Y=[]
    for s in sets:
        for x,l in load(s):
            for t in range(times):
                X.append(stack(norm(logmel(spoil(x) if bad else x)))); Y.append(l)
    return np.concatenate(X).reshape(-1,len(CTX),NB),np.concatenate(Y)
if __name__=='__main__':
    a=int(sys.argv[1]) if len(sys.argv)>1 else 12; b=int(sys.argv[2]) if len(sys.argv)>2 else 32; out=sys.argv[3] if len(sys.argv)>3 else 'net'
    tr=['train_vctk','train_kristin','train_davefx']; X,Y=feats(tr,2,True); print(X.shape,tr)
    T={n:feats(['test_'+n],1,False) for n in('vctk','joe','carlfm')}
    X=torch.tensor(X);Y=torch.tensor(Y); net=Net(a,b); P=float(sys.argv[4]) if len(sys.argv)>4 else 1; w=1/torch.bincount(Y,minlength=15).float().sqrt(); w=w/w.mean(); w[1]*=P
    E=int(sys.argv[5]) if len(sys.argv)>5 else 9; bs=1024; steps=E*len(X)//bs; opt=torch.optim.AdamW(net.parameters(),2e-3,weight_decay=1e-3); sch=torch.optim.lr_scheduler.OneCycleLR(opt,6e-3,total_steps=steps+E+5)
    for e in range(E):
        p=torch.randperm(len(X))
        for i in range(0,len(p)-bs,bs):
            j=p[i:i+bs]; L=F.cross_entropy(net(X[j]),Y[j],weight=w,label_smoothing=.05); opt.zero_grad(); L.backward(); opt.step(); sch.step()
        with torch.no_grad(): r={n:round((net(torch.tensor(t[0])).argmax(1).numpy()==t[1]).mean()*100,1) for n,t in T.items()}
        print(e,round(L.item(),3),r,flush=True)
    torch.save({'net':net.state_dict(),'a':a,'b':b},out+'.pt')
    for n,t in T.items():
        q=net(torch.tensor(t[0])).argmax(1).numpy(); print(n,' '.join('%s %d'%(NAMES[k],100*(q[t[1]==k]==k).mean()) for k in range(15)))
    # is the plan of the voice late or early against its sound?
    for n in T:
        for sh in(-3,-2,-1,0,1,2,3):
            q=[]
            for x,l in load('test_'+n):
                with torch.no_grad(): o=net(torch.tensor(stack(norm(logmel(x))).reshape(-1,len(CTX),NB))).argmax(1).numpy()
                q.append(np.roll(o,sh)==l)
            print(n,'shift',sh,round(100*np.concatenate(q).mean(),1))
