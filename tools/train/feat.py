"""What the net sees, made as the GML will make it. 16 kHz, a step of 10 ms, 16 ms windows (Hamming), 256-point spectrum -> 20 bands, logarithm"""
import numpy as np
SR=16000;HOP=160;WIN=256;NF=256;NB=18
def mel(f): return 2595*np.log10(1+f/700)
def bands():
    e=np.linspace(mel(80),mel(7600),NB+2); hz=700*(10**(e/2595)-1); b=hz/SR*NF; M=np.zeros((NB,NF//2+1))
    for i in range(NB):
        for k in range(NF//2+1):
            M[i,k]=max(0,min((k-b[i])/(b[i+1]-b[i]),(b[i+2]-k)/(b[i+2]-b[i+1])))
        M[i]/=M[i].sum()
    return M.astype(np.float32)
M=bands(); H=np.hamming(WIN).astype(np.float32)
def logmel(pcm):
    """pcm float -1..1 -> [frames, NB]: the frame i is centred on the middle of the step i"""
    x=pcm-0.0; n=len(x)//HOP; p=np.pad(x,(WIN//2-HOP//2,WIN)); ix=np.arange(WIN)[None]+HOP*np.arange(n)[:,None]
    x=np.append(p[0],p[1:]-0.95*p[:-1])
    F=np.abs(np.fft.rfft(x[ix]*H,NF))**2
    return np.log(F.astype(np.float32)@M.T+1e-7)
