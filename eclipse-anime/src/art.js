// 繪圖核心：墨線、臉部、骨架角色、特效
const TAU=Math.PI*2, W=1920, H=1080;
const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), lerp=(a,b,t)=>a+(b-a)*t;
const ss=(a,b,x)=>{x=clamp((x-a)/(b-a));return x*x*(3-2*x)};
const eo=(x,p=3)=>1-Math.pow(1-clamp(x),p), ei=(x,p=3)=>Math.pow(clamp(x),p);
const hash=n=>{const s=Math.sin(n*127.1+311.7)*43758.5453;return s-Math.floor(s)};
const rnd=seed=>{let i=0;return()=>hash(seed*17.13+(++i)*3.77)};
const noise1=x=>{const i=Math.floor(x),f=x-i,u=f*f*(3-2*f);return lerp(hash(i),hash(i+1),u)*2-1};

function spline(p,n=10,closed=false){
  const o=[],L=p.length,g=i=>closed?p[(i+L)%L]:p[clamp(i,0,L-1)];
  for(let i=0;i<(closed?L:L-1);i++){const a=g(i-1),b=g(i),c=g(i+1),d=g(i+2);
    for(let k=0;k<n;k++){const t=k/n,t2=t*t,t3=t2*t;
      o.push([0,1].map(j=>.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t2+(3*b[j]-a[j]-3*c[j]+d[j])*t3)));}}
  if(!closed)o.push(p[L-1]);return o;}
function poly(c,p,close=true){c.beginPath();p.forEach((q,i)=>i?c.lineTo(q[0],q[1]):c.moveTo(q[0],q[1]));if(close)c.closePath();}
function blob(c,p,n=10){poly(c,spline(p,n,true));}
// 寬度可變的筆觸
function ribbonPts(s,wf){const a=[],b=[],n=s.length;
  for(let i=0;i<n;i++){const p=s[Math.max(0,i-1)],q=s[Math.min(n-1,i+1)];let dx=q[0]-p[0],dy=q[1]-p[1],l=Math.hypot(dx,dy)||1;
    const w=wf(i/(n-1))/2;a.push([s[i][0]-dy/l*w,s[i][1]+dx/l*w]);b.push([s[i][0]+dy/l*w,s[i][1]-dx/l*w]);}
  return a.concat(b.reverse());}
const T={both:u=>Math.sin(Math.PI*clamp(u*.96+.02))**.7,end:u=>Math.pow(1-u,.7),start:u=>Math.pow(u,.7),flat:u=>1};
function ink(c,pts,w=4,taper='both',col='#0a0c14',n=10){poly(c,ribbonPts(spline(pts,n),u=>w*(typeof taper=='function'?taper(u):T[taper](u))));c.fillStyle=col;c.fill();}
function strand(c,a,m,b,w,fill,rim){const s=spline([a,m,b],10);
  const f=u=>w*Math.pow(1-u,.75)*(.55+.45*Math.min(1,u*5));
  poly(c,ribbonPts(s,f));c.fillStyle=fill;c.fill();
  if(rim)ink(c,[a,m,b].map((p,i)=>[p[0]+w*.2*(1-i/2),p[1]]),w*.13,'both',rim);}
function hatch(c,x,y,w,h,ang,gap,lw,col,seed=1){const r=rnd(seed);c.save();c.translate(x,y);c.rotate(ang);
  for(let i=-w/2;i<w/2;i+=gap){const e=1-Math.abs(i/(w/2))**2,l=h*(.45+.55*r())*e/2;ink(c,[[i,-l],[i+gap*.3,0],[i,l]],lw,'both',col,5);}c.restore();}

const PAL={
 S:{lit:'#d9ebf3',mid:'#7fa6bd',dark:'#16283c',ink:'#070b16',hair:'#0a1020',hairRim:'#6fdcff',iris:'#52e6ff',iris2:'#0b5f9a',cloth:'#0c1424',cloth2:'#1b2a44',acc:'#39d5ff'},
 Y:{lit:'#f2dcc0',mid:'#c58a6c',dark:'#3d1218',ink:'#14060a',hair:'#1e060b',hairRim:'#ff7a35',iris:'#ffc936',iris2:'#d2340e',cloth:'#f3e4cc',cloth2:'#7d2a1e',acc:'#ffb327'}};

