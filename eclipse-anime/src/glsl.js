const VS=`#version 300 es
in vec2 p;out vec2 v;void main(){v=p*.5+.5;gl_Position=vec4(p,0,1);}`;
const LIB=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform float uT;uniform int uM;uniform vec4 A,B,C;
#define TAU 6.2831853
float h1(float n){return fract(sin(n*127.1+3.7)*43758.5453);}
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*ns(p);p=mat2(1.6,1.2,-1.2,1.6)*p+7.3;a*=.5;}return s;}
float stars(vec2 p,float d){vec2 i=floor(p*d),f=fract(p*d)-.5;float k=h2(i);vec2 q=(vec2(h2(i+3.1),h2(i+8.7))-.5)*.7;return smoothstep(.16,.0,length(f-q))*step(.86,k)*(k-.8)*5.*(.7+.3*sin(uT*3.+k*90.));}
vec3 sunC(vec2 p,float r,float k){float d=length(p)/r;vec3 c=vec3(0);float a=atan(p.y,p.x);
 if(d<1.){float z=sqrt(1.-d*d);vec2 q=p/r/(z+.35);float n=fbm(q*4.+uT*.08),m=fbm(q*9.-uT*.12+n*2.);float f=n*.6+m*.6;
  c=mix(vec3(.75,.06,.0),vec3(1.,.42,.05),smoothstep(.35,.62,f));c=mix(c,vec3(1.,.9,.55),smoothstep(.6,.86,f));c*=.7+.6*(1.-z);c+=vec3(1.,.35,.05)*pow(1.-z,3.);}
 float cr=exp(-max(d-1.,0.)*2.2)*step(1.,d);float st=fbm(vec2(a*5.,d*1.5-uT*.35))*.9+.4;c+=vec3(1.,.36,.08)*cr*st*1.1;c+=vec3(1.,.5,.15)*.02/(abs(d-1.)+.02);return c*k;}
// 街道峽谷：A=(camx,camy,camz,yaw) B=(pitch,roll,夜0/日1,fov)
vec3 street(vec2 u){float cr=cos(B.y),sr=sin(B.y);u=mat2(cr,-sr,sr,cr)*u;vec3 rd=normalize(vec3(u*B.w,1.));float cp=cos(B.x),sp=sin(B.x);rd.yz=mat2(cp,-sp,sp,cp)*rd.yz;float cy=cos(A.w),sy=sin(A.w);rd.xz=mat2(cy,sy,-sy,cy)*rd.xz;
 vec3 ro=A.xyz;float day=B.z;vec3 fog=mix(vec3(.05,.09,.2),vec3(1.,.36,.1),day);
 vec2 sp2=vec2(rd.x,rd.y-.12)/max(rd.z,.05);vec3 sky=mix(fog,mix(vec3(.01,.02,.07),vec3(.32,.02,.04),day),smoothstep(-.05,.9,rd.y));
 if(rd.z>.0){float dd=length(sp2);if(day>.5){sky+=sunC(sp2,.34,1.);}else{sky+=vec3(.5,.8,1.)*(smoothstep(.2,.19,dd)-smoothstep(.2,.19,length(sp2-vec2(.05,.03)))*.95)+vec3(.1,.3,.6)*exp(-dd*3.);}}
 sky+=stars(rd.xy*3.,30.)*(1.-day);
 vec3 c=sky;float best=1e9;
 float tg=rd.y<0.?-ro.y/rd.y:1e9;float tw=(rd.x>0.?7.-ro.x:-7.-ro.x)/rd.x;
 if(tw>0.&&tw<tg){vec3 q=ro+rd*tw;float bl=floor(q.z/9.),hh=16.+34.*h1(bl+(rd.x>0.?50.:0.));if(q.y<hh){best=tw;vec2 w=vec2(q.z/(.8+.7*h1(bl*5.)),q.y/(1.3+.9*h1(bl*7.))),i=floor(w),f=fract(w);float win=step(.18,f.x)*step(f.x,.82)*step(.25,f.y)*step(f.y,.8);float e=step(.04,fract(q.z/9.));
   vec3 wall=mix(vec3(.02,.035,.08),vec3(.12,.02,.03),day)*(.6+.5*h1(bl*3.));float k=h2(i+bl);
   vec3 wl=day>.5?mix(vec3(.2,.03,.03),vec3(1.,.5,.2),pow(k,3.))*1.0:mix(vec3(.02,.05,.1),vec3(.35,.75,1.),step(.72,k));c=mix(wall,wl,win*e);
   c+=mix(vec3(.05,.15,.3),vec3(.9,.25,.06),day)*smoothstep(.12,.0,f.y)*.35;}}
 if(best>1e8&&tg<400.){best=tg;vec3 q=ro+rd*tg;float ln=step(abs(q.x),.12)*step(.5,fract(q.z/5.))+step(abs(abs(q.x)-5.),.06);c=mix(vec3(.02,.03,.07),vec3(.1,.02,.03),day)*(.7+.5*ns(q.xz*3.));c+=ln*mix(vec3(.3,.5,.7),vec3(1.,.5,.25),day)*.6;c+=fog*exp(-abs(q.x)*.45)*.7*(.6+.6*ns(vec2(q.x*4.,q.z*.4)));}
 if(best<1e8)c=mix(c,fog*1.15,1.-exp(-best*.013));return c;}
