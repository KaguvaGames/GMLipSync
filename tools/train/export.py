"""export.py <net.pt>: the net as GML, and test data: two recordings with what Python says about them"""
import sys,json,base64,wave,numpy as np,torch
from feat import *; from train import *
d=torch.load(sys.argv[1]); net=Net(d['a'],d['b']); net.load_state_dict(d['net']); G='../../source/GMLipSync_gml/'
parts=[];sc=[]
for k in('a.weight','a.bias','b.weight','b.bias','c.weight','c.bias'):
    w=d['net'][k].numpy(); s=np.abs(w).max()/127; q=np.clip(np.round(w/s),-127,127); parts.append(q.astype(np.int8).reshape(-1)); sc.append(float(s)); d['net'][k]=torch.tensor(q*s,dtype=torch.float32)
net.load_state_dict(d['net']); b=base64.b64encode(np.concatenate(parts).tobytes()).decode()
L=[b[i:i+150] for i in range(0,len(b),150)]
open(G+'scripts/GMLipSync_weights/GMLipSync_weights.gml','w',encoding='utf-8',newline='\n').write("// The numbers of the net. Made by tools/train/train.py from computer voices. Don't change them by hand.\n\nfunction __lipsync_weights() {\n\treturn {\n\t\tone: %d,\n\t\ttwo: %d,\n\t\tlook: [%s],\n\t\tsizes: [%s],\n\t\tscales: [%s],\n\t\tdata: "%(d['a'],d['b'],', '.join(map(str,CTX)),', '.join(str(len(p)) for p in parts),', '.join('%.12f'%s for s in sc))+'\n\t\t\t+ '.join('"%s"'%x for x in L)+'\n\t};\n}\n')
import synth as SY,random; random.seed(1); TX=[q for q in SY.sentences('alice.txt',25,140) if SY.en(q)]; random.shuffle(TX)
import os; os.makedirs(G+'datafiles/test',exist_ok=True); torch.set_num_threads(2)
for n in('joe','carlfm','vctk'):
    x=[];l=[]
    for p,y in load('test_'+n)[:3]: x.append(p); l.append(y)
    x=np.concatenate(x); l=np.concatenate(l); x=(x*32767).round().astype(np.int16)
    w=wave.open(G+'datafiles/test/%s.wav'%n,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000); w.writeframes(x.tobytes()); w.close()
    X=stack(norm(logmel(x.astype(np.float32)/32768))).reshape(-1,len(CTX),NB)
    with torch.no_grad(): o=torch.softmax(net(torch.tensor(X)),1).numpy()
    json.dump({'text':' '.join(TX[59-i] for i in range(3)) if n=='joe' else '','labels':''.join('_pftdkcsnraeiou'[k] for k in l[::2]),'shares':[[round(float(v),4) for v in r] for r in o[:200:2]]},open(G+'datafiles/test/%s.json'%n,'w'))
    print(n,len(x)/16000,'s, right %.1f%%'%(100*(o.argmax(1)==l).mean()))
print(len(b),'letters')