const EYEU=[[.5,.2],[.3,-.2],[-.08,-.46],[-.36,-.32],[-.52,-.02]], EYEL=[[-.52,-.02],[-.3,.3],[.08,.4],[.34,.34],[.5,.2]];
function eye(c,g,cx,cy,w,h,flip,o,P,male){ // flip=-1：遠側眼
  if(o.ring)P={...P,iris2:'#1a86c8'};const op=clamp(o.open??1,0,1.3);c.save();c.translate(cx,cy);c.scale(flip,1);if(g){g.save();g.translate(cx,cy);g.scale(flip,1);}
  const U=EYEU.map(([x,y])=>[x*w,lerp(.22,y,op)*h]),L=EYEL.map(([x,y])=>[x*w,lerp(.24,y,.4+.6*op)*h]);
  const us=spline(U,8),ls=spline(L,8),shape=us.concat(ls);
  if(op>.04){poly(c,shape);c.fillStyle=o.white||P.lit;c.fill();
   for(const [k,q] of [[0,c],[1,g]]){if(!q)continue;q.save();poly(q,shape);q.clip();
    const ix=(o.look?.[0]||0)*w*flip+(male?.02:0)*w,iy=(o.look?.[1]||0)*h-.02*h,r=h*(male?.36:.47)*(o.iris||1);
    q.translate(ix,iy);q.scale(flip==1?.92:.8,1);
    if(k==0){
      const G=q.createRadialGradient(0,r*.3,r*.1,0,0,r);G.addColorStop(0,o.ring?'#fff0b0':P.iris);G.addColorStop(.55,o.ring||P.iris);G.addColorStop(1,P.iris2);
      q.beginPath();q.arc(0,0,r,0,TAU);q.fillStyle=G;q.fill();q.lineWidth=r*.13;q.strokeStyle=P.ink;q.stroke();
      for(let i=0;i<26;i++){const a=i/26*TAU+hash(i)*.1;q.beginPath();q.moveTo(Math.cos(a)*r*.45,Math.sin(a)*r*.45);q.lineTo(Math.cos(a)*r*(.65+.25*hash(i+9)),Math.sin(a)*r*(.65+.25*hash(i+9)));q.lineWidth=r*.035;q.strokeStyle=i%2?'#ffffffaa':P.iris2;q.stroke();}
      if(male||o.ring){q.lineWidth=r*.09;q.strokeStyle=o.ring||P.iris2;q.beginPath();q.arc(0,0,r*.6,0,TAU);q.stroke();}
      q.fillStyle=P.ink;q.beginPath();
      if(male){q.arc(0,0,r*.2,0,TAU);q.fill();}
      else{q.arc(0,0,r*.36,0,TAU);q.fill();q.fillStyle=P.iris;q.beginPath();q.arc(r*.13,-r*.05,r*.3,0,TAU);q.fill();q.fillStyle=P.ink;q.globalAlpha=1;} // 新月瞳
      const S=q.createLinearGradient(0,-h*.55,0,h*.1);S.addColorStop(0,P.ink+'ee');S.addColorStop(1,P.ink+'00');q.fillStyle=S;q.fillRect(-w,-h,2*w,h*1.2);
      if(!o.dull){q.fillStyle='#fff';q.beginPath();q.ellipse(-r*.35,-r*.38,r*.2,r*.13,-.5,0,TAU);q.fill();}
    }else if(o.glow){q.globalAlpha=o.glow;const G=q.createRadialGradient(0,0,0,0,0,r*1.1);G.addColorStop(0,o.ring||P.iris);G.addColorStop(1,'#000');q.fillStyle=G;q.beginPath();q.arc(0,0,r*1.1,0,TAU);q.fill();}
    q.restore();}}
  // 睫毛
  const top=us.map(([x,y],i)=>{const u=i/(us.length-1);return[x-(u>.8?(u-.8)*w*.45:0),y-h*(.04+.17*Math.sin(Math.PI*Math.min(1,u*1.05))**.8+(u>.8?(u-.8)*.55:0))]});
  poly(c,us.concat(top.reverse()));c.fillStyle=P.ink;c.fill();
  if(!male)for(let i=0;i<3;i++)ink(c,[[-w*(.42+i*.04),-h*(.2-i*.1)],[-w*(.55+i*.03),-h*(.36-i*.12)],[-w*(.63+i*.03),-h*(.52-i*.17)]],h*.07,'end',P.ink);
  ink(c,L.slice(0,4),h*.055,'both',P.ink);
  ink(c,[[.36,-.44],[.02,-.72],[-.34,-.6],[-.55,-.3]].map(([x,y])=>[x*w,y*h*(.55+.45*op)]),h*.045,'both',P.ink); // 雙眼皮
  c.restore();if(g)g.restore();
}
const JAW={S:[[128,-180],[137,-112],[125,-62],[134,-18],[129,32],[110,92],[82,142],[56,174],[38,180],[8,170],[-50,134],[-100,86],[-130,28],[-142,-50],[-135,-160],[-60,-255],[60,-255]],
 Y:[[126,-190],[140,-112],[127,-64],[143,-14],[135,48],[118,110],[98,170],[72,206],[40,211],[-8,196],[-76,154],[-120,92],[-136,20],[-145,-60],[-135,-170],[-60,-255],[60,-255]]};