vec3 daySky(vec2 u){float d=length(u-vec2(0,.16));vec3 c=mix(vec3(1.,.93,.78),vec3(.98,.55,.22),smoothstep(.0,1.3,d));c=mix(c,vec3(.62,.12,.05),smoothstep(.9,1.7,d)*.8);
 vec2 q=u-vec2(0,.16);float a=atan(q.y,q.x);
 // 太陽之眼
 float r=.27;float e=length(q);float ir=smoothstep(r,r-.006,e);vec3 ic=mix(vec3(1.,.75,.15),vec3(.8,.1,.02),smoothstep(.08,.27,e+.05*fbm(vec2(a*12.,e*8.))));ic=mix(ic,vec3(.05,.0,.0),smoothstep(.012,.0,abs(q.x)-.045*sqrt(max(0.,1.-pow(q.y/.21,2.)))));
 c=mix(c,ic*1.05,ir*A.x);c+=vec3(1.,.8,.4)*.012/(abs(e-r)+.012)*A.x;
 for(int i=0;i<4;i++){float fi=float(i),R=.36+fi*.13,n=12.+fi*8.,aa=a+uT*(.12+.05*fi)*(mod(fi,2.)<.5?1.:-1.);float s=fract(aa/TAU*n);float ring=smoothstep(.004,.0,abs(e-R)-.0015);float bl=step(abs(s-.5),.16*(1.-clamp((e-R)/.09,0.,1.)))*step(R,e)*step(e,R+.09);c=mix(c,vec3(.55,.09,.03),clamp(ring+bl,0.,1.)*.85*smoothstep(fi*.2,fi*.2+.3,A.x));}
 float ry=pow(.5+.5*sin(a*24.+uT*.4),6.);c+=vec3(1.,.75,.4)*ry*.14*smoothstep(.2,1.4,e);return c;}
vec3 dayW(vec2 u){float hz=-.17+A.y;if(u.y>hz)return daySky(u);float z=.32/(hz-u.y);vec2 g=vec2(u.x*z,z);vec3 s=daySky(vec2(u.x+.01*sin(z*30.+uT*2.),2.*hz-u.y));float d=length(vec2(g.x,g.y-2.4));float ring=smoothstep(.05,.0,abs(fract(d*1.6-uT*.25)-.5)*.5/ (1.+z*.2));
 vec3 c=mix(vec3(1.,.9,.76),s,.55);c-=vec3(.25,.42,.5)*ring*.35*exp(-z*.12);c=mix(c,vec3(1.,.8,.5),1.-exp(-z*.05));return c;}
vec3 nightSky(vec2 u){vec2 q=u-vec2(0,.2);float e=length(q),n=fbm(u*2.2+vec2(uT*.03,0.)),m=fbm(u*4.+n*2.-uT*.05);vec3 c=mix(vec3(.004,.008,.03),vec3(.03,.10,.27),smoothstep(.3,.8,n))+vec3(.04,.22,.4)*pow(m,3.)*1.6;
 c+=stars(u,26.)*vec3(.7,.9,1.)+stars(u+4.,50.)*vec3(.6,.8,1.)*.7;
 float r=.3*A.x;float disc=smoothstep(r,r-.005,e);c=mix(c,vec3(.0,.002,.01),disc);
 float cres=disc*(1.-smoothstep(r*.98,r*.98-.02,length(q-vec2(.035,.03))));c+=vec3(.75,.95,1.)*cres*1.3;c+=vec3(.2,.7,1.)*.010/(abs(e-r)+.008)*step(.01,A.x);
 return c;}
