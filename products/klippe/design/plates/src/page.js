// Builds try-it.html: the wall, and a plate that comes forward. All is inside the file.
const fs = require("fs"),
  B = require("./bundle.js");
const src = fs.readFileSync(
  __dirname + "/../../achievements/board4.js",
  "utf8",
);
const order = src.match(/const order=`([^`]+)`/)[1].split(" "),
  found = src.match(/const found=new Set\('([^']+)'/)[1].split(" ");
for (const k of ["DRAGON", "CAT", "HOMESICK"])
  if (!found.includes(k)) found.push(k);
const css = `${B.fonts}
:root{--page:#F0C3AE;--panel:#F3CBB8;--seam:#D79F88;--lip:#FBE3D6;--ink:#2C2440;color-scheme:light}
:root[data-night]{--page:#2C2440;--panel:#322A48;--seam:#1D1730;--lip:#463C60;--ink:#F3E7D6;color-scheme:dark}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}html{background:var(--page)}body{margin:0;color:var(--ink);font:17px/1.4 Instrument;background:var(--page);-webkit-user-select:none;user-select:none}
header{position:sticky;top:0;z-index:2;display:flex;justify-content:space-between;align-items:center;gap:8px;padding:max(14px,env(safe-area-inset-top)) 16px 10px;background:var(--page)}
header span{font:28px/1 Dela}header div{display:flex;gap:8px}
header button{font:15px Dela;color:#F3E7D6;background:#2C2440;border:1px solid #F3E7D6;border-radius:12px;min-height:44px;padding:0 14px}
main{display:grid;grid-template-columns:repeat(2,1fr);background:var(--panel);border-top:3px solid var(--seam)}
@media(min-width:600px){main{grid-template-columns:repeat(3,1fr)}}@media(min-width:900px){main{grid-template-columns:repeat(4,1fr)}}@media(min-width:1300px){main{grid-template-columns:repeat(5,1fr)}}@media(max-height:500px) and (min-width:600px){main{grid-template-columns:repeat(4,1fr)}}
main button{appearance:none;background:none;border:0;border-bottom:3px solid var(--seam);box-shadow:inset 0 2px 0 var(--lip);padding:12px 5px 11px;margin:0;min-width:0}
main canvas{display:block;width:100%;aspect-ratio:200/110;pointer-events:none}
button:focus-visible{outline:3px solid var(--ink);outline-offset:-4px;border-radius:12px}
dialog{position:fixed;inset:0;width:100vw;height:100dvh;max-width:none;max-height:none;border:0;padding:0;margin:0;background:none;overflow:hidden;color:#F3E7D6;touch-action:none}dialog::backdrop{background:none}
dialog i{position:absolute;inset:0;background:#1D1730;opacity:var(--dim,0)}dialog canvas{position:absolute;inset:0;width:100%;height:100%}
dialog p{position:absolute;left:24px;right:24px;margin:0 auto;max-width:560px;text-align:center;font:600 19px/1.35 Instrument;text-wrap:balance;will-change:transform}dialog p b{display:block;margin-top:10px;font:400 15px/1.3 Dela;color:#CFC0D8}@media(max-height:500px){dialog p{max-width:820px}dialog p b{margin-top:4px}}
dialog button{position:absolute;background:none;border:0;padding:0;border-radius:12px;transform-origin:50% 50%}dialog button:focus-visible{outline-color:#F3E7D6;outline-offset:2px}output{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
.gone canvas{visibility:hidden}`;
const app = `
const ORDER=${JSON.stringify(order)},FOUND=${JSON.stringify(found)}
const by=Object.fromEntries(LIST.map(a=>[a.key,a])),root=document.documentElement,main=document.querySelector('main'),dlg=document.querySelector('dialog'),big=dlg.querySelector('canvas'),say=dlg.querySelector('p'),code=dlg.querySelector('button'),tell=dlg.querySelector('output')
let all=false,night=matchMedia('(prefers-color-scheme:dark)').matches;const still=matchMedia('(prefers-reduced-motion:reduce)').matches||location.hash=='#still'
const state=k=>all||FOUND.includes(k)?0:by[k].state=='X'?1:2
// What is said of it: the sentence, the rarity. The same before and after, but a hint for some, and nothing for a hidden one.
const line=k=>{const a=by[k],s=state(k);return s==1?'Not found yet':s==2&&a.hint||a.text}
const label=k=>{const a=by[k],s=state(k),d=word1(a.degree);return s==1?'Not found yet. '+d:a.name+(s?', not found':'')+'. '+line(k)+'. '+d+(s?'':'. '+word1(SPREAD[k]))}
// Where an open plate is, and how wide. The plate and the words under it stand in the middle together.
const plan=()=>{const text=say.offsetHeight,w=Math.min(innerWidth-24,(innerHeight-text-64)*2,720),all=w/2+22+text;const top=Math.max(20,(innerHeight-all)*.46);return {w,x:innerWidth/2,y:top+w/4,text:top+w/2+22}}
const finds=k=>{const f=findOf(k);return k==window.oldFind?{place:'none',found:null}:{place:f.place,found:f}}
const small=makePlates(document.createElement('canvas')),large=makePlates(big)
const dpr=()=>Math.min(3,devicePixelRatio||1)
const cells={}
for(const k of ORDER){const b=document.createElement('button'),c=document.createElement('canvas');b.append(c);main.append(b);cells[k]={b,c};b.onclick=()=>open(k)}
let turnId=0
async function paint(k){const {b,c}=cells[k];b.ariaLabel=label(k);const w=Math.round(c.clientWidth*dpr()),h=Math.round(w*110/200);if(!w)return
 const q=await small.load(k,{k:Math.max(1.5,Math.ceil(w/200*2)/2),state:state(k),...finds(k)});small.clear(w,h);const row=ORDER.indexOf(k)
 small.draw(q,{x:w/2,y:w*.263,w:w*.955,open:0,state:state(k),night:+night,shadow:1,drop:2.2,tilt:[.12*Math.sin(row*2.1),.1*Math.cos(row*1.3)],ink:night?'#F3E7D6':'#2C2440'})
 c.width=w;c.height=h;c.getContext('2d').drawImage(small.canvas,0,0);small.free(q)}
let queue=[];const seen=new IntersectionObserver(es=>{for(const e of es)if(e.isIntersecting){queue.push(e.target.k);seen.unobserve(e.target)}run()},{rootMargin:'400px'})
let busy=false;async function run(){if(busy)return;busy=true;while(queue.length){await paint(queue.shift());await new Promise(r=>setTimeout(r))}busy=false;window.painted=true}
function again(){root.toggleAttribute('data-night',night);document.querySelector('header span').textContent=(all?79:FOUND.length)+'/79';document.querySelector('#all').textContent=all?FOUND.length+' found':'All 79';document.querySelector('#night').textContent=night?'Day':'Night';queue=[];seen.disconnect();for(const k of ORDER){cells[k].b.k=k;seen.observe(cells[k].b)}}
document.querySelector('#all').onclick=()=>{all=!all;again()};document.querySelector('#night').onclick=()=>{night=!night;again()}
let wide=innerWidth;addEventListener('resize',()=>{if(innerWidth!=wide){wide=innerWidth;again()}})
// The plate that is open.
let now=null
const out=x=>1-Math.pow(1-x,3),clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),mix=(a,b,t)=>a+(b-a)*t
function show(o){ // u: 0 on the wall and 1 open. tilt, spin in radians, turn of the bolts, run of the light.
 const D=dpr(),W=Math.round(innerWidth*D),H=Math.round(innerHeight*D),r=o.rect,at=plan(),end=at.w
 const u=o.u,e=u,w=mix(r.width*.955,end,e),x=mix(r.left+r.width/2,innerWidth/2,e),y=mix(r.top+r.width*.263,at.y,e)
 large.clear(W,H);const lift=Math.sin(Math.PI*clamp(u,0,1));const [tx,ty]=o.tilt
 large.draw(o.q,{x:x*D,y:y*D,w:w*D,open:clamp(u,0,1),state:o.state,night:+night,tilt:[mix(o.base[0],tx,clamp(u,0,1)),mix(o.base[1],ty,clamp(u,0,1))],yaw:-tx*.30*u+o.spin+(o.lean||0)*lift,pitch:-ty*.22*u-.30*lift,thick:u>.02?8:0,shadow:1,drop:mix(2.2,13,u),holo:o.holo==null?.95*clamp((Math.hypot(tx,ty)-.10)/.4,0,1)*u:o.holo,turn:o.turn||0,press:o.press||0,run:o.run==null?-1:o.run,ink:mix(0,1,u)>.5||night?'#F3E7D6':'#2C2440'})
 dlg.style.setProperty('--dim',.93*clamp(u,0,1));say.style.top=at.text+'px'
 // The words come up from under the edge of the screen, with the plate. Nothing fades, but for Reduce Motion, where nothing moves.
 say.style.transform='translateY('+(1-u)*(innerHeight-at.text+12)+'px)'}
async function open(k,film){const a=by[k],s=state(k);const {c,b}=cells[k];const q=await large.load(k,{k:Math.min(8,Math.max(4,Math.ceil(Math.min(innerWidth,720)*dpr()/200*1.1))),state:s,...finds(k)});const row=ORDER.indexOf(k)
 now={k,q,state:s,rect:c.getBoundingClientRect(),u:0,to:1,tilt:[0,0],aim:[0,0],spin:0,spinTo:0,base:[.12*Math.sin(row*2.1),.1*Math.cos(row*1.3)],turn:0,run:-1,lean:(c.getBoundingClientRect().left+c.clientWidth/2<innerWidth/2?1:-1)*.35}
 tellIt(k);dlg.ariaLabel=label(k);code.hidden=true;tell.textContent='';dlg.style.opacity=still?0:1;dlg.showModal();show(now);b.classList.add('gone')
 if(film)return;askTilt();now.t0=performance.now();last=now.t0;requestAnimationFrame(tick)}
let last=0
const tellIt=k=>{const b=document.createElement('b');b.textContent=word1(by[k].degree);say.replaceChildren(line(k),b)}
function tick(t){const o=now;if(!o)return;const dt=Math.min(.033,(t-last)/1000);last=t
 if(still){dlg.style.opacity=Math.abs(1-o.to-clamp((t-o.t0)/200,0,1));o.u=1;o.spin=o.spinTo;o.tilt=[0,0];o.holo=0}
 else{const s=(t-o.t0)/1000;if(o.to){o.turn=Math.min(1,s/.14)*1.57;o.u=s<.09?0:back((s-.09)/.46)}else{o.u=1-out(clamp(s/.32,0,1));o.turn=(1-clamp((s-.3)/.14,0,1))*1.57}
  const k=1-Math.exp(-dt*9);o.tilt=o.tilt.map((v,i)=>v+(o.aim[i]*o.to-v)*k);o.spin+=(o.spinTo-o.spin)*(1-Math.exp(-dt*8))
  if(by[o.k].degree=='legendary'&&o.state==0&&o.to)o.run=s>.5&&s<1.7?(s-.5)/1.2-.25:-1}
 show(o)
 if(!o.to&&(t-o.t0)>(still?200:460)){cells[o.k].b.classList.remove('gone');dlg.close();large.free(o.q);cells[o.k].b.focus({preventScroll:true});now=null;return}
 requestAnimationFrame(tick)}
const back=x=>{x=clamp(x,0,1);const c=1.25;return 1+(c+1)*Math.pow(x-1,3)+c*Math.pow(x-1,2)}
const shut=()=>{if(now&&now.to){code.hidden=true;tell.textContent='';now.to=0;now.t0=performance.now();now.spinTo=Math.round(now.spin/(2*Math.PI))*2*Math.PI;now.run=-1}}
const rear=()=>now&&Math.round(now.spinTo/Math.PI)%2==1
const turned=()=>{const r=rear()&&!!now.q.key,f=findOf(now.k),{w,x,y}=plan(),u=w/200,c=TICKET,m=[KEY.x+KEY.w/2,KEY.y+KEY.h/2],tall=Math.max(44,KEY.h*u);code.hidden=!r;code.ariaLabel='Start run '+f.run.split('').join(' ')+' again';code.style.cssText='left:'+(x+(c.x-100+m[0]-m[1]*c.a)*u-KEY.w*u/2)+'px;top:'+(y+(c.y-50+m[1]+m[0]*c.a)*u-tall/2)+'px;width:'+KEY.w*u+'px;height:'+tall+'px;rotate:'+c.a+'rad';tell.textContent=rear()?now.q.said:label(now.k)}
const spin=()=>{if(now&&now.state==0){now.spinTo+=Math.PI;turned()}}
code.onpointerdown=e=>{e.stopPropagation();now.press=1};code.onpointerup=code.onpointerleave=e=>{e.stopPropagation();if(now)now.press=0};code.onkeydown=e=>{if(e.key==' '||e.key=='Enter')e.stopPropagation()}
code.onclick=()=>{const t='In the game, this starts run '+findOf(now.k).run+' again',k=now.k;tell.textContent=t;say.replaceChildren(t);setTimeout(()=>{if(now&&now.k==k)tellIt(k)},2400)}
let down=null,tilted=false
dlg.onpointerdown=e=>{down=[e.clientX,e.clientY,performance.now()]}
dlg.onpointermove=e=>{if(!now||(tilted&&!down))return;now.aim=[clamp((e.clientX/innerWidth-.5)*2.2,-1,1),clamp((e.clientY/innerHeight-.45)*-2.6,-1,1)]}
dlg.onpointerup=e=>{if(!down||!now)return;const m=Math.hypot(e.clientX-down[0],e.clientY-down[1]);down=null;if(m>9)return;const {w,y}=plan();const on=Math.abs(e.clientX-innerWidth/2)<w/2&&Math.abs(e.clientY-y)<w/4;on?spin():shut()}
dlg.oncancel=e=>{e.preventDefault();shut()}
dlg.onkeydown=e=>{if(!now)return;const m={ArrowLeft:[-.6,0],ArrowRight:[.6,0],ArrowUp:[0,.6],ArrowDown:[0,-.6]}[e.key];if(m){now.aim=m;e.preventDefault()}if(e.key==' '||e.key=='Enter'){spin();e.preventDefault()}}
let zero=null,asked=false
const lean=e=>{if(!now||e.gamma==null)return;tilted=true;const p=[e.gamma,e.beta];if(!zero)zero=p;zero=zero.map((v,i)=>v+(p[i]-v)*.004);if(down)return;now.aim=[clamp((p[0]-zero[0])/24,-1,1),clamp((zero[1]-p[1])/24,-1,1)]}
function askTilt(){zero=null;if(asked||still)return;asked=true;const D=window.DeviceOrientationEvent;if(!D)return;if(D.requestPermission)D.requestPermission().then(r=>r=='granted'&&addEventListener('deviceorientation',lean)).catch(()=>{});else addEventListener('deviceorientation',lean)}
Promise.all(['25px Dela','600 9px Instrument','500 9px Instrument','700 9px Instrument'].map(f=>document.fonts.load(f))).then(again)
window.film={FOUND,LIST,open,show,get now(){return now},set night(v){night=v;again()},set all(v){all=v;again()},end(){dlg.close();cells[now.k].b.classList.remove('gone');now=null}}
`;
const html = `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><title>Klippe, the plates</title><style>${css}</style>
<header><span>${found.length}/79</span><div><button id="all">All 79</button><button id="night">Night</button></div></header><main></main>
<dialog><i></i><canvas></canvas><p></p><button hidden></button><output></output></dialog>
<script>(()=>{${B.script.replace(" return {gl,load", " return {canvas,gl,load")}\n${app}})()</script></html>`;
fs.writeFileSync(__dirname + "/../try-it.html", html);
console.log(((html.length / 1024) | 0) + " kB");
module.exports = { order, found };