function face(c,g,who,o={}){ // 座標：臉寬約 280、臉高約 440，原點在鼻根
  const P=PAL[who],m=who=='Y',wt=o.t||0,wind=o.wind??1,br=o.boil?hash(Math.floor(wt*8))*1.2:0;
  const wv=(i,a=1)=>noise1(wt*1.7*wind+i*.7)*14*wind*a;
  // 後髮
  if(!m){const r=rnd(5);for(let i=0;i<34;i++){const a=lerp(-3.5,-.6,i/33),x=-10+Math.cos(a)*140,y=-120+Math.sin(a)*150,L=280+300*r();
     strand(c,[x,y],[x-L*.45,y+60+90*r()+wv(i)],[x-L*(.9+.3*wind),y+120+240*r()+wv(i,3)],60+40*r(),i%3?P.hair:'#111c34',i%4==0?P.hairRim+'99':null);}}
  else{const r=rnd(8);for(let i=0;i<40;i++){const u=i/39,a=lerp(-3.45,-.35,u),x=Math.cos(a)*135-8,y=-130+Math.sin(a)*150,L=(150+130*r())*(1-.45*Math.abs(u-.45));
     const b=a-.35-.2*r();strand(c,[x*.8,y*.85],[x+Math.cos(a)*L*.4,y+Math.sin(a)*L*.5],[x+Math.cos(b)*L+wv(i),y+Math.sin(b)*L*1.15+wv(i+50)],66,i%2?P.hair:'#3a0c10',i%3==0?P.hairRim+'cc':null);}}
  if(!o.noBody)body(c,g,who,o);
  // 耳
  blob(c,[[-128,-50],[-158,-66],[-170,-30],[-156,18],[-132,34]]);c.fillStyle=P.mid;c.fill();ink(c,[[-128,-50],[-158,-66],[-170,-30],[-156,18],[-132,34]],5,'both',P.ink);ink(c,[[-136,-34],[-154,-40],[-150,-8],[-140,8]],3,'both',P.ink);
  // 臉
  const J=spline(JAW[who],10,true);poly(c,J);c.save();c.clip();
  const G=c.createLinearGradient(o.lx??150,-60,(o.lx??150)<0?160:-150,60);const sh=o.shade??.5;
  G.addColorStop(0,o.lit||P.lit);G.addColorStop(clamp(1-sh-.12,.02,.97),o.lit||P.lit);G.addColorStop(clamp(1-sh+.12,.03,.98),P.mid);G.addColorStop(1,P.dark);
  c.fillStyle=G;c.fillRect(-250,-300,500,560);
  // 賽璐璐陰影：髮際、眼窩、鼻側、下顎
  c.fillStyle=P.dark+'88';
  blob(c,m?[[-150,-260],[150,-260],[135,-190],[60,-172],[0,-190],[-70,-160],[-120,-90],[-150,-20]]:[[-150,-260],[150,-260],[140,-100],[95,-118],[50,-84],[10,-112],[-40,-72],[-90,-96],[-150,30]]);c.fill();
  blob(c,m?[[-140,20],[-95,52],[-40,120],[20,168],[60,215],[-80,230],[-170,120]]:[[-140,20],[-104,60],[-50,112],[10,150],[40,190],[-80,200],[-170,100]]);c.fill();
  hatch(c,-92,70,70,80,.7,8,3,P.ink+'bb',3);hatch(c,-28,28,74,24,.45,7,2.4,P.ink+'99',4);
  if(m){hatch(c,100,30,34,26,-.5,7,2.4,P.ink+'99',6);hatch(c,40,150,60,20,.3,7,2.6,P.ink+'88',7);}
  c.restore();
  ink(c,JAW[who].slice(0,15),m?8:7,u=>.45+.55*Math.sin(u*Math.PI*3.1)**2,P.ink);
  // 眼
  const ey=m?-34:-34,ew=m?100:104,eh=m?48:66;
  eye(c,g,-28,ey,ew,eh,1,o,P,m);eye(c,g,92,ey-2,m?66:62,eh*.96,-1,o,P,m);
  // 眉
  const bo=(o.brow||0);
  if(m){poly(c,[[28,-62+bo*20],[10,-78+bo*14],[-50,-104],[-96,-98],[-52,-88],[8,-62+bo*14]]);c.fillStyle=P.ink;c.fill();poly(c,[[68,-62+bo*20],[84,-80+bo*12],[126,-100],[132,-92],[90,-64+bo*12]]);c.fill();ink(c,[[42,-70],[46,-52],[42,-40]],4,'both',P.ink);ink(c,[[58,-72],[55,-56],[58,-46]],3,'both',P.ink);}
  else{ink(c,[[22,-80+bo*22],[-20,-100+bo*8],[-66,-104],[-94,-88]],11,u=>1-.8*u,P.ink);ink(c,[[72,-82+bo*22],[96,-98+bo*8],[124,-94]],9,u=>1-.8*u,P.ink);}
  // 鼻
  if(m){ink(c,[[74,-34],[88,14],[106,44],[96,58],[80,60]],6,'both',P.ink);ink(c,[[58,56],[62,48],[70,56]],4,'both',P.ink);poly(c,[[80,60],[96,58],[80,72]]);c.fillStyle=P.dark+'aa';c.fill();}
  else{ink(c,[[92,20],[102,40],[92,50]],4.5,'both',P.ink);ink(c,[[72,50],[78,47],[84,52]],3,'both',P.ink);}
  // 嘴 0緊閉 1冷笑 2張口 3咬牙
  const mo=o.mouth||0,my=m?122:108;
  c.save();if(!m){c.translate(66,my);c.scale(.74,.85);c.translate(-66,-my);}
  if(mo==1){ink(c,[[6,my-10],[30,my+4],[70,my+6],[104,my-6]],7,'both',P.ink);ink(c,[[6,my-18],[0,my-8],[6,my+2]],3.5,'both',P.ink);ink(c,[[44,my+20],[66,my+23],[84,my+18]],3.5,'both',P.ink);}
  else if(mo==2||mo==3){const k=o.talk??1;blob(c,[[8,my-8],[44,my-10],[72,my-8],[104,my-10],[92,my+18*k],[66,my+30*k],[34,my+22*k]]);c.fillStyle=mo==2?P.ink:P.lit;c.fill();if(mo==2){poly(c,[[16,my-6],[98,my-8],[92,my+1],[24,my+3]]);c.fillStyle=P.lit;c.fill();}else for(let i=0;i<6;i++)ink(c,[[24+i*13,my-7],[25+i*12,my+20]],3,'flat',P.ink,2);ink(c,[[4,my-10],[44,my-11],[72,my-8],[108,my-11]],6,'both',P.ink);}
  else{ink(c,[[32,my],[62,my+3],[96,my-1]],5,'both',P.ink);ink(c,[[52,my+17],[68,my+19],[80,my+16]],3,'both',P.ink);}
  c.restore();
  // 印記
  const mk=o.mark??1;
  if(m){for(const q of [c,g]){if(!q)continue;const col=q==c?'#c4260c':`rgba(255,120,30,${.55*mk})`;q.save();
     for(let i=0;i<7;i++){const a=lerp(-2.6,-.5,i/6);const r0=16,r1=i%2?34:50;ink(q,[[56+Math.cos(a)*r0*.9,-128+Math.sin(a)*r0],[56+Math.cos(a)*r1*.9,-128+Math.sin(a)*r1]],8,'end',col,4);}
     ink(q,[[42,-126],[56,-118],[70,-127]],6,'both',col);
     ink(q,[[-34,2],[-42,44],[-34,86]],9,'both',col);ink(q,[[-56,0],[-68,34],[-64,60]],7,'both',col);ink(q,[[104,6],[106,40],[100,74]],7,'both',col);q.restore();}}
  else if(g){ink(g,[[-60,14],[-66,34],[-60,52]],6,'both',`rgba(60,210,255,${.8*mk})`);ink(c,[[-60,14],[-66,34],[-60,52]],6,'both',P.acc);}
  if(o.hurt)scratches(c,o.hurt,m);
  if(o.crack)cracks(c,g,o.crack,m);
  // 前髮
  if(!m){
    blob(c,[[-172,10],[-186,-120],[-150,-250],[-60,-322],[50,-322],[132,-262],[158,-150],[146,-90],[120,-190],[60,-230],[0,-215],[-70,-190],[-120,-110],[-140,-20]]);c.fillStyle=P.hair;c.fill();
    const B=[[20,-300,120,-150,132,-40,54],[30,-300,86,-170,84,-62,62],[20,-300,40,-180,30,-66,64],[0,-300,-14,-180,-40,-52,66],[-20,-300,-70,-170,-96,-40,66],[-40,-300,-120,-150,-138,20,64],[60,-300,146,-170,158,10,46],[-60,-290,-160,-110,-150,150,62],[-70,-280,-178,-60,-196,210,54],[70,-290,162,-130,150,110,34]];
    B.forEach((b,i)=>strand(c,[b[0],b[1]],[b[2]+wv(i,.35),b[3]],[b[4]+wv(i,1.1)-8*wind,b[5]],b[6],i%2?P.hair:'#0e1730',P.hairRim+(i%2?'cc':'66')));
    ink(c,[[-130,-210],[-60,-262],[30,-268],[104,-226]],12,'both',P.hairRim+'55');
  }else{
    blob(c,[[-150,-20],[-172,-130],[-140,-240],[-40,-310],[70,-300],[146,-230],[138,-176],[104,-190],[78,-172],[40,-200],[4,-178],[-40,-198],[-80,-160],[-104,-150],[-124,-90],[-136,-30]]);c.fillStyle=P.hair;c.fill();
    const r=rnd(3);for(let k=0;k<2;k++)for(let i=0;i<13;i++){const u=(i+k*.5)/13,a=lerp(-3.2,-.75,u)+.2*(r()-.5),x0=lerp(-118,112,u),y0=-206+(u<.25?(1-u*4)*120:0)-k*46,L=(150+90*r())*(k?1.15:.85);
      strand(c,[x0,y0+18],[x0+Math.cos(a)*L*.5+6,y0+Math.sin(a)*L*.6],[x0+Math.cos(a-.5)*L*1.1+wv(i+k*20),y0+Math.sin(a-.5)*L*1.05+wv(i+9)],50+16*r(),(i+k)%2?P.hair:'#42100f',(i+k)%3==0?P.hairRim:null);}
    strand(c,[40,-215],[70,-190],[96,-108+wv(2)],24,P.hair,P.hairRim);strand(c,[-120,-170],[-164,-90],[-150,10+wv(4)],36,P.hair,P.hairRim);
    ink(c,[[-160,30],[-166,56],[-160,84]],10,'both','#ffb327');
  }
}
function scratches(c,k,m){const L=[[-104,34,20,-20],[-90,44,24,-22],[108,18,12,14],[-58,62,14,-12]];L.slice(0,Math.round(2+k)).forEach(([x,y,dx,dy])=>ink(c,[[x,y],[x+dx*.5,y+dy*.5+1],[x+dx,y+dy]],5,'both',m?'#5a0d0d':'#0b2238'));}
function cracks(c,g,k,m){const r=rnd(21);for(let i=0;i<9;i++){let a=r()*TAU,x=-40+90*r(),y=-80+200*r();const p=[[x,y]];for(let j=0;j<5;j++){a+=(r()-.5)*1.4;x+=Math.cos(a)*44*k;y+=Math.sin(a)*44*k;p.push([x,y]);}
  c.save();blob(c,JAW[m?'Y':'S']);c.clip();poly(c,p,false);c.strokeStyle='#14060a';c.lineWidth=7*k;c.stroke();c.restore();if(g){g.save();blob(g,JAW[m?'Y':'S']);g.clip();poly(g,p,false);g.strokeStyle='#ffd070';g.lineWidth=4*k;g.stroke();g.restore();}}}
