import json,sys,numpy as np,soundfile as sf
from tts import mk,cc
t=mk(); V={'N':(72,1.0),'Y':(88,1.0),'S':(25,0.98)}
L=json.load(open('script.json'))
for k,(id,w,tx) in enumerate(L):
  if k%2!=int(sys.argv[1]): continue
  s,sp=V[w]; a=t.generate(cc.convert(tx).replace('妳','你'),sid=s,speed=sp); x=np.array(a.samples)
  i=np.where(abs(x)>.012)[0]; x=x[max(0,i[0]-400):i[-1]+1800]; x/=abs(x).max()*1.1
  sf.write(f'vo/{id}.wav',x,a.sample_rate)
