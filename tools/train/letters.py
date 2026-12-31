"""letters.py: learns how English letters sound, from the CMU dictionary: which of the 15 mouths each letter makes, by its neighbours"""
import collections,random,math
A={'AA':'a','AE':'a','AH':'a','AO':'o','AW':'au','AY':'ai','EH':'e','ER':'er','EY':'ei','IH':'i','IY':'i','OW':'ou','OY':'oi','UH':'u','UW':'u','B':'p','CH':'dc','D':'d','DH':'t','F':'f','G':'k','HH':'','JH':'dc','K':'k','L':'n','M':'p','N':'n','NG':'k','P':'p','R':'r','S':'s','SH':'c','T':'d','TH':'t','V':'f','W':'u','Y':'i','Z':'s','ZH':'c'}
# p=PP f=FF t=TH d=DD k=kk c=CH s=SS n=nn r=RR a e i o u
D={}
for l in open('cmudict.dict',encoding='utf-8'):
    w=l.split('#')[0].split()
    if '(' in w[0] or not w[0].isalpha(): continue
    s=''
    for x in w[1:]:
        b=x.rstrip('012'); s+=A[b]
    q=''
    for ch in s:
        if not q or q[-1]!=ch: q+=ch
    D[w[0]]=q
W=sorted(D); random.seed(1); random.shuffle(W); test=W[:3000]; tr=W[3000:]
# EM: each letter gives 0..3 mouths
P=collections.defaultdict(lambda:0.01)
def align(w,s,soft=False):
    n,m=len(w),len(s); B=[[-1e9]*(m+1) for _ in range(n+1)]; K=[[0]*(m+1) for _ in range(n+1)]; B[0][0]=0
    for i in range(n):
        for j in range(m+1):
            if B[i][j]<-1e8: continue
            for k in range(0,4):
                if j+k>m: break
                v=B[i][j]+math.log(P[w[i],s[j:j+k]])-(0.7*max(0,k-1))
                if v>B[i+1][j+k]: B[i+1][j+k]=v; K[i+1][j+k]=k
    if B[n][m]<-1e8: return None
    r=[];j=m
    for i in range(n,0,-1): k=K[i][j]; r.append(s[j-k:j]); j-=k
    return r[::-1]
for w in tr[:0]: pass
C0=collections.Counter()
for w in tr:
    for i,c in enumerate(w):
        j=round(i*len(D[w])/len(w))
        for k in range(max(0,j-1),min(len(D[w]),j+2)): C0[c,D[w][k]]+=1
        C0[c,'']+=1
def setp(C):
    T=collections.Counter()
    for (c,x),v in C.items(): T[c]+=v
    P.clear()
    for (c,x),v in C.items(): P[c,x]=v/T[c]
P.default_factory=lambda:1e-5
setp(C0)
for it in range(6):
    C=collections.Counter()
    for w in (tr if it>3 else tr[:30000]):
        a=align(w,D[w])
        if a:
            for c,x in zip(w,a): C[c,x]+=1
    setp(C)
def ctx(w,i):
    p='^'+w+'$'; i+=1
    c=p[i]; g=lambda a:p[a] if 0<=a<len(p) else '.'
    return [c, c+g(i+1), g(i-1)+c+g(i+1), g(i-1)+c+g(i+1)+g(i+2), g(i-2)+g(i-1)+c+g(i+1)+g(i+2)]
lv=[collections.defaultdict(collections.Counter) for _ in range(5)]
for w in tr:
    a=align(w,D[w])
    if a:
        for i in range(len(w)):
            for L,k in enumerate(ctx(w,i)): lv[L][k][a[i]]+=1
def build(minc,levels=4):
    R={}
    for L in range(levels):
        for k,c in lv[L].items():
            best,n=c.most_common(1)[0]
            if L==0: R[L,k]=best; continue
            up=None
            # what the shorter contexts would say
            sub=k if L==1 else (k[1:] if L==2 else k[:3] if L==3 else k[1:])
            kk=[k[0]] if L==1 else [k[1:3],k[1]] if L==2 else [k[:3],k[1:3],k[1]] if L==3 else [k[1:],k[1:4],k[2:4],k[2]]
            for l2,k2 in zip(range(L-1,-1,-1),kk):
                if (l2,k2) in R: up=R[l2,k2]; break
            if up!=best and n-c[up]>=minc: R[L,k]=best
    return R
def say(R,w,levels=4):
    o=''
    for i in range(len(w)):
        c=ctx(w,i)
        for L in range(levels-1,-1,-1):
            if (L,c[L]) in R: o+=R[L,c[L]]; break
    q=''
    for ch in o:
        if not q or q[-1]!=ch: q+=ch
    return q
def dist(a,b):
    d=list(range(len(b)+1))
    for i,x in enumerate(a):
        e=[i+1]
        for j,y in enumerate(b): e.append(min(e[j]+1,d[j+1]+1,d[j]+(x!=y)))
        d=e
    return d[-1]
if __name__=='__main__':
    for lev,mc in((3,20),(4,20),(4,40),(4,80),(4,160),(5,40)):
        R=build(mc,lev); e=sum(dist(say(R,w,lev),D[w]) for w in test); t=sum(len(D[w]) for w in test)
        print(lev,mc,len(R),'rules, wrong mouths %.1f%%'%(100*e/t), 'chars',sum(len(k[1])+len(v)+1 for k,v in R.items()))
    R=build(80,4); print([(w,say(R,w),D[w]) for w in ('though','weather','beautiful','people','knight','question','hello','station')])
    R=build(40,4); o=' '.join(sorted(k[1]+':'+v for k,v in R.items())); print(len(o))
    P2='../../source/GMLipSync_gml/scripts/GMLipSync_rules/GMLipSync_rules.gml'
    L=[o[i:i+150] for i in range(0,len(o),150)]
    open(P2,'w',encoding='utf-8',newline='\n').write('// How English letters sound. Made by tools/train/letters.py from the CMU Pronouncing Dictionary (see LICENSE-THIRD-PARTY.txt). Don\'t change it by hand.\n\n/// "letters:mouths" for a letter between its neighbours; ^ is the start of a word, $ the end\nfunction __lipsync_english_rules() {\n\treturn '+'\n\t\t+ '.join('"%s"'%x for x in L)+';\n}\n')