function body(c,g,who,o){const P=PAL[who];
  if(who=='S'){
    blob(c,[[-70,110],[60,150],[50,260],[-110,260]]);c.fillStyle=P.mid;c.fill();
    blob(c,[[-90,210],[60,220],[210,290],[330,420],[380,760],[-480,760],[-400,430],[-260,290]]);c.fillStyle=P.cloth;c.fill();
    ink(c,[[60,220],[210,290],[330,420],[372,700]],12,'both',P.hairRim);
    ink(c,[[60,330],[30,460],[34,740]],7,'both','#31507a');ink(c,[[-220,350],[-250,500],[-230,720]],6,'both','#31507a');ink(c,[[190,400],[210,520],[196,700]],6,'both','#31507a');
    // 圍巾
    const w=o.t||0;for(let k=0;k<2;k++){const s=[[-90,230+k*20],[-240,250+k*46+noise1(w*1.6+k)*24],[-430,230+k*90+noise1(w*1.6+k+1)*50],[-700,200+k*140+noise1(w*1.6+k+2)*90]];ink(c,s,90,u=>.6+.5*u,k?'#0f86b8':'#17a6d8');ink(c,s.map(q=>[q[0],q[1]-26]),12,'both','#c8f6ff');}
    blob(c,[[-130,140],[-60,172],[30,190],[92,150],[118,200],[92,268],[0,300],[-110,278],[-158,210]]);c.fillStyle='#1499cc';c.fill();
    ink(c,[[-130,150],[-50,200],[40,214],[110,170]],10,'both','#d6f8ff');ink(c,[[-146,200],[-50,250],[50,256],[112,214]],7,'both','#0a4a70');ink(c,[[-120,262],[-30,286],[60,276]],7,'both','#0a4a70');
  }else{
    blob(c,[[-100,90],[20,190],[62,180],[74,300],[-130,300]]);c.fillStyle=P.mid;c.fill();ink(c,[[-20,190],[20,250],[50,320]],6,'both',P.ink);ink(c,[[70,190],[72,250],[60,320]],5,'both',P.ink);hatch(c,-50,220,110,80,.4,9,4,P.ink+'99',9);
    blob(c,[[-150,260],[60,300],[150,262],[330,330],[440,480],[480,780],[-560,780],[-500,480],[-360,330]]);c.fillStyle=P.lit;c.fill();
    c.save();c.clip();c.fillStyle='#8a4a3a88';blob(c,[[-560,300],[-300,300],[-180,420],[-120,800],[-600,800]]);c.fill();
    blob(c,[[-120,250],[60,480],[150,250],[70,300]]);c.fillStyle=P.mid;c.fill();ink(c,[[-20,300],[40,420]],5,'both',P.ink);c.restore();
    ink(c,[[-140,258],[-40,400],[60,520],[70,780]],40,'flat','#8f2415');ink(c,[[160,258],[130,400],[70,520]],40,'flat','#8f2415');
    ink(c,[[-140,258],[-40,400],[60,520],[70,780]],9,'flat','#ffb327');ink(c,[[160,258],[130,400],[70,520]],9,'flat','#ffb327');
    ink(c,[[150,262],[330,330],[440,480],[474,740]],10,'both',P.ink);ink(c,[[-150,262],[-360,330],[-500,480],[-540,740]],10,'both',P.ink);
    for(const s of [[-300,400],[-230,480],[260,400],[330,470]])ink(c,[[s[0],s[1]],[s[0]-16,s[1]+120],[s[0]+10,s[1]+260]],7,'both',P.ink);
  }}

