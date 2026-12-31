import time
"""synth.py: makes computer voices with the time of every sound. Out: data/<set>_<n>.npz with pcm (16 kHz, int16) and lab (class of each 10 ms)"""
import json,re,random,sys,os
import numpy as np, onnx, onnxruntime as ort
from onnx import helper,TensorProto
from scipy.signal import resample_poly
V='voices/'      # the Piper voices: <name>.onnx and <name>.onnx.json
C=['sil','PP','FF','TH','DD','kk','CH','SS','nn','RR','aa','E','ih','oh','ou']; K={c:i for i,c in enumerate(C)}
P={}
for c,s in {'PP':'pbmβ','FF':'fvɱ','TH':'θð','DD':'tdɾʔ','kk':'kɡŋxɣgʝc','CH':'ʃʒ','SS':'szʑɕ','nn':'nlɲʎɫ','RR':'ɹrɚɜʁ','aa':'aɑæʌɐɒ','E':'eɛəɘ','ih':'iɪjᵻy','oh':'oɔ','ou':'uʊwʉ'}.items():
    for ch in s: P[ch]=K[c]
ARP={'AA':'ɑː','AE':'æ','AH':'ʌ','AO':'ɔː','AW':'aʊ','AY':'aɪ','EH':'ɛ','ER':'ɜː','EY':'eɪ','IH':'ɪ','IY':'iː','OW':'oʊ','OY':'ɔɪ','UH':'ʊ','UW':'uː','B':'b','CH':'tʃ','D':'d','DH':'ð','F':'f','G':'ɡ','HH':'h','JH':'dʒ','K':'k','L':'l','M':'m','N':'n','NG':'ŋ','P':'p','R':'ɹ','S':'s','SH':'ʃ','T':'t','TH':'θ','V':'v','W':'w','Y':'j','Z':'z','ZH':'ʒ'}
D={}
for l in open('cmudict.dict',encoding='utf-8'):
    w=l.split('#')[0].split()
    if '(' in w[0]: continue
    D[w[0]]=w[1:]
WEAK={'the':'ðə','a':'ɐ','an':'ɐn','of':'ʌv','and':'ænd','to':'tə','was':'wʌz','for':'fɔːɹ','at':'æt','i':'aɪ'}
def en(t):
    o=[]
    for tok in re.findall(r"[a-z']+|[,.!?;:]",t.lower().replace('’',"'")):
        if tok in ',.!?;:': o.append(tok); continue
        if tok in WEAK: o.append(' '+WEAK[tok]); continue
        if tok not in D: return None
        r=''
        for x in D[tok]:
            s=x[-1] if x[-1].isdigit() else ''; b=x.rstrip('012')
            ip=ARP[b]
            if b=='AH' and s=='0': ip='ə'
            if b=='ER' and s=='0': ip='ɚ'
            r+=('ˈ' if s=='1' else 'ˌ' if s=='2' else '')+ip
        o.append(' '+r)
    return ''.join(o).strip()
def es(t):
    o=[]
    for w in re.findall(r"[a-záéíóúüñ]+|[,.!?;:]",t.lower()):
        if w in ',.!?;:': o.append(w); continue
        i=0; r=[]; vs=[]
        acc=[k for k,ch in enumerate(w) if ch in 'áéíóú']
        while i<len(w):
            c=w[i]; n=w[i+1] if i+1<len(w) else ''
            if c=='c' and n=='h': r.append('tʃ'); i+=2; continue
            if c=='l' and n=='l': r.append('ʝ'); i+=2; continue
            if c=='r' and n=='r': r.append('r'); i+=2; continue
            if c=='q' and n=='u': r.append('k'); i+=2; continue
            if c=='g' and n=='u' and i+2<len(w) and w[i+2] in 'eiéí': r.append('ɡ'); i+=2; continue
            if c in 'aeiouáéíóúü':
                b={'á':'a','é':'e','í':'i','ó':'o','ú':'u','ü':'u'}.get(c,c)
                if b in 'iu' and c not in 'íú' and n and n in 'aeoáéó': r.append('j' if b=='i' else 'w')
                else: vs.append((len(r),i)); r.append(b)
            else: r.append({'b':'b' if i==0 else 'β','v':'b' if i==0 else 'β','c':'θ' if n and n in 'eiéí' else 'k','d':'d' if i==0 else 'ð','g':'x' if n and n in 'eiéí' else ('ɡ' if i==0 else 'ɣ'),'h':'','j':'x','ñ':'ɲ','r':'r' if i==0 else 'ɾ','x':'ks','y':'i' if len(w)==1 or i==len(w)-1 else 'ʝ','z':'θ'}.get(c,c))
            i+=1
        if vs:
            st=None
            if acc: st=[v for v in vs if v[1]==acc[0]]; st=st[0][0] if st else None
            if st is None: st=(vs[-1] if (w[-1] not in 'aeiouns' or len(vs)==1) else vs[-2])[0]
            r[st]='ˈ'+r[st]
        o.append(' '+''.join(r))
    return ''.join(o).strip()