vec3 nightW(vec2 u){float hz=-.17+A.y;if(u.y>hz)return nightSky(u);float z=.32/(hz-u.y);vec2 g=vec2(u.x*z,z);float d=length(vec2(g.x,g.y-2.4)),w=sin(d*14.-uT*3.)*exp(-d*.35);vec3 s=nightSky(vec2(u.x+w*.012+.006*sin(z*40.+uT*3.),2.*hz-u.y+w*.02));return s*.7+vec3(.1,.45,.7)*pow(max(w,0.),6.)*.5+vec3(.02,.08,.16)*exp(-(hz-u.y)*14.);}
vec3 eclipse(vec2 u){vec2 q=u-A.xy;float r=A.z,e=length(q),a=atan(q.y,q.x);vec3 c=vec3(.004,.006,.018);c+=stars(u,22.)*vec3(.8,.9,1.)*smoothstep(r*1.4,r*3.,e);
 float s=fbm(vec2(a*2.6+3.,e*1.2-uT*.05)),s2=fbm(vec2(a*9.,e*2.-uT*.12));float cor=exp(-(e-r)/r*1.6)*(.35+1.5*pow(s,2.)+.8*pow(s2,3.))*step(r,e);
 c+=mix(vec3(.55,.8,1.),vec3(1.,.93,.82),exp(-(e-r)/r*3.))*cor*1.2;c+=vec3(1.,.25,.2)*.0025/(abs(e-r)+.003)*(.4+pow(s2,2.)*3.);
 c=mix(c,vec3(0),smoothstep(r+.002,r-.002,e));vec2 dd=q-r*vec2(cos(.8),sin(.8));float g=length(dd);c+=vec3(1.,.97,.9)*(.012/(g*g+.0009))*.12*A.w;c+=vec3(.8,.9,1.)*A.w*.004/(abs(dd.y)+.004)*exp(-abs(dd.x)*3.);return c;}