// ── 骨架角色 ── 角度：0=垂直向下，正=朝前
const POSES={
 stand:{to:2,he:0,a1:-14,f1:-6,a2:16,f2:26,t1:-10,s1:-14,t2:12,s2:6},
 walk1:{to:6,he:2,a1:26,f1:44,a2:-24,f2:-6,t1:-26,s1:-46,t2:28,s2:10},
 walk2:{to:6,he:2,a1:-24,f1:-6,a2:26,f2:44,t1:28,s1:10,t2:-26,s2:-46},
 run1:{to:42,he:24,a1:-80,f1:-60,a2:50,f2:110,t1:72,s1:-10,t2:-46,s2:-84},
 run2:{to:44,he:24,a1:-94,f1:-70,a2:-30,f2:50,t1:-38,s1:-80,t2:66,s2:-16},
 dash:{to:62,he:40,a1:-100,f1:-84,a2:-70,f2:-60,t1:60,s1:-30,t2:-52,s2:-66},
 slashA:{to:-16,he:-6,a1:-160,f1:-190,a2:150,f2:190,t1:40,s1:4,t2:-34,s2:-52},
 slashB:{to:40,he:16,a1:40,f1:20,a2:62,f2:44,t1:62,s1:0,t2:-48,s2:-66},
 slashC:{to:20,he:8,a1:104,f1:98,a2:112,f2:104,t1:58,s1:-8,t2:-44,s2:-58},
 punchA:{to:-10,he:0,a1:-60,f1:40,a2:60,f2:120,t1:36,s1:-6,t2:-30,s2:-50},
 punchB:{to:34,he:14,a1:92,f1:90,a2:-40,f2:60,t1:58,s1:-4,t2:-46,s2:-60},
 kick:{to:-34,he:-4,a1:-50,f1:20,a2:40,f2:110,t1:98,s1:92,t2:-14,s2:-20},
 guard:{to:-8,he:6,a1:62,f1:150,a2:74,f2:158,t1:38,s1:-14,t2:-24,s2:-46},
 hit:{to:-48,he:-40,a1:70,f1:86,a2:96,f2:120,t1:52,s1:34,t2:30,s2:-6},
 fly:{to:-84,he:-60,a1:120,f1:140,a2:88,f2:110,t1:96,s1:70,t2:70,s2:30},
 float:{to:-2,he:-6,a1:-22,f1:-12,a2:22,f2:14,t1:4,s1:-14,t2:-6,s2:-24},
 raise:{to:-4,he:-10,a1:-20,f1:-8,a2:158,f2:172,t1:6,s1:-6,t2:-8,s2:-16},
 point:{to:2,he:0,a1:-18,f1:-8,a2:92,f2:92,t1:8,s1:-6,t2:-8,s2:-18},
 kneel:{to:26,he:34,a1:20,f1:6,a2:34,f2:12,t1:86,s1:-4,t2:8,s2:-88},
 sky:{to:-6,he:-26,a1:-12,f1:-4,a2:12,f2:20,t1:-6,s1:-8,t2:10,s2:4}};
