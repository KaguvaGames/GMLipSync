"""compare.py <nets...>: our mouths and Rhubarb's against the true sounds, on voices nobody learned from. As cartoon shapes A-H, X, every 10 ms"""
import sys,subprocess,json,wave,os,random,numpy as np,torch
from feat import *; from train import *; import synth as SY
CART={0:'X',1:'A',2:'G',3:'BH',4:'B',5:'B',6:'BF',7:'B',8:'BH',9:'E',10:'D',11:'C',12:'BC',13:'E',14:'F'}
# how open/round a shape looks, for a softer score
LOOK={'X':(0,0),'A':(0,0),'B':(.15,0),'C':(.45,0),'D':(1,0),'E':(.45,.5),'F':(.12,1),'G':(.1,0),'H':(.35,0)}
random.seed(1); TX=[q for q in SY.sentences('alice.txt',25,140) if SY.en(q)]; random.shuffle(TX)
def score(name,seq,labs):
    ok=n=0; cl=cn=0; fa=0; op=[]
    for s,l in zip(seq,labs):
        m=min(len(s),len(l)); s=s[:m]; l=l[:m]
        for a,b in zip(s,l): ok+=a in CART[b]; n+=1
        # lips closed near each P B M
        st=[i for i in range(1,m) if l[i]==1 and l[i-1]!=1]
        for i in st: cl+=any(c in 'AX' for c in s[max(0,i-4):i+12]); cn+=1
        for i in range(1,m):
            if s[i]=='A' and s[i-1]!='A': fa+=not any(k in(0,1) for k in l[max(0,i-6):i+10])
        a=np.array([LOOK[c] for c in s]); b=np.array([np.mean([LOOK[c] for c in CART[k]],0) for k in l]); op.append((a,b))
    A=np.concatenate([x[0] for x in op]); B=np.concatenate([x[1] for x in op])
    f=lambda k: np.corrcoef(A[:,k],B[:,k])[0,1]
    print('%-34s right shape %.1f%%  lips meet %d of %d, wrongly %.2f a second  opening corr %.2f  rounding corr %.2f'%(name,100*ok/n,cl,cn,fa/(n/100),f(0),f(1)))
ROW=np.zeros((15,9)); Z='ABCDEFGHX'
for k,v in {0:'X1',1:'A1',2:'G1',3:'B.5H.5',4:'B1',5:'B1',6:'B.4F.6',7:'B1',8:'B.6H.4',9:'E1',10:'D1',11:'C1',12:'B.7C.3',13:'E1',14:'F1'}.items():
    import re
    for a,b in re.findall(r'([A-X])([\d.]+)',v): ROW[k,Z.index(a)]=float(b)
def ours(o,cost=.8,m=3,bp=2,bf=1.5,bu=1.5,add=.02):
    o=o[::2]; q=np.pad(o,((1,1),(0,0)),'edge'); r=(q[:-2]+2*q[1:-1]+q[2:])/4
    r=r*np.array([1,bp,bf,1,1,1,1,1,1,1,1,1,1,1,bu]); r/=r.sum(1,keepdims=True); w=np.log(r@ROW+add); n=len(w)
    B=np.full((m,9),-1e9); B[m-1]=0; way=[]
    for t in range(n):
        N=np.empty_like(B); W=np.zeros((m,9),int); top=B[m-1].argmax(); N[0]=B[m-1][top]-cost; W[0]=top+9*(m-1)
        for s in range(1,m): N[s]=B[s-1]; W[s]=np.arange(9)+9*(s-1)
        k=B[m-1]>N[m-1]; N[m-1][k]=B[m-1][k]; W[m-1][k]=np.arange(9)[k]+9*(m-1)
        if m==1: pass
        B=N+w[t]; way.append(W)
    i=B[m-1].argmax()+9*(m-1); p=[0]*n
    for t in range(n-1,-1,-1): p[t]=i%9; i=way[t][i//9][i%9]
    return ''.join(Z[k]*2 for k in p)
def rule(o,L,lo=.4,hi=1.,mn=.03,R=10):
    """the loudest moment of a syllable can't come through closed lips (__lipsync_loud in GML)"""
    o=o.copy()
    for t in range(len(o)):
        near=L[max(0,t-R):t+R+1].max(); d=near-L[t]
        if near>L.max()-4: k=np.clip((d-lo)/(hi-lo),0,1); o[t,1]*=mn+(1-mn)*k*k*(3-2*k)
    return o/o.sum(1,keepdims=True)
for T,eng in(('joe',True),('vctk',True),('carlfm',False)):
    items=load('test_'+T)[20:40]; labs=[l for _,l in items]
    for hint in ([0,1] if eng and T=='joe' else [0]):
        seq=[]
        for i,(p,l) in enumerate(items):
            f='rhub/%s_%d_%d.txt'%(T,i+20,hint)
            if not os.path.exists(f):
                w=wave.open('rhub/t.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000); w.writeframes((p*32767).astype(np.int16).tobytes()); w.close()
                e=os.environ['RHUBARB']; c=[e,'-q','-f','tsv','-r','pocketSphinx' if eng else 'phonetic','--extendedShapes','GHX','-o',f,'rhub/t.wav']
                if hint: open('rhub/d.txt','w',encoding='utf-8').write(TX[59-20-i]); c[1:1]=['-d','rhub/d.txt']
                subprocess.run(c,check=True)
            L=[x.split('\t') for x in open(f).read().split('\n') if x]; s=''
            for a,b in zip(L,L[1:]+[[str(len(l)/100),'']]): s+=a[1]*(round(float(b[0])*100)-len(s))
            seq.append(s)
        score(T+' Rhubarb'+(' with text' if hint else ''),seq,labs)
    for n in sys.argv[1:]:
        d=torch.load(n+'.pt'); net=Net(d['a'],d['b']); net.load_state_dict(d['net']); seq=[]
        for p,l in items:
            m=logmel(p)
            with torch.no_grad(): o=torch.softmax(net(torch.tensor(stack(norm(m)).reshape(-1,len(CTX),NB))),1).numpy()
            seq.append(ours(rule(o,np.asarray(m).max(1))))
        score(T+' GMLipSync '+n,seq,labs)
