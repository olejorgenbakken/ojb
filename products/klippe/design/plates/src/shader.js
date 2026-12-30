// The plate, for each point of it. p is in the units of the plate, 200 by 100, y down.
const VERT = `#version 300 es
in vec2 q;uniform mat4 M;out vec2 P;void main(){P=(q*.5+.5)*vec2(272.,172.)-36.;gl_Position=M*vec4((P-vec2(100.,50.))*vec2(1.,-1.)/100.,0.,1.);}`;
const FRAG = `#version 300 es
precision highp float;in vec2 P;out vec4 O;
uniform sampler2D uFar,uMid,uFront,uHero,uText,uBack,uClean;uniform vec3 uDirt;uniform float uRain,uPress;uniform vec4 uKey;uniform float uKeyTurn;
uniform vec2 uTilt;            // what the light and the depth follow, -1 to 1
uniform float uDegree;         // 0 painted, 1 bronze, 2 silver, 3 gold
uniform float uWay;            // 0 the sky is metal, 1 all in colour, 2 a coin, 3 pale sheeting
uniform float uState;          // 0 found, 1 hidden, 2 not found, 3 the back, 4 only the side of it
uniform float uTurn;uniform float uNight,uOpen,uHolo,uRun,uTab;
uniform vec3 uSky0,uSky1,uDeep,uInk;
uniform vec2 uSun;uniform float uPlace,uGlow,uSeed;
const vec2 C=vec2(100.,50.);
float hash(float n){return fract(sin(n*127.1)*43758.5453);}
float hash2(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);}
float n1(float x){float i=floor(x),f=fract(x);return mix(hash(i),hash(i+1.),f*f*(3.-2.*f));}
// Outline: round for painted and bronze, cut for silver and gold.
float outer(vec2 p){vec2 a=abs(p-C),h=vec2(100.,50.);
 if(uDegree<1.5){float r=uDegree<.5?8.:12.;vec2 k=a-h+r;return length(max(k,0.))+min(max(k.x,k.y),0.)-r;}
 return max(max(a.x-h.x,a.y-h.y),(a.x+a.y-(h.x+h.y-13.))*.7071);}
float wide(){return uDegree<.5?5.:6.4;}
// The place for the word on top, which is part of the frame when the plate is open.
float tab(vec2 p){float w=uTab,b=mix(-4.,15.6,uOpen);vec2 a=vec2(abs(p.x-100.),p.y);float s=uDegree<1.5?.3:.62;return max(a.x+(a.y-b)*s-w+3.,a.y-b);}
float inner(vec2 p){float i;if(uDegree<1.5){i=outer(p)+wide();}else{vec2 a=abs(p-C),h=vec2(100.,50.)-wide();i=max(max(a.x-h.x,a.y-h.y),(a.x+a.y-(h.x+h.y-9.))*.7071);}return max(i,-tab(p));}
float ridge(float x,float w){return smoothstep(0.,w,x);}
float height(vec2 p){float o=-outer(p),i=inner(p);
 if(uDegree<.5)return min(ridge(o,1.6),ridge(i,1.2))*.7;
 if(uDegree<1.5)return min(sqrt(clamp(o/3.4,0.,1.)),sqrt(clamp(i/2.6,0.,1.)))*2.;
 if(uDegree<2.5)return min(clamp(o/2.2,0.,1.),clamp(i/1.8,0.,1.))*1.7;
 float h=min(clamp(o/1.5,0.,1.),clamp(i/1.4,0.,1.))*1.8;return h-1.5*smoothstep(1.9,2.5,o)*(1.-smoothstep(3.1,3.7,o));}
vec3 hex(int c){return vec3(float((c>>16)&255),float((c>>8)&255),float(c&255))/255.;}
// From the darkest to the lightest of a metal, as in Alloy.
vec3 ramp(float v){v=clamp(v,0.,1.2);vec3 a,b,c,d;
 if(uDegree<.5){if(uWay==2.){a=hex(0x3A2C4C);b=hex(0x7E6A8C);c=hex(0xC4B2BC);d=hex(0xF7EDE0);}else{a=hex(0x8C7C8E);b=hex(0xC9B8B0);c=hex(0xF3E7D6);d=hex(0xFFFAF0);}}
 else if(uDegree<1.5){a=hex(0x5A2C18);b=hex(0xA9613A);c=hex(0xE3A077);d=hex(0xFFE0C4);}
 else if(uDegree<2.5){a=hex(0x474C58);b=hex(0x8E95A1);c=hex(0xCBD0D8);d=hex(0xFFFFFF);}
 else{a=hex(0x6A4608);b=hex(0xBC8A1E);c=hex(0xEEC84C);d=hex(0xFFF6C4);}
 return v<.33?mix(a,b,v/.33):v<.7?mix(b,c,(v-.33)/.37):mix(c,d,(v-.7)/.3);}
// What a side of metal sees: the ground, a line of light at the edge of the sky, the sky and the sun.
float shine(vec3 n){vec3 r=reflect(vec3(0,0,-1),n);float y=r.y+uTilt.y*.55,x=r.x+uTilt.x*.7;
 float polish=uDegree<.5?.2:uDegree<1.5?.5:uDegree<2.5?.75:.9;
 float s=mix(.34,.62,smoothstep(-.5,.6,y))+.22*n.y+.05;
 s+=polish*.55*exp(-pow((y-.12+.25*x)/(.42-.26*polish),2.));
 s+=polish*.8*pow(max(0.,dot(normalize(vec3(-.42+uTilt.x*.8,.62-uTilt.y*.5,.66)),r)),mix(8.,30.,polish));
 return s;}
vec4 tx(sampler2D t,vec2 p,float lod){vec2 u=(p+16.)/vec2(232.,134.);vec4 c=lod<0.?texture(t,u):textureLod(t,u,lod);return c;}
// The picture has another size and height when the plate is open.
vec2 art(vec2 p){float s=mix(1.06,.98,uOpen),y=mix(68.,67.,uOpen);return vec2((p.x-100.)/s+100.,(p.y-y)/s+57.);}
vec4 word(vec2 p,float row){vec2 u;
 if(row<.5)u=vec2(p.x,p.y-65.);                 // name, 0 to 34
 else u=vec2(p.x,p.y-2.6+52.);                                   // the place, 52 to 68
 float lo=row<.5?0.:52.,hi=row<.5?34.:68.;
 if(u.y<lo||u.y>hi||u.x<0.||u.x>200.)return vec4(0);return texture(uText,u/vec2(200.,70.));}
// The hidden pattern of each kind: what the ground is made of there.
float ln(float x,float w){float f=abs(fract(x)-.5)*2.;float a=fwidth(x)*1.5;return smoothstep(1.-w-a,1.-w+a,f);}
float pattern(vec2 p){int k=int(uPlace+.5);
 if(k==0)return ln(p.y/6.+noise(p*vec2(.022,.05))*2.2,.22);
 if(k==1)return ln((p.y+5.*sin(p.x*.07)+3.*sin(p.x*.031+2.))/5.,.24);
 if(k==2){vec2 c=vec2(150.,44.);float d=length((p-c)*vec2(1.,1.15));return ln(d/5.+noise(p*.06)*.9,.24);}
 if(k==3){vec2 a=p/15.;float r=ln(a.y,.1);return max(r,max(ln(a.x+a.y*.5,.1),ln(a.x-a.y*.5,.1)));}
 if(k==4){float d=min(length((p-vec2(52.,60.))*vec2(.6,1.3)),length((p-vec2(150.,48.))*vec2(.6,1.3)));return ln(d/5.5,.22);}
 if(k==5){float y=floor(p.y/8.);vec2 u=vec2(fract(p.x/14.+.5*mod(y,2.))*14.-7.,fract(p.y/8.)*8.);return smoothstep(.9,.4,abs(length(u*vec2(1.,.95))-6.6))+0.;}
 if(k==6)return ln(noise(p*.022+3.)*9.+noise(p*.05)*1.5,.2);
 if(k==7){return max(ln((p.x+p.y)/7.,.16),ln((p.x-p.y)/7.,.16));}
 if(k==8){float v=abs(fract(p.x/22.)-.5)*22.;return ln((p.y+v)/8.,.3);}
 vec2 s=vec2(1.,1.732),h=p/11.;vec2 a=mod(h,s)-s*.5,b=mod(h-s*.5,s)-s*.5;vec2 g=dot(a,a)<dot(b,b)?a:b;g=abs(g);float d=max(dot(g,s*.5),g.x);return smoothstep(.36,.4,d)*(1.-smoothstep(.45,.49,d))+smoothstep(.2,.17,length(g))*smoothstep(.1,.13,length(g));}
// How the back goes in and out: the letters and the picture are the wrong way round and sunk, as they were pressed from the front.
float relief(vec2 p){vec2 m=vec2(200.-p.x,p.y);float n=word(m,0.).r,in0=smoothstep(.5,-2.,inner(p));vec4 q=tx(uHero,art(m),1.2);float h=(q.a*.62+dot(q.rgb,vec3(.3,.59,.11))*.75)*in0;return -n*1.1-h*.8*(1.-n);}
float soft(vec2 v){mat2 m=mat2(.8,.6,-.6,.8);float a=noise(v)*.5;v=m*v*2.03+7.;a+=noise(v)*.27;v=m*v*2.01+3.;a+=noise(v)*.15;v=m*v*2.02;return a+noise(v)*.08;}
// Drops of dirt that dried where they hit.
float drops(vec2 v,float have){vec2 c=floor(v),f=fract(v);float b=0.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 o=vec2(x,y),q=c+o;if(hash2(q+3.7)>have)continue;vec2 d=f-o-vec2(hash2(q),hash2(q+9.1));float r=.10+.26*hash2(q+5.3);d.x*=1.+.5*hash2(q+2.);b=max(b,smoothstep(r,r*.55,length(d)));}return b;}
vec3 raw(float v){if(uDegree>.5)return ramp(v);v=clamp(v,0.,1.1);vec3 a=hex(0x55525F),b=hex(0x96929D),c=hex(0xC9C5CC),d=hex(0xFAF7F8);return v<.33?mix(a,b,v/.33):v<.7?mix(b,c,(v-.33)/.37):mix(c,d,(v-.7)/.3);}
vec3 screen(vec3 a,vec3 b){return 1.-(1.-a)*(1.-b);}
float lum(vec3 c){return dot(c,vec3(.3,.59,.11));}
void main(){vec2 p=P;float o=outer(p),aa=fwidth(o)*.75+1e-4;if(uState>4.5){float a=smoothstep(mix(5.,26.,uOpen),mix(-3.,-12.,uOpen),o);a=a*a*mix(.42,.6,uOpen);O=vec4(hex(0x1A1429)*a,a);return;}float cover=1.-smoothstep(-aa,aa,o);if(cover<=0.)discard;
 if(uState>4.1&&uState<4.5&&inner(p)<-.6)discard;
 if(uState>3.5&&uState<4.5){O=vec4(ramp(.12+.2*smoothstep(80.,20.,p.y)+.1*n1(p.x*1.3)),1.)*cover;return;}
 float i=inner(p),frame=smoothstep(-aa,aa,i);
 vec2 e=vec2(.18,0.);vec3 nf=normalize(vec3(height(p-e.xy)-height(p+e.xy),height(p+e.yx)-height(p-e.yx),.55));
 if(uState>2.5&&uState<3.5)nf.xy*=-.8;
 nf=normalize(nf+vec3((p.x-100.)/100.*.16,(50.-p.y)/50.*.16,0.));
 vec3 col;float alpha=1.;
 bool rear=uState>2.5&&uState<3.5;vec3 metal=rear?raw(shine(nf)*.9):ramp(shine(nf));
 // Bolts, in the two upper corners of the picture.
 float side=p.x<100.?-1.:1.;vec2 bc=vec2(100.+side*(uDegree<.5?86.5:85.),uDegree<.5?13.5:15.);vec2 bp=p-bc;float bd=length(bp);
 float ang=1.05*side+.5+uSeed*3.+uTurn;float sl=abs(dot(bp,vec2(cos(ang),sin(ang))));
 if(uState>2.5||(uState>.5&&uState<1.5)){
  // The back: bare metal, as it was pressed.
  float v=.42+.14*n1(p.x*2.2+noise(p*.3)*2.)+.18*exp(-pow((p.x-100.-uTilt.x*140.+(p.y-50.)*.5)/34.,2.));
  vec3 grey=mix(hex(0x5A5864),hex(0xC9C4CC),clamp(v,0.,1.));
  if(uState<1.5){float rb=smoothstep(3.,1.4,abs(abs(p.y-50.)-15.))*step(abs(p.x-100.),68.);float up=smoothstep(3.4,1.6,abs(abs(p.y-51.2)-15.))*step(abs(p.x-100.),68.);grey+=(.16*rb-.2*max(0.,up-rb));col=grey;}
  else{
   vec2 q=vec2(.38,0.),uv=p/vec2(200.,100.),m=vec2(200.-p.x,p.y);
   vec3 nb=normalize(vec3(relief(p-q)-relief(p+q),relief(p+q.yx)-relief(p-q.yx),.95));
   float dent=clamp(-relief(p),0.,1.);
   nb=normalize(nb+vec3((p.x-100.)/100.*.10+.05*(noise(p*.05)-.5),(50.-p.y)/50.*.10,0.));
   float brush=n1(p.y*3.1+noise(p*vec2(.03,.4))*3.);
   float lit=shine(nb)+.10*(brush-.5)+.20*exp(-pow((p.x-100.-uTilt.x*150.+(p.y-50.)*.6)/30.,2.));
   vec4 st=texture(uBack,uv);float clean=texture(uClean,uv).r;
   lit=lit*.86-.10*dent;
   col=raw(lit);
   // Scratches, from everything that lay on it.
   for(int k=0;k<7;k++){float s=float(k)+floor(uSeed*37.)*7.;vec2 c0=vec2(20.+160.*hash(s),14.+72.*hash(s+.3));float an=-.5+hash(s+.7);vec2 dv=vec2(cos(an),sin(an)),w=p-c0;float al=dot(w,dv),ac=abs(w.x*dv.y-w.y*dv.x+.004*al*al*(hash(s+.9)-.5));float ln2=smoothstep(.34,.0,ac)*smoothstep(4.+16.*hash(s+.5),0.,abs(al));col+=.20*ln2;}
   // Each metal gets old in its own way: tin rusts, bronze goes green, silver goes dark, and gold never does.
   float side0=p.x<100.?-1.:1.;vec2 h0=vec2(100.+side0*(uDegree<.5?86.5:85.),uDegree<.5?13.5:15.);vec2 hp=p-h0;float r0=length(hp);
   float nz=soft(p*.5),drip=smoothstep(2.6,.3,abs(hp.x+1.2*(noise(vec2(p.y*.16,side0))-.5)))*smoothstep(34.,0.,hp.y)*step(0.,hp.y);
   float old=max(smoothstep(10.5,4.,r0+5.*nz),drip*.8*(.5+nz));float rim=smoothstep(9.,0.,-i+5.5*nz);
   if(uDegree<.5){col=mix(col,hex(0xF3E7D6)*.96,.8*smoothstep(7.5,1.,-i+7.*(soft(p*.35+9.)-.3)+2.5*(noise(p*3.)-.5)));col=mix(col,mix(hex(0x6A3018),hex(0xB4622E),nz),old*.86);}
   else if(uDegree<1.5)col=mix(col,mix(hex(0x2F6A60),hex(0x7DBBA2),nz),clamp(max(old,rim*.8)+.5*dent*smoothstep(.45,.75,nz),0.,1.)*.72);
   else if(uDegree<2.5)col=mix(col,mix(hex(0x2A2838),hex(0x5C5468),nz),clamp(max(old,rim)+.35*dent,0.,1.)*.62);
   // Dirt from the place it was found in, thrown up from below. Rain has run through it.
   float fall=p.y+15.*(noise(vec2(p.x*.045,uSeed*9.))-.5)+26.*(soft(p*.09)-.5);float dirt=smoothstep(62.,97.,fall)*(.55+.6*soft(p*.8));float spat=max(drops(p*.16+uSeed*50.,.30*smoothstep(30.,80.,p.y)),drops(p*.42+uSeed*20.,.55*smoothstep(40.,92.,p.y)));
   float run=uRain*smoothstep(.62,.75,n1(p.x*.42+uSeed*20.))*smoothstep(20.,60.,p.y);
   dirt=clamp(max(dirt,spat*.92)*(1.-.85*run)+.32*dent*smoothstep(30.,80.,p.y),0.,1.)*(1.-.86*clean);
   col=mix(col,uDirt*(.72+.5*nz),dirt*.82);
   // The hidden pattern is cut in the metal here too.
   if(uHolo>0.){float qh=((p.x-100.)*.86+(p.y-50.)*.5)/100.;float b=exp(-pow((qh-uTilt.x*1.5+uTilt.y*.7)/.42,2.));vec3 hue=.55+.45*cos(6.283*(qh*1.1-uTilt.x*1.3+vec3(.02,.36,.66)));col=screen(col,hue*pattern(m)*b*uHolo*.42*(1.-dirt));}
   // Where something sat for years the metal is clean, with a line of old glue round it.
   float glue=smoothstep(.12,.45,clean)*(1.-smoothstep(.55,.92,clean));col=mix(col,min(col*1.12,1.),clean*.8);col=mix(col,hex(0x5A4A3A),glue*.38);
   // What was put on it.
   {float sh=textureLod(uBack,(p-vec2(.9,1.2)-uTilt*vec2(-.5,.5))/vec2(200.,100.),3.).a;col*=1.-.42*sh*(1.-st.a);}
   vec3 on=st.rgb/max(st.a,.001);if(uPress>0.){vec2 kp=p-uKey.xy;kp=vec2(kp.x*cos(uKeyTurn)+kp.y*sin(uKeyTurn),kp.y*cos(uKeyTurn)-kp.x*sin(uKeyTurn));vec2 kd=abs(kp)-uKey.zw*.5+5.;float ks=length(max(kd,0.))-5.;on=mix(on,on*.75+hex(0x54486E)*.55,uPress*smoothstep(.4,-.4,ks));}on+=vec3(1.,.97,.92)*.07*exp(-pow((p.x-100.-uTilt.x*150.+(p.y-50.)*.6)/22.,2.));
   col=mix(col,on,st.a);
   col*=mix(1.,mix(.84,.99,st.a),uNight);
  }
  float shd=smoothstep(3.5,0.,-i);col*=1.-.35*shd;
 }else if(uState>1.5){
  // Not found: an empty holder.
  alpha=0.;col=vec3(0);float shd=smoothstep(4.,0.,-i)*.32;alpha=shd;col=uDeep*shd;float pane=.93*uOpen;col=mix(col,hex(0x1D1730),pane);alpha=mix(alpha,1.,pane);
  float m=word(p,0.).g;col=mix(col,uInk,m);alpha=mix(alpha,1.,m);
 }else{
  vec2 t=uTilt*vec2(1.,-1.);
  vec2 a=art(p);float px=1.;
  vec4 far=tx(uFar,a-t*5.2,-1.),mid=tx(uMid,a-t*3.4,-1.),fr=tx(uFront,a-t*1.7,-1.),he=tx(uHero,a+t*.9,-1.);
  vec2 li=vec2(1.5,2.)+uTilt*vec2(-2.4,2.);
  float sMid=tx(uMid,a-t*3.4-li,3.6).a,sFr=tx(uFront,a-t*1.7-li,3.6).a,sHe=tx(uHero,a+t*.9-li*1.3,3.2).a;
  // The sky.
  vec2 s=p-vec2(uSun.x,mix(68.,67.,uOpen)+(uSun.y-57.)*mix(1.06,.98,uOpen))+t*7.;float th=atan(s.x,-s.y),dist=length(s);
  float fib=n1(th*140.)*.5+n1(th*61.+7.)*.3+n1(th*23.)*.2;
  float phi=-.62+uTilt.x*1.5+uTilt.y*.6;
  float lobe=exp(-pow(sin(th-phi)/.24,2.))+.6*exp(-pow(sin(th-phi-1.35)/.16,2.));
  float v=.5+.13*(fib-.5)+.36*lobe*(.75+.5*fib)+.3*exp(-dist/26.)-.06*uNight;
  vec3 sky;bool painted=uDegree<.5;vec3 ps=mix(uSky0,uSky1,clamp(p.y/58.,0.,1.));
  if(uWay==0.)sky=painted?ps+.035*lobe:ramp(v);
  else if(uWay==1.)sky=ps+.03*lobe;
  else if(uWay==2.)sky=ramp(v*.92);
  else sky=mix(ps,hex(0xFBF6EC),smoothstep(16.,50.,p.y));
  vec3 land=sky;
  vec2 g1=vec2(.7,0.);
  if(uWay==2.){
   // A coin: each depth a step, with light on its upper edges.
   float L=.0,k;vec3 c=ramp(v*.86);float e1=tx(uFar,a-t*2.-.7,1.).a-tx(uFar,a-t*2.+.7,1.).a,e2=tx(uMid,a-t*1.5-.7,1.).a-tx(uMid,a-t*1.5+.7,1.).a,e3=tx(uFront,a-.7,1.).a-tx(uFront,a+.7,1.).a,e4=tx(uHero,a-.8,1.2).a-tx(uHero,a+.8,1.2).a;
   vec4 f=tx(uFar,a-t*2.,-1.),m=tx(uMid,a-t*1.5,-1.),r=tx(uFront,a,-1.),h=tx(uHero,a,-1.);
   float gl=.16*exp(-pow((p.x-100.-uTilt.x*150.+(p.y-50.)*.7)/30.,2.));
   #define UN(x) (x.a>.001?lum(x.rgb/x.a):0.)
   c=mix(c,ramp(.36+.3*UN(f)+gl),f.a);c=mix(c,ramp(.3+.34*UN(m)+gl),m.a);c=mix(c,ramp(.06+.42*UN(r)+gl*.6),r.a);c*=1.-.35*sHe*(1.-h.a);
   float hl=UN(h);c=mix(c,ramp(.02+hl*.98+gl*1.6),h.a);c+=(-e1*.12-e2*.16-e3*.2-e4*.38);land=c;
  }else{
   land*=1.-.16*sMid-.1*sFr;land=mix(land,far.rgb/max(far.a,.001),far.a*(1.-.12*sMid));
   land*=1.-.12*sMid*(1.-mid.a);land=mix(land,mid.rgb/max(mid.a,.001),mid.a);
   land*=1.-.2*sFr*(1.-fr.a);land=mix(land,fr.rgb/max(fr.a,.001),fr.a);
   if(uWay==3.){float w=smoothstep(66.,74.,p.y);land=mix(mix(land,hex(0xFBF6EC),.22),hex(0xFBF6EC),w*.93);}
   land*=1.-.42*sHe*(1.-he.a);
   float ed=tx(uHero,a+t*.9-vec2(.45,.6),.6).a-tx(uHero,a+t*.9+vec2(.45,.6),.6).a;
   vec3 hc=he.rgb/max(he.a,.001);hc+=-ed*.34;land=mix(land,hc,he.a);
   if(uWay==3.){float w=smoothstep(66.,74.,p.y);land=mix(land,hex(0xFBF6EC),w*.93);}
   // Lacquer over the print.
   float q=(p.x-100.)*.8+(p.y-50.)*.9;land+=vec3(1.,.97,.92)*.085*exp(-pow((q-uTilt.x*170.-20.)/24.,2.))*(1.-.6*float(uWay==0.&&!painted)*(1.-max(max(far.a,mid.a),max(fr.a,he.a))));
   // The lamps of a car reach it at night.
   vec3 nt=vec3(.6,.6,.8)+vec3(.62,.52,.3)*exp(-pow(length((p-vec2(100.+uTilt.x*90.,46.-uTilt.y*40.))*vec2(.62,1.))/46.,2.));land*=mix(vec3(1.),min(nt,vec3(1.18)),uNight);
  }
  // The hidden pattern.
  if(uHolo>0.){float q=((p.x-100.)*.86+(p.y-50.)*.5)/100.;float b=exp(-pow((q-uTilt.x*1.5+uTilt.y*.7+.0)/.42,2.));float k=pattern(p-t*1.2)*b*uHolo;
   vec3 hue=.55+.45*cos(6.283*(q*1.1-uTilt.x*1.3+vec3(.02,.36,.66)));hue=mix(vec3(lum(hue)),hue,.78)*vec3(1.05,1.,1.05);
   land=screen(land,hue*k*(.62-.25*he.a));land+=hue*.10*b*uHolo*(1.-he.a);}
  // The letters: a dark print under them, their shadow, and the raised metal.
  vec4 nm=word(p,0.);float nsh=word(p-li*.9,0.).r;
  if(uWay==3.){land*=1.-.25*nsh*(1.-nm.g);}
  else{land=mix(land,uDeep*mix(.86,.8,uNight),nm.b*(uWay==2.?.0:.96));land*=1.-.5*nsh*(1.-nm.g);}
  vec2 w=vec2(.4,0.);vec3 nn=normalize(vec3(word(p-w.xy,0.).r-word(p+w.xy,0.).r,word(p+w.yx,0.).r-word(p-w.yx,0.).r,.6));
  float sv=shine(normalize(nn+vec3((p.x-100.)/100.*.2,(76.-p.y)/50.*.3,0.)));
  vec3 lt=painted&&uWay!=2.?hex(0xF6ECDD)*(.9+.16*(sv-.4)+.35*(sv-.55)*step(.55,sv)):ramp(max(sv*.8+.3,.6+.25*(sv-.4)));
  if(painted&&uWay!=2.)lt=hex(0xF6ECDD)*clamp(.82+.3*sv,.84,1.06);
  if(uWay==3.)lt=uDeep*(.85+.5*max(0.,sv-.35));
  if(!painted)lt*=1.-.1*uNight;
  land=mix(land,lt,nm.g);
  col=land;float shd=smoothstep(3.2,0.,-i);col*=1.-.34*shd*(uWay==3.?.5:1.);
 }
 // The frame over it, with a light that runs along it on a legendary one.
 float runs=0.;if(uRun>=0.){float an=atan((p.y-50.)*2.,p.x-100.);float dd=abs(mod(an-uRun*6.2832+3.1416,6.2832)-3.1416);runs=exp(-dd*dd*9.);}
 if(uDegree<.5&&uWay!=2.&&!rear)metal=hex(0xF7EEE0)*clamp(.62+.62*shine(nf)*.8,.6,1.04);
 float onTab=smoothstep(.6,-.4,tab(p))*uOpen;
 if(uDegree>.5||uWay==2.)metal=mix(metal,ramp(max(.74,shine(nf)*.9+.2)),onTab*smoothstep(1.4,2.2,inner(p))*smoothstep(4.6,7.,p.y)*.85);
 metal*=mix(1.,.86,uNight);metal+=runs*.6;
 float pl=rear?0.:word(p,2.).g*uOpen*onTab;metal=mix(metal,hex(0x1A1429),pl);
 if(rear){metal=mix(metal,uDirt*.8,.55*smoothstep(70.,100.,p.y)*soft(p*.5));if(uDegree<.5)metal=mix(metal,hex(0xF3E7D6),.62+.3*(soft(p*.5+9.)-.4));frame*=.86;}
 col=mix(col,metal,frame);alpha=mix(alpha,1.,frame);
 // Bolts.
 float br=3.7;if(bd<br+2.5&&frame<.99){float in1=1.-smoothstep(br-aa,br+aa,bd);
  if(uState>.5&&uState<3.5){col=mix(col,uState>1.5&&uState<2.5?uInk:hex(0x2C2440),(uState>1.5&&uState<2.5?.5:1.)*smoothstep(br*.75,br*.62,bd)*(uState>2.5?1.:1.));if(uState>1.5&&uState<2.5)alpha=max(alpha,smoothstep(br*.75,br*.62,bd)*.5);}
  else{col*=1.-.4*smoothstep(br+2.2,br-.5,length(bp-vec2(.5,.9)));vec3 bn=normalize(vec3(bp.x,-bp.y,2.6+3.*(1.-bd/br)));float bv=shine(bn);vec3 bcx=uDegree<.5&&uWay!=2.?hex(0xD8CDD0)*(.55+.6*bv):ramp(bv+.05);bcx*=1.-.72*smoothstep(.85,.6,sl)*step(bd,br*.78);col=mix(col,bcx,in1);}}
 O=vec4(clamp(col,0.,1.2),alpha)*cover;}`;
if (typeof module != "undefined") module.exports = { VERT, FRAG };