const mixPose=(a,b,k)=>{const o={},A=typeof a=='string'?POSES[a]:a,B=typeof b=='string'?POSES[b]:b;for(const i in A)o[i]=lerp(A[i],B[i],k);return o;};
const dirv=(a,l)=>[Math.sin(a*Math.PI/180)*l,Math.cos(a*Math.PI/180)*l];
const add=(p,q)=>[p[0]+q[0],p[1]+q[1]];
function figure(c,g,who,pose,x,y,s,f,o={}){ // f=1 面右；(x,y)=髖部
  const P=PAL[who],m=who=='Y',p=typeof pose=='string'?POSES[pose]:pose,t=o.t||0;
  const day=o.day,fill=o.fill||(m?(o.dark?'#2b0b0e':'#d9bfa4'):'#0a1120'),fill2=m?(o.dark?'#1c070a':'#a97a64'):'#060a14',rim=o.rim||(m?'#ffd9a0':'#7fe6ff'),line=m?(o.dark?'#ff7a35':'#3a1014'):'#27466e',r=[(o.rx??3)*f,o.ry??-3];
  const skin=o.fill?o.fill:m?(o.dark?'#4a1a18':'#f3d2ae'):'#b9d4e2';
  for(const q of [c,g]){q.save();q.translate(x,y);q.rotate((o.rot||0)*f);q.scale(s*f,s);}
  const part=(pts,col)=>{c.save();c.translate(r[0]*f,r[1]);poly(c,pts);c.fillStyle=rim;c.fill();c.restore();poly(c,pts);c.fillStyle=col;c.fill();if(m&&!o.fill){c.strokeStyle='#2a0c10';c.lineWidth=2.2;c.stroke();}};
  const limb=(a,k,b,wf,col)=>part(ribbonPts(spline([a,[(a[0]+k[0]*2)/3,(a[1]+k[1]*2)/3],k,[(b[0]+k[0]*2)/3,(b[1]+k[1]*2)/3],b],6),wf),col);
  const hip=[0,0],chest=add(hip,dirv(180-p.to,92)),neck=add(chest,dirv(180-p.to,22)),head=add(neck,dirv(180-(p.to*.35+p.he*.6),34));
  const sh1=add(chest,[4,2]),sh2=add(chest,[-4,2]);
  const arm=(sh,a,fa)=>{const e=add(sh,dirv(a,56)),h=add(e,dirv(fa,54));return[sh,e,h]},leg=(a,sa)=>{const k=add(hip,dirv(a,88)),n=add(k,dirv(sa,90));return[hip,k,n]};
  const A1=arm(sh1,p.a1,p.f1),A2=arm(sh2,p.a2,p.f2),L1=leg(p.t1,p.s1),L2=leg(p.t2,p.s2);
  if(o.halo)halo(g,head[0]-6,head[1],66*(o.haloS||1),t,o.halo,c);
  const v=o.vel||[-1,0],fl=(i,k=1)=>noise1(t*3+i*1.3)*k;
  // 圍巾/長髮 或 披風
  if(!m){for(let k=0;k<2;k++){const q=[neck];let d=[v[0]*62,v[1]*62+10+k*12];for(let i=1;i<6;i++)q.push([neck[0]+d[0]*i,neck[1]+d[1]*i+fl(i*.8+k*4-t*2,10+i*7)]);
      const sc=spline(q,7);poly(c,ribbonPts(sc,u=>(16+12*u)*(1-.5*u*u)));c.fillStyle=k?'#0d7fb0':'#1fb6e8';c.fill();ink(c,q.map(z=>[z[0],z[1]-6]),3.4,'both','#d6f8ff',6);}
    for(let i=0;i<9;i++){const L=90+50*hash(i);strand(c,[head[0]-8,head[1]-14+i*3],[head[0]+v[0]*L*.55,head[1]+v[1]*L*.5+i*5+fl(i,8)],[head[0]+v[0]*L*1.25,head[1]+v[1]*L+i*11+16+fl(i+9,20)],18,'#080d1a',i%3==0?'#58c8f2':null);}}
  else{for(let i=0;i<7;i++){const u=i/6;const a=add(chest,[-14+u*4,u*70]);strand(c,a,[a[0]+v[0]*60+fl(i,12),a[1]+50+v[1]*30],[a[0]+v[0]*(110+40*hash(i))+fl(i+4,24),a[1]+110+v[1]*60+fl(i+7,16)],44,o.fill||(o.dark?'#3a0d10':'#8f2415'),i%2?'#ffb327':null);}}
  const lw=m?u=>30+14*Math.sin(u*Math.PI)+22*u*u:u=>26+20*Math.sin(Math.min(1,u*1.25)*Math.PI*.8)-(u>.72?(u-.72)*70:0);
  const aw=m?u=>18+8*Math.sin(u*Math.PI)+18*u*u:u=>18+7*Math.sin(u*Math.PI)-5*u;
  const foot=(n,a)=>{const q=dirv(a+78,20),b=dirv(a+180,6);part([add(n,[-8,-6]),add(add(n,b),[8,-4]),add(n,add(q,[0,2])),add(n,add(q,[-2,10])),add(n,[-9,9])],m?skin:fill2);};
  const hand=(h,a)=>{const q=dirv(a,9);part(spline([add(h,[-7,-4]),add(h,[6,-6]),add(add(h,q),[7,2]),add(add(h,q),[-3,7]),add(h,[-8,3])],4,true),skin);};
  hand(A2[2],p.f2);limb(...A2,aw,fill2);limb(...L2,lw,fill2);foot(L2[2],p.s2);
  if(o.blade&&o.bladeArm!=1)blade(c,g,A2[2],o.bladeAng??p.f2,o.blade,t);
  limb(...L1,lw,fill);foot(L1[2],p.s1);
  ink(c,[add(hip,[4,12]),add(L1[1],[2,-8]),add(L1[2],[0,-20])],3,'both',line,6);
  // 軀幹
  const ax=dirv(180-p.to,1),nx=[-ax[1],ax[0]],P2=(u,w)=>[hip[0]+ax[0]*u+nx[0]*w,hip[1]+ax[1]*u+nx[1]*w];
  part(spline([P2(-14,-22),P2(-14,22),P2(30,18),P2(66,m?31:24),P2(98,m?28:20),P2(110,8),P2(110,-8),P2(98,m?-28:-22),P2(66,m?-28:-22),P2(30,-17)],5,true),fill);
  if(m&&!o.fill){part([P2(104,4),P2(96,20),P2(52,22),P2(36,14),P2(66,2)],skin);ink(c,[P2(106,2),P2(70,2),P2(34,15)],6,'flat','#ffb327',6);ink(c,[P2(32,-18),P2(28,0),P2(32,19)],13,'flat','#8f2415',6);part(spline([P2(118,-8),P2(112,-34),P2(84,-42),P2(70,-30),P2(88,-10),P2(98,6)],5,true),o.dark?'#3a0d10':'#8f2415');ink(c,[P2(112,-34),P2(84,-42),P2(70,-30)],4,'both','#ffb327',6);}
  else if(!m){ink(c,[P2(104,6),P2(70,14),P2(20,10),P2(-8,14)],3,'both',line,6);ink(c,[P2(24,-18),P2(20,0),P2(24,18)],9,'flat','#1a8fc0',6);}
  // 頭（側面）
  c.save();c.translate(...head);c.rotate((p.to*.35+p.he*.6)*Math.PI/180);c.scale(1.18,1.18);
  part(spline([[-17,-16],[-2,-27],[14,-22],[20,-8],[25,2],[20,6],[20,14],[11,22],[-2,18],[-12,24],[-18,4]],5,true),skin);
  if(!o.fill)ink(c,[[-14,22],[-4,17],[9,21]],4,'both','#0008');
  if(m){for(let i=0;i<13;i++){const a=lerp(-4.0,-.75,i/12);strand(c,[Math.cos(a)*13-3,Math.sin(a)*14-7],[Math.cos(a)*30-8,Math.sin(a)*30-14],[Math.cos(a-.4)*(56+16*hash(i))-10+v[0]*10,Math.sin(a-.4)*60-22+fl(i,4)],20,o.fill||(i%2?'#2a070b':'#5a1412'),i%3?null:'#ff7a35');}}
  else{poly(c,spline([[-22,14],[-25,-14],[-8,-33],[14,-28],[23,-12],[10,-14],[2,-6],[-6,-8],[-10,8]],5,true));c.fillStyle='#080d1a';c.fill();for(let i=0;i<5;i++)strand(c,[-4+i*3,-28],[10+i*3,-20],[8+i*4,-4+(i%2)*4],10,'#080d1a',i==3?'#58c8f2':null);ink(c,[[-18,-22],[-4,-30],[12,-25]],3,'both','#58c8f2',6);}
  if(!o.noEye){for(const q of [c]){ink(q,[[9,-4],[15,-3],[20,-5]],4.4,'both',P.iris,5);}}
  c.restore();
  if(!o.noEye){g.save();g.translate(...head);g.rotate((p.to*.35+p.he*.6)*Math.PI/180);ink(g,[[6,-3],[14,-3],[21,-5]],6,'both',P.iris,5);
    if(o.trail){const hr=(p.to*.35+p.he*.6)*Math.PI/180;g.translate(Math.cos(hr)*14+Math.sin(hr)*3,0);g.rotate(-hr);ink(g,[[0,0],[v[0]*70,v[1]*60],[v[0]*160,v[1]*140+8]],7,'end',P.iris,8);}g.restore();}
  if(!m){part(spline([add(neck,[-16,-6]),add(neck,[14,-8]),add(neck,[18,6]),add(neck,[4,16]),add(neck,[-16,12])],5,true),'#1fb6e8');ink(c,[add(neck,[-14,2]),add(neck,[2,8]),add(neck,[16,0])],3,'both','#08415e');}
  if(o.blade&&o.bladeArm==1)blade(c,g,A1[2],o.bladeAng??p.f1,o.blade,t);
  limb(...A1,aw,fill);hand(A1[2],p.f1);ink(c,[add(A1[0],[2,6]),A1[1],add(A1[2],[0,-6])],2.6,'both',line,6);
  if(o.fist){const h=o.fist==1?A1[2]:A2[2];orb(g,h[0],h[1],o.fistR||40,P.acc,t);}
  c.restore();g.restore();
}
function blade(c,g,h,a,k,t){const L=205*k,d=dirv(a,1),n=[-d[1],d[0]],q=(u,w)=>[h[0]+d[0]*u+n[0]*w,h[1]+d[1]*u+n[1]*w];
  const b=[q(-26,0),q(8,3),q(L*.5,6),q(L,-4)];
  ink(c,[q(-30,0),q(12,2)],7,'flat','#0c2438',4);
  poly(c,ribbonPts(spline(b.slice(1),8),u=>11*(1-u*.4)*(u>.92?(1-u)*12:1)));c.fillStyle='#03060d';c.fill();
  ink(c,[q(10,-4),q(L*.5,-1),q(L,-6)],3,'both','#dffaff');
  ink(g,[q(10,-4),q(L*.5,-1),q(L,-6)],7,'both','#2bbcf0');}
