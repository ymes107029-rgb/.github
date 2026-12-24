// 用法: node render.js 開始幀 結束幀 fps 倍率 輸出.mp4   或   node render.js still 倍率 輸出前綴 t1 t2 …
const {chromium}=require('playwright'),{spawn}=require('child_process'),fs=require('fs');
(async()=>{const a=process.argv.slice(2),still=a[0]=='still',q=still?a[1]:a[3];
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--allow-file-access-from-files']}),p=await b.newPage();
 p.on('pageerror',e=>{console.error('ERR',e.message);process.exitCode=1;});await p.goto(`file://${__dirname}/src/index.html?q=${q}`);await p.evaluate(()=>window.ready.then(()=>1));
 const shot=t=>p.evaluate(async t=>{renderAt(t);return out.toDataURL('image/jpeg',.95);},t).then(d=>Buffer.from(d.split(',')[1],'base64'));
 if(still){for(const t of a.slice(3))fs.writeFileSync(`${a[2]}${String(Math.round(t*100)).padStart(5,'0')}.jpg`,await shot(+t));}
 else{const [s,e,fps]=a.map(Number),f=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-c:v','mjpeg','-r',fps,'-i','-','-c:v','libx264','-preset','veryfast','-crf','12','-pix_fmt','yuv420p','-threads','1',a[4]],{stdio:['pipe','inherit','inherit']});
  const done=new Promise(r=>f.on('close',r));const t0=Date.now();for(let i=s;i<e;i++){if(!f.stdin.write(await shot(i/fps)))await new Promise(r=>f.stdin.once('drain',r));if((i-s)%100==99)console.log(i,((Date.now()-t0)/(i-s+1)).toFixed(0)+'ms/f');}f.stdin.end();await done;}
 await b.close();})();
