# 配樂與音效：全部以 numpy 合成（160 BPM，D 小調／平調子）
import numpy as np,json,re,soundfile as sf
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
import os;D=os.path.dirname(os.path.abspath(__file__));VOD=os.environ.get('VO',D+'/vo')
SR=48000;src=open(D+'/../src/timeline.js').read();VO=json.loads(re.search(r'VO=(\[.*?\]);',src).group(1));DUR=109.5
N=int(DUR*SR);BT=.375;R=np.random.default_rng(7)
def bus():return np.zeros((N,2),np.float32)
drums,mus,fx,vox=bus(),bus(),bus(),bus()
def put(b,x,t,g=1,pan=0):
    i=int(t*SR);x=np.asarray(x,np.float32)
    if x.ndim==1:x=np.stack([x*np.sqrt((1-pan)/2)*1.41,x*np.sqrt((1+pan)/2)*1.41],1)
    if i<0:x=x[-i:];i=0
    n=min(len(x),N-i)
    if n>0:b[i:i+n]+=x[:n]*g
T=lambda d:np.arange(int(d*SR))/SR
def filt(x,f,k,o=2):return sosfilt(butter(o,f,k,fs=SR,output='sos'),x,axis=0)
nz=lambda d:R.standard_normal(int(d*SR))
hz=lambda m:440*2**((m-69)/12)
def fade(x,a=.003,r=.02):
    n=len(x);e=np.ones(n);A,B=int(a*SR),int(r*SR);e[:A]=np.linspace(0,1,A);e[-B:]*=np.linspace(1,0,B);return x*e
def kick(d=.42):t=T(d);return np.tanh(2.6*np.sin(2*np.pi*(46*t+ 150*(1-np.exp(-t*34))/34))*np.exp(-t*8))+.35*filt(nz(d),2500,'high')*np.exp(-t*220)
def snare(d=.32):t=T(d);return np.tanh(1.6*(filt(nz(d),[900,9000],'band')*np.exp(-t*17)*.8+np.sin(2*np.pi*(185*t+6*(1-np.exp(-t*40))))*np.exp(-t*22)*.9))
def hat(d=.05):t=T(d);return filt(nz(d),8000,'high')*np.exp(-t*75)
def taiko(f=62,d=1.3):t=T(d);return np.tanh(2*np.sin(2*np.pi*(f*t+f*.9*(1-np.exp(-t*20))/20))*np.exp(-t*4.2)+.5*filt(nz(d),[150,1200],'band')*np.exp(-t*38))
def pluck(m,d=1.4,b=.5):
    f=hz(m);n=int(SR/f);t=int(d*SR);y=np.zeros(t);buf=filt(R.uniform(-1,1,n),min(9000,f*14),'low',1)
    # Karplus-Strong（逐週期向量化）
    for i in range(0,t,n):
        s=buf[:min(n,t-i)];y[i:i+len(s)]=s;buf=.996*(b*buf+(1-b)*np.roll(buf,1))
    return fade(y/ (abs(y).max()+1e-9),.001,.05)
def saw(f,d,det=(.994,1,1.006)):t=T(d);return sum(2*((f*k*t+R.random())%1)-1 for k in det)/len(det)
def bass(m,d,dr=3.2):
    f=hz(m);t=T(d);x=saw(f,d,(1,1.004))*.6+np.sin(2*np.pi*f*t);x=np.tanh(dr*x)*np.exp(-t*1.2);return fade(filt(x,1100,'low'),.004,.03)
def pad(ms,d,a=.6,cut=1500):
    out=np.zeros((int(d*SR),2))
    for m in ms:
        for c in range(2):out[:,c]+=saw(hz(m),d,(.993,.998,1.003,1.008))
    out=filt(out,cut,'low');t=T(d)[:,None];return out/len(ms)*np.minimum(1,t/a)*np.minimum(1,(d-t)/min(.8,d/3))
def choir(ms,d,a=.5):
    x=pad(ms,d,a,5000);return sum(filt(x,[f*.88,f*1.12],'band')*g for f,g in ((620,1),(1080,.6),(2600,.25)))*2.4