function halo(g,x,y,r,t,k=1,c){for(const q of [c,g]){if(!q)continue;q.save();q.translate(x,y);q.globalAlpha*=k;const col=q==c?'#ffd76a':'#ff8a1e';
  q.strokeStyle=col;q.lineWidth=r*.055;q.beginPath();q.arc(0,0,r,0,TAU);q.stroke();q.lineWidth=r*.02;q.beginPath();q.arc(0,0,r*.82,0,TAU);q.stroke();
  q.rotate(t*.35);for(let i=0;i<16;i++){q.rotate(TAU/16);const L=i%2?1.75:1.4;q.beginPath();q.moveTo(-r*.05,r*1.08);q.lineTo(r*.05,r*1.08);q.lineTo(0,r*L);q.closePath();q.fillStyle=col;q.fill();}
  q.rotate(-t*.9);q.lineWidth=r*.05;for(let i=0;i<5;i++){q.beginPath();q.arc(0,0,r*1.24,i*TAU/5,i*TAU/5+.7);q.stroke();}q.restore();}}
function orb(g,x,y,r,col,t,k=1){g.save();g.translate(x,y);g.globalAlpha*=k;const G=g.createRadialGradient(0,0,0,0,0,r);G.addColorStop(0,'#fff');G.addColorStop(.25,col);G.addColorStop(1,'#000');g.fillStyle=G;g.globalCompositeOperation='lighter';g.beginPath();g.arc(0,0,r,0,TAU);g.fill();g.restore();}
function bolt(q,a,b,amp,w,col,seed,br=2){const r=rnd(seed);let p=[a,b];for(let k=0;k<6;k++){const o=[];for(let i=0;i<p.length-1;i++){const A=p[i],B=p[i+1],dx=B[0]-A[0],dy=B[1]-A[1],l=Math.hypot(dx,dy)||1,o1=(r()-.5)*amp/Math.pow(1.9,k);o.push(A,[(A[0]+B[0])/2-dy/l*o1,(A[1]+B[1])/2+dx/l*o1]);}o.push(b);p=o;}
  poly(q,ribbonPts(p,u=>w*(1-.75*u)));q.fillStyle=col;q.fill();
  for(let i=0;i<br;i++){const j=Math.floor(p.length*(.2+.6*r())),A=p[j],ang=Math.atan2(b[1]-a[1],b[0]-a[0])+(r()-.5)*2,L=Math.hypot(b[0]-a[0],b[1]-a[1])*(.2+.25*r());bolt(q,A,[A[0]+Math.cos(ang)*L,A[1]+Math.sin(ang)*L],amp*.5,w*.5,col,seed+i*7.7+1,br-1);}}
