// WebGL 合成管線：背景著色器 → 線稿層 → 光暈 → 後製 → 字幕
const Q=+(new URLSearchParams(location.search).get('q')||1);
const mkc=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c;};
const RW=Math.round(W*Q),RH=Math.round(H*Q),glc=mkc(RW,RH),gl=glc.getContext('webgl2',{preserveDrawingBuffer:true,antialias:false,premultipliedAlpha:false});
const fgC=mkc(RW,RH),glowC=mkc(RW>>1,RH>>1),out=mkc(RW,RH);
const cx=fgC.getContext('2d',{willReadFrequently:true}),gx=glowC.getContext('2d',{willReadFrequently:true}),ox=out.getContext('2d');
function prog(f){const p=gl.createProgram();for(const [t,s] of [[gl.VERTEX_SHADER,VS],[gl.FRAGMENT_SHADER,f]]){const h=gl.createShader(t);gl.shaderSource(h,s);gl.compileShader(h);if(!gl.getShaderParameter(h,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(h));gl.attachShader(p,h);}
 gl.bindAttribLocation(p,0,'p');gl.linkProgram(p);const u={};const n=gl.getProgramParameter(p,gl.ACTIVE_UNIFORMS);for(let i=0;i<n;i++){const a=gl.getActiveUniform(p,i).name;u[a]=gl.getUniformLocation(p,a);}return{p,u};}
const pBG=prog(LIB),pC=prog(FC),pB=prog(FB),pF=prog(FF);
gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);
gl.getExtension('EXT_color_buffer_float');
function tex(w,h,f){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);for(const k of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR);for(const k of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE);
 if(w)gl.texImage2D(gl.TEXTURE_2D,0,f?gl.RGBA16F:gl.RGBA8,w,h,0,gl.RGBA,f?gl.HALF_FLOAT:gl.UNSIGNED_BYTE,null);return t;}
function fbo(w,h){const t=tex(w,h,true),f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t,0);return{t,f,w,h};}
const BS=.6,F={bg:fbo(RW*BS|0,RH*BS|0),s:fbo(RW,RH),b1:fbo(RW>>2,RH>>2),b1t:fbo(RW>>2,RH>>2),b2:fbo(RW>>4,RH>>4),b2t:fbo(RW>>4,RH>>4)},tf=tex(),tg=tex();
function draw(p,dst,tx,u){gl.useProgram(p.p);gl.bindFramebuffer(gl.FRAMEBUFFER,dst?dst.f:null);gl.viewport(0,0,dst?dst.w:RW,dst?dst.h:RH);let i=0;for(const k in tx){gl.activeTexture(gl.TEXTURE0+i);gl.bindTexture(gl.TEXTURE_2D,tx[k]);gl.uniform1i(p.u[k],i++);}
 for(const k in u){const l=p.u[k],x=u[k];if(!l)continue;if(k=='uM'||k=='k'||k=='imp')gl.uniform1i(l,x);else if(typeof x=='number')gl.uniform1f(l,x);else gl['uniform'+x.length+'f'](l,...x);}gl.drawArrays(gl.TRIANGLES,0,3);}
let S; // 每幀狀態
function reset(t){S={t,m:0,A:[0,0,0,0],B:[0,0,0,0],C:[0,0,1,0],sx:0,sy:0,rot:0,zoom:1,zb:[.5,.5,0,0],ch:.0022,bl:.75,vg:.75,man:0,imp:0,th:.42,fl:[0,0,0,0],sat:1.05,br:1,gk:1};
 for(const [c,k] of [[cx,Q],[gx,Q/2]]){c.setTransform(1,0,0,1,0,0);c.globalAlpha=1;c.globalCompositeOperation='source-over';c.filter='none';c.clearRect(0,0,9999,9999);c.setTransform(k,0,0,k,0,0);c.lineJoin=c.lineCap='round';}
 gx.fillStyle='#000';gx.fillRect(0,0,W,H);gx.globalCompositeOperation='lighter';}
const both=f=>{for(const c of [cx,gx]){c.save();f(c);}},end=()=>{cx.restore();gx.restore();};
function shake(a,f=22){S.sx+=noise1(S.t*f)*a/W;S.sy+=noise1(S.t*f+77)*a/H;S.rot+=noise1(S.t*f*.8+31)*a*.00028;}
function flash(k,col=[1,1,1]){if(k>0)S.fl=[...col,clamp(k)];}
function composite(over){
 gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,true);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);
 for(const [t,c] of [[tf,fgC],[tg,glowC]]){gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,c);}
 draw(pBG,F.bg,{},{uT:S.t,uM:S.m,A:S.A,B:S.B,C:S.C});
 draw(pC,F.s,{bg:F.bg.t,fg:tf,gl:tg},{gk:S.gk});
 draw(pB,F.b1,{a:F.s.t},{k:0,d:[0,0]});
 for(let i=0;i<2;i++){draw(pB,F.b1t,{a:F.b1.t},{k:1,d:[(1+i)/F.b1.w,0]});draw(pB,F.b1,{a:F.b1t.t},{k:1,d:[0,(1+i)/F.b1.h]});}
 draw(pB,F.b2,{a:F.b1.t},{k:1,d:[1/F.b2.w,0]});for(let i=0;i<3;i++){draw(pB,F.b2t,{a:F.b2.t},{k:1,d:[(1+i)/F.b2.w,0]});draw(pB,F.b2,{a:F.b2t.t},{k:1,d:[0,(1+i)/F.b2.h]});}
 draw(pF,null,{s:F.s.t,b1:F.b1.t,b2:F.b2.t},{cam:[S.sx,S.sy,S.rot,S.zoom],zb:S.zb,fl:S.fl,mx:[S.sat,S.br,0,S.th],uT:S.t,ch:S.ch,bl:S.bl,vg:S.vg,man:S.man,imp:S.imp});
 ox.setTransform(1,0,0,1,0,0);ox.globalAlpha=1;ox.drawImage(glc,0,0);ox.setTransform(Q,0,0,Q,0,0);over&&over(ox);}