def boom(d=3.2):t=T(d);x=np.tanh(3*np.sin(2*np.pi*(30*t+70*(1-np.exp(-t*7))/7))*np.exp(-t*1.7));n=filt(nz(d),900,'low')*np.exp(-t*3)*2.4;return x+n+filt(nz(d),[1500,8000],'band')*np.exp(-t*24)*.6
def hitS(d=.5):t=T(d);return np.tanh(2.4*(np.sin(2*np.pi*(58*t+120*(1-np.exp(-t*30))/30))*np.exp(-t*10)+filt(nz(d),[300,5200],'band')*np.exp(-t*26)))
def clang(d=.9):t=T(d);x=sum(np.sin(2*np.pi*f*t+i)*np.exp(-t*(6+i*2.2))/(1+i*.4) for i,f in enumerate((1870,2714,3391,4630,5902,7420)));return (x*.3+filt(nz(d),5000,'high')*np.exp(-t*60)*.5)
def whoosh(d=.4,lo=500,hi=5200,up=True):
    x=nz(d);t=np.linspace(0,1,len(x));o=np.zeros(len(x));K=8
    for k in range(K):
        c=lo*(hi/lo)**((k+.5)/K);p=(k+.5)/K if up else 1-(k+.5)/K;o+=filt(x,[c*.75,c*1.33],'band')*np.exp(-((t-p)*5)**2)
    return o*np.sin(np.pi*t)**.6*1.7