function crescent(q,x,y,r,a0,a1,th,col){const o=[],i=[];for(let k=0;k<=40;k++){const u=k/40,a=lerp(a0,a1,u);o.push([x+Math.cos(a)*r,y+Math.sin(a)*r]);const w=th*Math.sin(u*Math.PI)**.8*(.35+.65*u);i.push([x+Math.cos(a)*(r-w),y+Math.sin(a)*(r-w)]);}poly(q,o.concat(i.reverse()));q.fillStyle=col;q.fill();}
function speed(q,cx,cy,r0,n,col,seed,w=10){const r=rnd(seed);for(let i=0;i<n;i++){const a=(i+r())/n*TAU,R=r0*(.8+.9*r()),ww=w*(.3+r());q.beginPath();q.moveTo(cx+Math.cos(a)*R,cy+Math.sin(a)*R*.75);const L=1500;q.lineTo(cx+Math.cos(a-ww/2200)*L,cy+Math.sin(a-ww/2200)*L);q.lineTo(cx+Math.cos(a+ww/2200)*L,cy+Math.sin(a+ww/2200)*L);q.closePath();q.fillStyle=col;q.fill();}}
function hlines(q,n,col,seed,t,v=5000,w=6,ang=0){const r=rnd(seed);q.save();q.translate(W/2,H/2);q.rotate(ang);for(let i=0;i<n;i++){const L=300+900*r(),y=(r()-.5)*1500,x=((r()*4000-t*v*(.6+.8*r()))%4000+4000)%4000-2000;ink(q,[[x,y],[x+L/2,y],[x+L,y]],w*(.3+r()),'both',col,3);}q.restore();}
function debris(c,x,y,n,p,s,col,seed,rim){const r=rnd(seed);for(let i=0;i<n;i++){const a=r()*TAU,v=(300+900*r())*s,k=eo(p,2),X=x+Math.cos(a)*v*k,Y=y+Math.sin(a)*v*k*.8-120*s*p+500*s*p*p,z=(8+34*r()*r())*s,b=r()*6+p*8*(r()-.5);
  const q=[];const m=4+Math.floor(r()*3);for(let j=0;j<m;j++){const A=b+j/m*TAU,R=z*(.6+.6*r());q.push([X+Math.cos(A)*R,Y+Math.sin(A)*R]);}
  if(rim){c.save();c.translate(3*s,-3*s);poly(c,q);c.fillStyle=rim;c.fill();c.restore();}poly(c,q);c.fillStyle=col;c.fill();}}
function smoke(c,x,y,p,s,A,B,seed,n=26){const r=rnd(seed);const L=[];for(let i=0;i<n;i++){const a=r()*TAU,d=(120+340*r())*s*eo(p,3);L.push([x+Math.cos(a)*d,y+Math.sin(a)*d*.62-60*s*p,(50+90*r())*s*Math.sin(Math.PI*clamp(p*.85+.12))]);}
  for(const [X,Y,R] of L){c.fillStyle=A;c.beginPath();c.arc(X,Y,Math.max(0,R),0,TAU);c.fill();}for(const [X,Y,R] of L){c.fillStyle=B;c.beginPath();c.arc(X+R*.16,Y-R*.2,Math.max(0,R*.72),0,TAU);c.fill();}}
function spikes(q,x,y,r0,r1,n,col,seed){const r=rnd(seed),p=[];for(let i=0;i<n*2;i++){const a=i/(n*2)*TAU+(r()-.5)*.12,R=i%2?r0*(.7+.5*r()):r1*(.45+.75*r());p.push([x+Math.cos(a)*R,y+Math.sin(a)*R]);}poly(q,p);q.fillStyle=col;q.fill();}
function skyline(c,y,seed,col,win,n=26,hmax=420,shift=0,lit=1){const r=rnd(seed);let x=-200-shift;for(let i=0;i<n;i++){const w=60+110*r(),h=hmax*(.35+.65*r());c.fillStyle=col;c.fillRect(x,y-h,w+1,h+900);if(r()>.5)c.fillRect(x+w*.4,y-h-50*r()-20,5,80);if(r()>.6)c.fillRect(x+w*.15,y-h-16,w*.4,20);
   const R=rnd(seed*7+i);if(win)for(let a=8;a<w-12;a+=16)for(let b=14;b<h;b+=24){const k=R();if(k<.42*lit){c.fillStyle=win[Math.floor(R()*win.length)];c.fillRect(x+a,y-h+b,8,12);}else R();}
   x+=w+r()*14;}}