SO=ort.SessionOptions(); SO.intra_op_num_threads=2; SO.inter_op_num_threads=1; SO.add_session_config_entry('session.intra_op.allow_spinning','0')
class Voice:
    def __init__(s,name):
        m=onnx.load(V+name+'.onnx'); c=[n.output[0] for n in m.graph.node if n.op_type=='Ceil'][0]
        m.graph.output.append(helper.make_tensor_value_info(c,TensorProto.FLOAT,None)); so=ort.SessionOptions(); so.intra_op_num_threads=2
        s.s=ort.InferenceSession(m.SerializeToString(),SO,providers=['CPUExecutionProvider']); s.j=json.load(open(V+name+'.onnx.json',encoding='utf-8')); s.r=s.j['audio']['sample_rate']; s.n=s.j.get('num_speakers',1)
    def say(s,ph,spk=0,speed=1.0,seed=None):
        m=s.j['phoneme_id_map']; ids=[1]; sy=['^']; ids.append(0); sy.append('_')
        for c in ph:
            if c not in m: continue
            ids+=[m[c][0],0]; sy+=[c,'_']
        ids.append(2); sy.append('$')
        f={'input':np.array([ids],np.int64),'input_lengths':np.array([len(ids)],np.int64),'scales':np.array([0.6,speed,0.7],np.float32)}
        if s.n>1: f['sid']=np.array([spk],np.int64)
        a,w=s.s.run(None,f); a=a.reshape(-1); w=w.reshape(-1)
        # class of each symbol; signs without a sound take over their neighbour's
        cl=[]
        for i,c in enumerate(sy):
            cl.append(P[c] if c in P else (0 if c in '^$,.!?;:' else -1))
        for i,c in enumerate(sy):
            if c=='h': cl[i]=-2
        n=len(cl); lab=np.zeros(int(w.sum()),np.int64); at=0; known=[i for i in range(n) if cl[i]>=0]
        for i in range(n):
            d=int(w[i]); 
            if cl[i]>=0: lab[at:at+d]=cl[i]
            else:
                p=[k for k in known if k<i]; q=[k for k in known if k>i]
                a1=cl[p[-1]] if p else 0; b1=cl[q[0]] if q else 0
                if cl[i]==-2 or a1==0: a1=b1
                if b1==0: b1=a1
                h=d//2; lab[at:at+h]=a1; lab[at+h:at+d]=b1
            at+=d
        g=16000//np.gcd(16000,s.r); pcm=resample_poly(a,g,s.r//np.gcd(16000,s.r)); nf=len(pcm)//160
        tt=((np.arange(nf)+0.5)*0.01*s.r/256).astype(int).clip(0,len(lab)-1)
        l=lab[tt]
        # where nothing is heard it is rest, whatever the plan says
        e=np.array([np.sqrt(np.mean(pcm[i*160:i*160+160]**2)) for i in range(nf)]); pk=np.percentile(e,95)
        lead=np.arange(nf); snd=np.where(e>0.02*pk)[0]
        if len(snd): l[:max(0,snd[0]-3)]=0; l[snd[-1]+4:]=0
        return (pcm/max(1e-6,np.abs(pcm).max())*0.8*32767).astype(np.int16)[:nf*160],l
def sentences(f,lo,hi):
    t=open(f,encoding='utf-8-sig').read(); a=t.find('***',t.find('*** START')+5)+3; t=t[a:t.find('*** END')]
    t=re.sub(r'\s+',' ',t.replace('_','')); return [s.strip() for s in re.split(r'(?<=[.!?])\s',t) if lo<len(s)<hi]
if __name__=='__main__':
    random.seed(1); np.random.seed(1); ort.set_seed(1); os.makedirs('data',exist_ok=True)
    A=[x for x in (en(s) for s in sentences('alice.txt',25,140)) if x]; B=[es(s) for s in sentences('quijote.txt',25,140)]; B=[b for b in B if b]
    random.shuffle(A); random.shuffle(B); print(len(A),len(B))
    words=[w for w in D if w.isalpha() and 3<len(w)<9]
    def rnd(): return en(' '.join(random.choice(words) for _ in range(random.randint(4,9)))+'.')
    t0=time.time()
    def make(name,items):
        global_part=60
        for c in range(0,len(items),global_part):
            f='data/%s_%02d.npz'%(name,c//global_part)
            if os.path.exists(f): continue
            if time.time()-t0>1500: print('more'); sys.exit(3)
            X=[];Y=[];S=[]
            for v,spk,ph,sp in items[c:c+global_part]:
                p,l=v.say(ph,spk,sp); X.append(p); Y.append(l); S.append(len(l))
            np.savez(f+'.part.npz',pcm=np.concatenate(X),lab=np.concatenate(Y),n=np.array(S)); os.replace(f+'.part.npz',f); print(f,round(sum(S)/6000,1),'min',round(time.time()-t0),'s',flush=True)
    vc=Voice('en_GB-vctk-medium'); held=[3,17,29,41,58,66,77,88,97,105]; tr=[i for i in range(vc.n) if i not in held]
    ks=Voice('en_US-kristin-medium'); dv=Voice('es_ES-davefx-medium')
    N=int(sys.argv[1]) if len(sys.argv)>1 else 900
    make('test_vctk',[(vc,held[i%10],A[i],random.uniform(.85,1.2)) for i in range(60)])
    make('train_vctk',[(vc,random.choice(tr),(A[60+i%(len(A)-60)] if i%2 else rnd()),random.uniform(.8,1.3)) for i in range(N)])
    make('train_kristin',[(ks,0,(A[60+(i*7)%(len(A)-60)] if i%2 else rnd()),random.uniform(.85,1.2)) for i in range(N//6)])
    make('train_davefx',[(dv,0,B[100+i],random.uniform(.85,1.2)) for i in range(N//3)])
    jo=Voice('en_US-joe-medium'); make('test_joe',[(jo,0,A[60-i-1],1) for i in range(40)])
    ca=Voice('es_ES-carlfm-x_low'); make('test_carlfm',[(ca,0,B[i],1) for i in range(40)])
