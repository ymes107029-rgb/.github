import sherpa_onnx,json,sys,numpy as np,soundfile as sf,opencc
d='tts/kokoro-multi-lang-v1_1/'
def mk():
  return sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(kokoro=sherpa_onnx.OfflineTtsKokoroModelConfig(model=d+'model.onnx',voices=d+'voices.bin',tokens=d+'tokens.txt',data_dir=d+'espeak-ng-data',dict_dir=d+'dict',lexicon=d+'lexicon-us-en.txt,'+d+'lexicon-zh.txt'),num_threads=2)))
cc=opencc.OpenCC('t2s')
def f0(x,sr):
  o=[]
  for i in range(0,len(x)-1200,600):
    w=x[i:i+1200]
    if np.sqrt((w**2).mean())<.03: continue
    a=np.correlate(w,w,'full')[1199:]; lo,hi=sr//400,sr//60; k=lo+a[lo:hi].argmax()
    if a[k]>.5*a[0]: o.append(sr/k)
  return (np.median(o),np.std(o)) if o else (0,0)
if __name__=='__main__':
  t=mk(); part=int(sys.argv[1]); 
  for sid in range(3,103):
    if sid%2!=part: continue
    if (sid<58 and sid%6>1): continue
    a=t.generate(cc.convert('在永晝之中，萬物無影。沒有影子，她就沒有刀。'),sid=sid,speed=1.0); x=np.array(a.samples); m,s=f0(x,a.sample_rate); print(sid,round(len(x)/a.sample_rate,2),round(m),round(s),flush=True)