// 日蝕進行：C.x=月位移
vec3 partial(vec2 u){vec2 q=u-A.xy;vec3 day=mix(vec3(1.,.42,.12),vec3(.35,.03,.05),smoothstep(-.6,.8,u.y));day=mix(day,vec3(.05,.03,.09),C.y);vec3 c=day+sunC(q,A.z,1.);float m=length(q-vec2(C.x,C.x*.45));c=mix(c,mix(vec3(.02,.01,.03),vec3(.0),C.y),smoothstep(A.z*1.01,A.z*1.01-.004,m));c+=vec3(.3,.7,1.)*.0015/(abs(m-A.z*1.01)+.003)*.6;return c;}
void main(){vec2 u=(v-.5)*vec2(16./9.,1.);vec3 c=vec3(0);
 if(uM==0){c=mix(A.rgb,B.rgb,smoothstep(0.,1.,length(u-vec2(C.x,C.y))*C.z));}
 else if(uM==1){vec3 s=mix(vec3(1.,.42,.14),vec3(.22,.015,.03),smoothstep(-.5,.7,u.y));vec2 w=u+vec2(sin(u.y*60.+uT*5.),0.)*.0015*smoothstep(.1,-.4,u.y);c=s+sunC(w-A.xy,A.z,1.);float n=fbm(vec2(u.x*1.5+uT*.02,u.y*9.));c=mix(c,vec3(.45,.04,.03),smoothstep(.52,.8,n)*.6);}
 else if(uM==2)c=street(u);
 else if(uM==3)c=dayW(u);
 else if(uM==4)c=nightW(u);
 else if(uM==5){float j=(ns(vec2(u.y*9.,floor(uT*14.)))-.5)*.10+(ns(vec2(u.y*30.,floor(uT*14.)+9.))-.5)*.05;float e=u.x+u.y*.25+j-C.x;c=e<0.?nightW(u):dayW(u);c+=mix(vec3(.4,.9,1.),vec3(1.,.8,.5),step(0.,e))*.006/(abs(e)+.006);c+=vec3(1.)*exp(-abs(e)*110.);}
 else if(uM==6)c=eclipse(u);
 else if(uM==7){vec2 q=u-C.xy;float a=atan(q.y,q.x),d=length(q);float s=ns(vec2(a*26.,1./(d+.12)*2.-uT*C.z)),s2=ns(vec2(a*70.,1./(d+.1)*3.-uT*C.z*1.4));c=mix(A.rgb,B.rgb,smoothstep(.45,.85,s*.6+s2*.5));c=mix(c,A.rgb*.4,smoothstep(.5,.0,d)*C.w);}
 else if(uM==8){vec2 q=u;float n=fbm(q*2.+3.),band=exp(-pow(dot(q-vec2(0,.12),normalize(vec2(-.5,1.)))*2.6,2.));c=mix(vec3(.10,.16,.36),vec3(.008,.012,.05),smoothstep(-.4,.45,u.y));c+=band*(vec3(.18,.28,.6)*n+vec3(.5,.35,.6)*pow(fbm(q*5.),3.))*1.1*A.x;c+=(stars(u,24.)*1.3+stars(u+2.,44.)+stars(u+9.,75.)*.8*(.3+band))*A.x;
   vec2 m=u-A.yz;float r=.085;float k=smoothstep(r,r-.002,length(m))*(1.-smoothstep(r*.97,r*.97-.006,length(m-vec2(.032,.022))));c+=vec3(1.,.98,.9)*k*1.2+vec3(.35,.5,.8)*exp(-length(m)*9.)*.5;}
 else if(uM==10)c=partial(u);
 else if(uM==9){c=vec3(.95,.94,.915)-.05*fbm(v*vec2(900.,600.)*.3);}
 o=vec4(c,1);}`;
const FB=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform sampler2D a;uniform vec2 d;uniform int k;
void main(){if(k==0){vec3 c=texture(a,v).rgb;float l=max(c.r,max(c.g,c.b));o=vec4(c*smoothstep(.78,1.25,l),1);}else{vec3 c=texture(a,v).rgb*.196;c+=(texture(a,v+d*1.41).rgb+texture(a,v-d*1.41).rgb)*.297;c+=(texture(a,v+d*3.29).rgb+texture(a,v-d*3.29).rgb)*.105;o=vec4(c,1);}}`;
const FC=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform sampler2D bg,fg,gl;uniform float gk;
void main(){vec4 f=texture(fg,v);vec3 g=texture(gl,v).rgb;vec3 c=texture(bg,v).rgb;c=c*(1.-f.a)+f.rgb;o=vec4(c+g*gk,1);}`;
const FF=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform sampler2D s,b1,b2;uniform vec4 cam,zb,fl,mx;uniform float uT,ch,bl,vg,man;uniform int imp;
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 cm(vec2 u){vec2 p=(u-.5)*vec2(16./9.,1.);float c=cos(cam.z),s=sin(cam.z);p=mat2(c,-s,s,c)*p/cam.w;return p*vec2(9./16.,1.)+.5+cam.xy;}
vec3 smp(vec2 u){return texture(s,clamp(u,.001,.999)).rgb;}
void main(){vec2 u=cm(v);vec3 c;vec2 d=u-.5;vec2 z=(u-zb.xy);
 if(zb.z>.001){c=vec3(0);float j=h2(gl_FragCoord.xy)*.125;for(int i=0;i<8;i++){float k=(float(i)/8.+j)*zb.z;c+=smp(u-z*k);}c/=8.;}
 else if(ch>.0002){c=vec3(smp(u+d*ch).r,smp(u).g,smp(u-d*ch).b);}else c=smp(u);
 c+=(texture(b1,u).rgb*.8+texture(b2,u).rgb*.9)*bl;
 if(imp>0){float l=dot(c,vec3(.35,.45,.2));float n=h2(floor(gl_FragCoord.xy/vec2(2.)))*.10;float k=smoothstep(mx.w-.03,mx.w+.03,l+n-.05);if(imp==2)k=1.-k;c=mix(vec3(.015),vec3(.98),k);}
 else if(man>.5){float l=pow(clamp(dot(c,vec3(.33,.45,.22)),0.,1.),.9);vec2 q=mat2(.707,-.707,.707,.707)*gl_FragCoord.xy/ (7.);float r=length(fract(q)-.5);float t=l>.82?1.:l<.2?0.:smoothstep(-.08,.08,r-(1.-l)*.62);c=mix(vec3(.05),vec3(.96,.95,.925),t);}
 else{c=mix(vec3(dot(c,vec3(.3,.55,.15))),c,mx.x);c*=mx.y;c=clamp(c/(1.+max(max(c.r,c.g),c.b)*.16)*1.12,0.,1.);c=mix(c,c*c*(3.-2.*c),.35);}
 float vv=1.-vg*dot(d,d)*1.5;c*=vv;c=mix(c,fl.rgb,fl.a);if(man<.5)c+=(h2(gl_FragCoord.xy+floor(uT*24.)*17.)-.5)*.035;o=vec4(c,1);}`;