def riser(d):t=T(d);u=t/d;return whoosh(d,300,9000)*u*1.2+np.sin(2*np.pi*(80*t+260*t**3/(3*d*d)))*u**2*.25
def thunder(d=1.2):t=T(d);x=filt(nz(d),[200,7000],'band');g=np.repeat(R.random(int(d*60)+1)>.55,SR//60)[:len(x)];return np.tanh(x*g*np.exp(-t*4.5)*2)
def heart():t=T(.5);b=lambda s:np.where(t>s,np.sin(2*np.pi*50*(t-s))*np.exp(-np.maximum(t-s,0)*16),0);return (b(0)+.7*b(.22))*1.5
ir=np.stack([filt(nz(2.6),[180,6500],'band')*np.exp(-T(2.6)*2.6) for _ in range(2)],1);ir/=np.sqrt((ir**2).sum(0))
rev=lambda x:np.stack([fftconvolve(x[:,c],ir[:,c])[:len(x)] for c in range(2)],1)
# ── 序章 0–16.5 ──
put(mus,pad([26,38,45],17,2,500),0,.42);put(mus,choir([50,53,57],8.5,2.5),4,.16);put(mus,choir([50,56,57,62],5,1.5),11.5,.2)
for t,m in [(1.2,74),(2.7,69),(3.9,70),(5.4,65),(6.9,62),(7.6,69),(9,70),(9.9,69),(13.6,74),(14.3,75),(15,81)]:put(mus,pluck(m,2.4),t,.3,R.uniform(-.4,.4))
for t in (0,3.75,7,10.5,13.5,15,15.75):put(drums,taiko(),t,.55)
put(fx,riser(2.6),13.9,.5)
put(fx,boom(),16.875,.95);put(drums,taiko(50,2),16.875,.8);put(fx,clang(1.6),16.875,.25)
put(mus,pad([26,38,45,50],7.4,.4,650),16.9,.4)
for i in range(12):put(drums,taiko(70,.6),19.5+i*BT,.2+.035*i,(-1)**i*.35)
for i in range(16):put(drums,snare(),22.5+i*BT/4,.05+.022*i)
put(fx,riser(3),21,.55);put(fx,whoosh(1.4,200,2600),20,.5);put(fx,clang(1.4),21.75,.35)
# ── 戰鬥段 ──
CH=[(26,[50,57,62,65]),(26,[50,57,62,65]),(22,[46,53,58,62]),(24,[48,55,60,64]),(26,[50,57,62,65]),(29,[53,57,60,65]),(31,[55,58,62,67]),(33,[57,61,64,69])]
RF=[74,None,75,74,None,69,70,None,74,75,79,None,75,74,70,69]
def battle(t0,t1,lv=1,hi=0):
    n=int(round((t1-t0)/1.5))
    for b in range(n):
        s=t0+b*1.5;r,ch=CH[b%8]
        put(mus,pad(ch,1.6,.03,2600),s,.17*lv);
        if hi:put(mus,choir([c+12 for c in ch],1.6,.05),s,.2*lv)
        for k in ((0,2.5,3,3.5) if hi else (0,2.5)):put(drums,kick(),s+k*BT,.85*lv)
        put(drums,kick(),s+1.5*BT,.6*lv);
        for k in (1,3):put(drums,snare(),s+k*BT,.62*lv)
        for k in range(16):put(drums,hat(.05 if k%4 else .09),s+k*BT/4,(.2 if k%4==2 else .11)*lv,.25*(-1)**k)
        for k in (0,.75,1.5,2,2.75,3.25):put(mus,bass(r+(12 if k==2.75 else 0),.26),s+k*BT,.36*lv)
        for k in range(16):
            m=RF[(k+b*3)%16]
            if m:put(mus,pluck(m+(12 if hi and b%2 else 0),.6),s+k*BT/4,.24*lv,.4*np.sin(k))
        if b%4==3:
            for k in range(6):put(drums,taiko(90-k*7,.5),s+(2.5+k*.25)*BT,.4*lv,.5-k*.2)
battle(24,36);battle(63,69,1.05,1)
put(mus,pad([26,33,38,44,45],3.2,.2,900),36,.45);put(fx,riser(2.9),36.1,.8)
# ── 永晝 39–54 ──
put(fx,boom(4),39,.9);put(mus,choir([62,69,74,78,81],8,.3),39,.36);put(mus,pad([38,50,57,62],8,.5,1800),39,.26)
for i in range(16):put(mus,pluck([86,81,78,74][i%4],1.8),39.4+i*.47,.13,.6*(-1)**i)
for i in range(12):put(fx,whoosh(.24,900,7000,False),46.5+i*.1-.02,.35,R.uniform(-.6,.6));put(fx,hitS(.35),46.72+i*.1,.3,R.uniform(-.5,.5))
put(mus,pad([25,37,44],4.8,.6,500),46.5,.42);put(fx,boom(2.5),47.1,.55)
for i in range(3):put(fx,heart(),51+i,.85)
put(mus,pluck(69,3),51.4,.22);put(mus,pluck(62,3),53,.22)
put(mus,pad([26,33,38,41,45],3.6,2.4,1600),53.6,.5);put(fx,riser(3),54,.8)
for i in range(24):put(drums,taiko(66,.5),54+i*BT/3,.08+.02*i,.4*(-1)**i)
# ── 朔夜 ──
put(fx,boom(),57,.8);put(mus,choir([50,57,62,65],3.4,.2),57,.32);put(mus,pad([26,38],3.2,.1,700),57,.4)
for i in range(6):put(fx,thunder(.8),57+i*.5,.22,R.uniform(-.7,.7))
put(fx,riser(1.4),58.5,.6);put(fx,boom(4),60,.95);put(fx,boom(3),61.3,.9);put(fx,thunder(),61.3,.5)
put(mus,choir([57,62,65,69],3,.05),60,.4);put(mus,pad([26,38,45],3,.05,1200),60,.45)
for i in range(16):put(drums,snare(),61.5+i*1.5/16,.08+.03*i)
# ── 對打音效 ──
def fight(t0,ds,big=()):
    t=t0
    for i,d in enumerate(ds):
        put(fx,whoosh(.2,700,6500),t-.03,.5,R.uniform(-.5,.5));put(fx,hitS(),t+.085,.8 if i in big else .55)
        put(fx,clang(.7),t+.085,.3,R.uniform(-.4,.4))
        if i in big:put(fx,boom(1.4),t+.085,.45)
        t+=d*BT
fight(28.5,[2,1,1,2,1,1,2],(0,2,6));fight(63,[2,1,1,1,1,2,1,1,1,2],(0,4,8,9))
put(fx,whoosh(1.2,300,5000),24,.6);put(fx,whoosh(.35,900,9000),25.5,.9);put(fx,clang(1.8),25.8,.6);put(fx,hitS(),25.8,.7);put(fx,boom(2.4),26.2,.55)
put(fx,boom(1.6),27,.4);put(fx,hitS(),34.54,1);put(fx,boom(2),34.54,.85)
for i in range(3):put(fx,boom(1.2),34.95+i*.3,.6)
# ── 決拳 69–75 ──
put(mus,pad([26,33,38],3,1,700),69,.5);put(fx,riser(2.95),69.05,.9)
for i in range(5):put(fx,heart(),69+i*.6,.9)
put(fx,boom(4),72,1.15);put(fx,hitS(.7),72,1);put(fx,thunder(1.6),72,.7);put(fx,thunder(1),72.5,.4)
put(mus,choir([50,53,57,62,65],3,.02),72,.42)
put(fx,whoosh(.45,300,4000),73.5,.7);put(fx,boom(2.6),73.92,.9);put(fx,clang(1.6),73.92,.3)
# ── 月蝕 75–87 ──
put(mus,pad([25,37,44,49],3.2,.5,600),75,.42);put(mus,choir([49,56,61],3.2,1),75,.2)
put(mus,pad([26,33,38,45,50],3,1.6,2000),78,.42);put(fx,riser(2.7),78,.6)
for i in range(3):put(drums,taiko(50,1.6),78+i,.6)
put(mus,np.stack([np.sin(2*np.pi*f*T(4))*np.minimum(1,T(4)/1.5)*np.minimum(1,(4-T(4))/.6) for f in (1174.7,1177.2)],1),81,.035)
put(mus,choir([62,69,74],3.7,2),81.1,.12)
put(fx,boom(4),84.75,1.1);put(mus,choir([50,57,62,65,69,74],2.6,.03),84.75,.5);put(mus,pad([26,38,45,50],2.6,.03,2600),84.75,.4);put(fx,riser(2),85,.7)
for i in range(6):put(fx,thunder(.7),84.8+i*.33,.3,R.uniform(-.8,.8))
# ── 餘韻 87–102 ──
put(fx,filt(nz(7),[250,900],'band')*np.sin(np.pi*T(7)/7),87,.05)
for t,m in [(87.4,74),(88.5,69),(89.6,70),(90.3,69),(91.6,62),(93.15,65),(94.1,69)]:put(mus,pluck(m,3),t,.3)
for b,(ch,ms) in enumerate([([46,53,62,65],[77,74,70]),([48,55,64,67],[79,76,72]),([50,57,62,66],[81,78,74]),([50,57,62,66],[86,81,78])]):
    s=94.5+b*1.875;put(mus,pad(ch,2.6,.7,1500),s,.36);put(mus,choir(ch,2.6,.8),s,.14)
    for i in range(6):put(mus,pluck(ms[i%3],2.2),s+i*.3125,.2,.5*np.sin(i))
for i in range(40):put(fx,np.sin(2*np.pi*R.uniform(2500,5500)*T(.25))*np.exp(-T(.25)*22),95.5+i*.07+R.uniform(0,.05),.022,R.uniform(-.9,.9))
# ── 尾聲 ──
put(mus,np.sin(2*np.pi*55*T(3.5))*np.minimum(1,T(3.5)/2),102,.22);put(fx,riser(.7),105.05,.6);put(fx,boom(3.2),105.75,1.05);put(mus,choir([50,56,62,68],1,.02),105.75,.4);put(drums,taiko(46,2.6),106.5,.7)
# ── 配音 ──
for id,t in VO:
    x,sr=sf.read(f'{VOD}/{id}.wav');n0=len(x)/sr;w=id[0]
    x=filt(resample_poly(x,SR,sr),70,'high')
    if w=='y': # 曜：保持長度降低音高，疊一層低八度
        def shift(x,r):
            y=np.interp(np.arange(0,len(x),r),np.arange(len(x)),x);L=int(.05*SR);H=L//2;out=np.zeros(len(x)+2*L);wn=np.hanning(L);pos=0;prev=None
            while pos<len(x):
                c=int(pos/len(x)*max(1,len(y)-L-1));best=c
                if prev is not None:
                    ref=out[pos:pos+H];S=range(max(0,c-400),min(len(y)-L,c+400),8);sc=[float(ref@(y[k:k+H]*wn[:H])) for k in S];best=list(S)[int(np.argmax(sc))] if sc else c
                seg=y[best:best+L];out[pos:pos+len(seg)]+=seg*wn[:len(seg)];prev=best;pos+=H
            return out[:len(x)]
        x=shift(x,.84)+.35*filt(shift(x,.5),500,'low')
    x=np.tanh(x/(np.sqrt((x**2).mean())*7)*1.5)*.8
    y=np.zeros((len(x)+int(1.8*SR),2));y[:len(x)]=x[:,None];wet=rev(y)
    y=y+wet*{'n':.10,'s':.14,'y':.32}[w];put(vox,y,t,.80)
env=np.sqrt(np.convolve((vox**2).mean(1),np.ones(4800)/4800,'same'));duck=1-.72*np.clip(env/.05,0,1);duck=np.convolve(duck,np.ones(3600)/3600,'same')[:,None]
mus=mus+.30*rev(mus);fx=fx+.14*rev(fx);m=(mus*.8+drums*.6)*duck+fx*.55*(1-(1-duck)*.85)
# 82 秒全蝕前的留白
m=filt(m,28,'high')+vox;m=m/np.percentile(abs(m),99.7)*.72;m=np.tanh(m*1.15)/np.tanh(1.15*1.05)
f=int(1.2*SR);m[-f:]*=np.linspace(1,0,f)[:,None];m*=.93/abs(m).max()
sf.write(D+'/../out/mix.wav',m.astype(np.float32),SR);print('peak',abs(m).max(),'vox/bed dB',[ (id,round(float(20*np.log10(np.sqrt((vox[int(t*SR):int((t+1)*SR)]**2).mean())/ (np.sqrt((((mus*.8+drums*.6)*duck+fx*.55*(1-(1-duck)*.85))[int(t*SR):int((t+1)*SR)]**2).mean())+1e-9))),1)) for id,t in VO])
