"""voices.py: the voices of the demo, made by a computer (Piper voices joe: CC0, kristin: public domain, davefx: CC0)"""
import os; import synth as S, numpy as np, wave, json, onnxruntime as ort
O='../../source/GMLipSync_gml/datafiles/voice/'; os.makedirs(O,exist_ok=True)
S.ort.set_seed(4)
import scipy.signal as sig
keep={}
def full(v,ph,speed):
    r=v.r; v2=[]
    old=S.resample_poly
    S.resample_poly=lambda a,g,h:(v2.append(a),old(a,g,h))[1]
    p,l=v.say(ph,0,speed); S.resample_poly=old; return v2[0],l
def out(n,a,r):
    a=a/max(1e-6,np.abs(a).max())*0.85; e=np.abs(a)>0.01; i=np.where(e)[0]; a=a[max(0,i[0]-int(r*.08)):i[-1]+int(r*.12)]
    w=wave.open(O+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(r); w.writeframes((a*32767).astype(np.int16).tobytes()); w.close(); print(n,round(len(a)/r,2),'s')
J=S.Voice('en_US-joe-medium'); K=S.Voice('en_US-kristin-medium'); D=S.Voice('es_ES-davefx-medium')
T=[(J,'moss_1',"Good evening, and welcome to radio moon! I'm moss."),(K,'plum_1',"And I'm plum. Tonight, we ask a very big question."),(J,'moss_2',"How do our mouths know what we are saying?"),
(K,'plum_2',"Nobody drew them, moss. They listen to our voices."),(J,'moss_3',"Oh! So if I say, bubble, bubble, bubble."),(K,'plum_3',"Then your lips meet, every time. Beautiful!"),
(J,'moss_4',"Wow! Fish, shoes, moon!"),(K,'plum_4',"Stay with us. We will be back after the music.")]
for v,n,t in T:
    ph=S.en(t); assert ph,t
    a,l=full(v,ph,1.0); out(n,a,v.r)
a,l=full(D,S.es("Buenas noches, amigos. La boca se mueve con la voz, en cualquier idioma."),1.0); out('luna_es',a,D.r)
