// ---- shaders -------------------------------------------------------------
const GL_HEAD = `#version 300 es
precision highp float; precision highp int; precision highp sampler3D; precision highp sampler2D; precision highp sampler2DShadow;
const float PI=3.14159265;
uniform float uBW; uniform float uT, uLampI, uWinI, uWin2, uDust;
uniform vec3 uCam, uLamp, uBF, uBR, uBU, uMoonD, uMoonC, uSkyD, uWinP, uWinN;
uniform sampler2D uTc;
uniform sampler3D uN3;
vec4 n3(vec3 p){ return texture(uN3,p); }
float tcAt(float az){ float u=clamp((az-(${AZ0.toFixed(3)}))/(${(AZ1 - AZ0).toFixed(3)}),0.,1.)*${(TCN - 1).toFixed(1)}; int i=int(u); return mix(texelFetch(uTc,ivec2(i,0),0).r, texelFetch(uTc,ivec2(min(i+1,${TCN - 1}),0),0).r, fract(u)); }
float bearing(vec3 p){ return atan(p.z-uLamp.z,p.x-uLamp.x); }
const float WL=${W_LIFE.toFixed(4)}, WO=${W_OUT.toFixed(4)};
float beamP(vec3 P){ vec3 d=P-uLamp; float f=dot(d,uBF); if(f<=.01) return 0.; vec2 q=vec2(dot(d,uBR),dot(d,uBU))/f/vec2(uBW,${Math.tan(BEAM_H).toFixed(4)}); float r=length(q); return smoothstep(1.,.90,r)*(.86+.5*smoothstep(.70,.91,r)); }
float beamAir(vec3 P){ vec3 d=P-uLamp; float f=dot(d,uBF); if(f<=.01) return 0.; vec2 q=vec2(dot(d,uBR),dot(d,uBU))/f/vec2(uBW,${Math.tan(BEAM_H).toFixed(4)}); float r=length(q); return smoothstep(1.02,.80,r)*(.30+.85*pow(max(1.-r*r,0.),1.3)); }
float lampAtt(vec3 P){ vec3 d=P-uLamp; return min(pow(441./dot(d,d),.8),9.); }
const vec3 GOLD=vec3(1.,.66,.30);
vec3 skyBase(vec3 d){ float h=max(d.y,0.); vec3 c=mix(vec3(.082,.118,.135),vec3(.014,.024,.040),pow(clamp(h*1.9,0.,1.),.55)); float m=max(dot(d,uMoonD),0.); c+=uMoonC*(.030*pow(m,5.)+.10*pow(m,40.)); return c; }
`;
const VS_COMMON = GL_HEAD + `
layout(location=0) in vec3 aP; layout(location=1) in vec3 aN; layout(location=2) in vec4 aA;
layout(location=3) in vec4 iA; layout(location=4) in vec4 iQ; layout(location=5) in vec4 iS; layout(location=6) in vec4 iB; layout(location=7) in vec4 iQB; layout(location=8) in vec4 iK; layout(location=9) in vec4 iC;
uniform mat4 uVP;
vec3 qrot(vec4 q, vec3 v){ vec3 t=2.*cross(q.xyz,v); return v+q.w*t+cross(q.xyz,t); }
vec3 wind(vec3 p){ float a=uT*1.15+p.x*.35+p.z*.22; return vec3(sin(a)+.45*sin(a*2.3+p.y*1.7)+.25*sin(a*5.1+p.z*3.), .12*sin(a*1.7+p.x), .6*cos(a*.83+p.z*.4)+.3*sin(a*3.1+p.x*2.)); }
out vec3 vP, vN, vO; out vec4 vA; out vec4 vC; out vec2 vL;
void main(){
  float life=1., fall=0.; vec3 pos, n; vec3 o=aP*iS.xyz;
  if(iK.z<0.){ pos=iA.xyz+qrot(iQ,o); n=qrot(iQ,aN/iS.xyz); }
  else {
    float az=bearing(iA.xyz), tin=tcAt(az-WL)+iA.w, tout=tcAt(az+WO)+iB.w;
    float x=clamp((uT-tin)/iK.z,0.,1.), y=max(uT-tout,0.);
#ifdef CLOTH
    life=x; fall=clamp(y/.55,0.,1.);
    float open=smoothstep(0.,1.,x); float r=length(aA.xy*vec2(.9,1.3));
    float e=smoothstep(0.,1.,clamp(open*1.7-r*.65,0.,1.));
    vec3 q=o; float air=(1.-e);
    q.y=mix(.30+.95*smoothstep(0.,.25,x)+.10*sin(r*9.-uT*13.), o.y, e)+ .10*sin(aA.x*6.+uT*15.)*air*open; q.xz*=mix(.35,1.,smoothstep(0.,.55,x)); q.xz+=aA.z*air*vec2(.1,.05);
    q.y-=fall*fall*.5*(.6+.4*sin(aA.x*9.+aA.y*7.)); q.xz+=fall*vec2(.5,.25)*(.5+.5*sin(aA.x*5.));
    pos=iA.xyz+qrot(iQ,q); n=qrot(iQ,normalize(aN+.5*air*vec3(cos(aA.x*6.+uT*15.),0.,sin(aA.y*9.-uT*11.)))); life=x*(1.-fall);
#else
    float h=max(iA.y-iB.y,0.03), durF=sqrt(2.*h/9.8)*1.12, s=min(y/durF,1.);
    if(y<=0.){
      float ey=smoothstep(0.,.72,x), ex=smoothstep(.06,.86,x), dr=clamp((x-.72)/.28,0.,1.);
      pos=vec3(mix(iB.x,iA.x,ex), mix(iB.y,iA.y,ey)+iK.y*smoothstep(.1,.72,x)*(1.-dr*dr), mix(iB.z,iA.z,ex));
      vec4 qb=dot(iQB,iQ)<0.?-iQB:iQB; vec4 q=normalize(mix(qb,iQ,smoothstep(.0,.80,x)));
      float sc=mix(iK.x,1.,smoothstep(0.,.35,x));
#ifdef POP
      sc=mix(iK.x,1.,x<1.?1.-pow(1.-x,3.)*cos(x*5.):1.);
#endif
      o*=sc; pos+=qrot(q,o); n=qrot(q,aN/iS.xyz);
    } else {
      float yb=max(y-durF,0.)/(durF*.55), b=yb<1.?yb*(1.-yb)*4.*min(h*.06,.12):0.;
      pos=vec3(mix(iA.x,iB.x,s), mix(iA.y,iB.y,s*s)+b, mix(iA.z,iB.z,s));
      vec4 qb=dot(iQB,iQ)<0.?-iQB:iQB; vec4 q=normalize(mix(iQ,qb,s));
      o*=mix(1.,iK.x,smoothstep(.25,1.,s)); pos+=qrot(q,o); n=qrot(q,aN/iS.xyz);
    }
    life=smoothstep(0.,1.,x)*(1.-smoothstep(0.,.9,y)); fall=y;
#endif
  }
#ifdef LEAF
  { vec3 w=wind(iA.xyz); pos+=w*.045*iK.w+ .012*aA.x*iS.x/.15*vec3(sin(uT*6.+iS.w*40.),cos(uT*7.+iS.w*50.),0.); }
#endif
#ifdef BARK
  pos+=wind(pos)*.045*aA.w;
#endif
#ifdef GRASS
  { float dry=1.-life; vec3 base=iA.xyz; float hh=pos.y-base.y; if(iK.w<.5){ pos.y=base.y+hh*mix(.55,1.12,life); pos.xz+=(pos.xz-base.xz)*dry*.35; } pos+=wind(base)*vec3(1.,.0,1.)*.07*aA.w*(iK.w<.5?1.:2.2); n=normalize(n+vec3(0.,1.2,0.)); }
#endif
  vP=pos; vN=normalize(n); vO=aP*iS.xyz+iS.w*vec3(17.3,31.7,9.1); vA=aA; vC=iC; vL=vec2(life,iS.w);
#ifdef KK
  vA.w=iK.w;
#endif
  gl_Position=uVP*vec4(pos,1.);
}`;

const LIFE_FS = `
// how far the whitewash, boards and ground have come back at a point
float plasterLife(vec3 P, float h){ float az=bearing(P); float a=(uT-tcAt(az-WL)-.60-h*.21)/.42, b=(uT-tcAt(az+WO)+.02-(4.5-h)*.05)/.42; return clamp(a,0.,1.)*(1.-clamp(b,0.,1.)); }
float boardLife(vec3 P){ float az=bearing(P); return clamp((uT-tcAt(az-WL)-.92)/.28,0.,1.)*(1.-clamp((uT-tcAt(az+WO))/.3,0.,1.)); }
float plasterMask(vec3 P){ vec4 a=n3(P*.23+.13), b=n3(P*.9); return a.r*.50+b.g*.34+n3(P*3.1).g*.16; }
bool plasterCut(vec3 P, vec4 A, out float edge, out float life){ float h=P.y; life=plasterLife(P,h); float m=plasterMask(P); float keep=mix(h>A.z?1.1:.56,.10,smoothstep(0.,1.,life)); if(A.w>.5) keep=mix(.9,.1,life); edge=m-keep; return edge<0.; }
`;
const FS_DEPTH = GL_HEAD + `in vec3 vP,vN,vO; in vec4 vA,vC; in vec2 vL;` + LIFE_FS + `
void main(){
#ifdef PLASTER
  float e,l; if(plasterCut(vP,vA,e,l)) discard;
#endif
#ifdef BOARDS
  if(n3(vP*.5).g*.7+.15>boardLife(vP)) discard;
#endif
#ifdef CLOTH
  if(vL.x<.02) discard; 
#endif
}`;
const FS_RSM = GL_HEAD + `in vec3 vP,vN,vO; in vec4 vA,vC; in vec2 vL; layout(location=0) out vec4 o0; layout(location=1) out vec4 o1;` + LIFE_FS + `
void main(){ vec3 c=vec3(.20,.17,.10);
#ifdef PLASTER
  float e,l; if(plasterCut(vP,vA,e,l)) discard; c=vec3(.80,.74,.64);
#endif
#ifdef BOARDS
  if(n3(vP*.5).g*.7+.15>boardLife(vP)) discard; c=vec3(.5,.2,.11);
#endif
#ifdef CLOTH
  if(vL.x<.02) discard; c=vec3(.8);
#endif
  vec3 N=normalize(vN); if(dot(N,uLamp-vP)<0.) N=-N; o0=vec4(vP,beamP(vP)); o1=vec4(N*.5+.5,dot(c,vec3(.33))); }`;

const LIGHT_FS = `
uniform sampler2DShadow uShL,uShM,uShS; uniform mat4 uML,uMM,uMS; uniform sampler2D uR0,uR1; uniform ivec2 uV[6]; uniform int uVN; uniform float uVW; uniform float uSoft;
float sh(sampler2DShadow s, vec4 c, float bias, float r){ vec3 p=c.xyz/c.w*.5+.5; if(any(lessThan(p.xy,vec2(0.)))||any(greaterThan(p.xy,vec2(1.)))) return 1.; p.z-=bias; if(r<=0.) return texture(s,p); float v=0.; for(int i=0;i<4;i++) v+=texture(s,p+vec3((float(i&1)-.5)*r,(float(i>>1)-.5)*r,0.)); return v*.25; }
float shLamp(vec3 P){ vec4 c=uML*vec4(P,1.); if(c.w<1.3) return 1.; return sh(uShL,c,.00012,uSoft*1.6/2048.); }
float shMoon(vec3 P){ return sh(uShM,uMM*vec4(P,1.),.0009,uSoft*1.5/2048.); }
float shSky(vec3 P){ return sh(uShS,uMS*vec4(P,1.),.0016,uSoft*6./1024.); }
float ggx(vec3 N, vec3 V, vec3 L, float r, float f0){ vec3 H=normalize(V+L); float a=r*r, nh=max(dot(N,H),0.), nv=max(dot(N,V),.02), nl=max(dot(N,L),0.), lh=max(dot(L,H),0.); float d=a*a/(PI*pow(nh*nh*(a*a-1.)+1.,2.)); float k=(r+1.)*(r+1.)/8.; float g=1./((nv*(1.-k)+k)*(nl*(1.-k)+k)); return d*g*.25*(f0+(1.-f0)*pow(1.-lh,5.))*nl; }
const float LE=8.6; // lamp strength at the house
vec3 shade(vec3 P, vec3 Ng, vec3 N, vec3 V, vec3 alb, float rough, float f0, float trans){
  vec3 P2=P+Ng*.02, c=vec3(0.);
  // the beam
  vec3 dl=uLamp-P; vec3 L=normalize(dl); float bp=beamP(P);
  if(bp>0.&&uLampI>0.){ float s=shLamp(P2+L*(.02+.28*step(.65,trans)*step(trans,.68))); float nl=max(dot(N,L),0.)*smoothstep(-.05,.08,dot(Ng,L)); float tr=trans*max(-dot(N,L),0.); vec3 e=GOLD*(LE*uLampI*bp*lampAtt(P)*s); c+=e*(alb/PI*(nl+tr)+ggx(N,V,L,rough,f0)*step(0.,dot(Ng,L))); }
  // the lantern room spills a little on the tower head
  { float d2=dot(dl,dl); c+=alb*GOLD*uLampI*.55*max(dot(N,L)*.7+.3,0.)/(1.+d2*d2*.05); }
  // moon
  { float s=shMoon(P2+uMoonD*.03); float nl=max(dot(N,uMoonD),0.)*smoothstep(-.05,.08,dot(Ng,uMoonD)); c+=uMoonC*s*(alb/PI*(nl+trans*.6*max(-dot(N,uMoonD),0.))+ggx(N,V,uMoonD,rough,f0)); }
  // one piece of the sky per pass, many passes make the whole
  { float s=shSky(P2+uSkyD*.05); float w=max(dot(N,uSkyD),0.); vec3 sk=skyBase(uSkyD); c+=alb*sk*w*2.*s*1.25; c+=alb*vec3(.0042,.0060,.0078)*(.6+.4*N.y)*(1.+trans)+alb*sk*trans*s*.55; c+=sk*f0*s*pow(1.-max(dot(N,V),0.),4.)*.8*(1.-rough); }
  // light thrown back by what the beam hits
  if(uLampI>0.) for(int i=0;i<uVN;i++){ vec4 a=texelFetch(uR0,uV[i],0); if(a.w<=0.) continue; vec4 b=texelFetch(uR1,uV[i],0); vec3 d=a.xyz-P; float r2=dot(d,d); vec3 l=d/sqrt(r2+1e-4); vec3 vn=b.xyz*2.-1.; float w=max(dot(N,l)*.85+.15*trans+.0,0.)*max(dot(vn,-l),0.)/(r2+1.1); c+=alb/PI*mix(GOLD,GOLD*vec3(1.,.93,.80),.5)*(a.w*b.w*w*uVW*uLampI*LE); }
  // the window
  if(uWinI>0.){ vec3 d=uWinP-P; float r2=dot(d,d); vec3 l=d/sqrt(r2); float o=max(dot(-l,uWinN),0.); float side=smoothstep(.0,.25,dot(P-uWinP,uWinN)); c+=alb/PI*vec3(1.,.56,.22)*(uWinI*8.5*pow(o,1.2)*side*max(dot(N,l)*.9+.1,0.)/(r2+.35)); }
  return c;
}
vec3 bumpN(vec3 N, vec3 p, float f, float amp, vec4 sel){ float e=1./(48.*f); float h=dot(n3(p*f),sel); vec3 g=vec3(dot(n3((p+vec3(e,0.,0.))*f),sel)-h,dot(n3((p+vec3(0.,e,0.))*f),sel)-h,dot(n3((p+vec3(0.,0.,e))*f),sel)-h)/e*amp; return normalize(N-(g-N*dot(g,N))); }
`;
const FS_MAIN = GL_HEAD + `in vec3 vP,vN,vO; in vec4 vA,vC; in vec2 vL; layout(location=0) out vec4 oC;` + LIFE_FS + LIGHT_FS + `
vec2 h22(vec2 p){ vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973)); a+=dot(a,a.yzx+33.33); return fract((a.xx+a.yz)*a.zy); }
void main(){
  vec3 V=normalize(uCam-vP), Ng=normalize(vN); if(dot(Ng,V)<0.) Ng=-Ng; vec3 N=Ng, alb=vec3(.5), em=vec3(0.); float rough=.85, f0=.04, tr=0.; float cd=distance(uCam,vP);
#ifdef STONE
  vec4 a=n3(vO*.55), b=n3(vO*2.3); alb=mix(vec3(.30,.285,.26),vec3(.47,.44,.385),a.r)*vC.rgb; alb*=.72+.5*b.g; alb=mix(alb,vec3(.20,.215,.17),smoothstep(.56,.72,n3(vP*.31+.5).g)*.5*(1.-vL.x)*max(Ng.y+.4,0.)); if(vA.w>1.5) alb=vec3(.80,.76,.68); N=bumpN(N,vO,.9,.055,vec4(.6,.5,0.,0.)); N=bumpN(N,vO,3.1,.010,vec4(.3,.7,.25,0.)); rough=.88;
#endif
#ifdef ROCK
  vec4 a=n3(vP*.19+.3), b=n3(vP*1.1); alb=mix(vec3(.25,.24,.225),vec3(.44,.42,.375),a.r)*vC.rgb; alb*=.68+.6*b.g; float wet=smoothstep(.55,-.1,vP.y-(${SEA.toFixed(2)})-.25*a.g-.12*sin(uT*.9+vP.x)); alb=mix(alb,alb*.28,wet); N=bumpN(N,vP,.55,.14,vec4(.6,.5,-.2,0.)); N=bumpN(N,vP,2.2,.022,vec4(.3,.7,.3,0.)); rough=mix(.9,.28,wet);
  float ms=smoothstep(.55,.7,n3(vP*.4+.2).g)*max(Ng.y,0.); alb=mix(alb,vec3(.16,.17,.08),ms*.6*(1.-wet));
#endif
#ifdef GROUND
  vec4 a=n3(vP*.12+.2), b=n3(vP*.62), d=n3(vP*2.4); float az=bearing(vP); float nz=(a.g+b.r-1.)*.55; float life=smoothstep(0.,1.,(uT-tcAt(az-WL)-.05+nz*.5)/.45)*(1.-smoothstep(0.,1.,(uT-tcAt(az+WO)+nz*.3)/.5));
  float slope=smoothstep(.93,.80,Ng.y+(b.g-.5)*.12); vec3 dirt=mix(vec3(.17,.145,.115),vec3(.30,.26,.20),b.r)*(.75+.5*d.g); vec3 green=mix(vec3(.10,.125,.035),vec3(.215,.215,.070),b.g); vec3 rock=mix(vec3(.24,.23,.215),vec3(.40,.38,.34),a.r)*(.7+.6*b.g);
  float gm=smoothstep(.34,.52,a.r*.5+b.r*.35+d.g*.15+.05); alb=mix(dirt,green*(.55+.9*d.g),gm*life*.85); alb*=.62+.75*n3(vP*5.3).g; alb=mix(alb,rock,slope); float shore=smoothstep(.7,-.1,vP.y-(${SEA.toFixed(2)})); alb=mix(alb,alb*.3,shore); rough=mix(.95,.35,shore);
  N=bumpN(N,vP,.45,.10+.12*slope,vec4(.6,.5,0.,0.)); N=bumpN(N,vP,1.9,.022,vec4(.4,.6,.2,0.));
  // the yard: flat stones with whitewashed joints
  vec2 l=vec2(dot(vP.xz,vec2(${HU[0].toFixed(5)},${HU[2].toFixed(5)})),dot(vP.xz,vec2(${HN[0].toFixed(5)},${HN[2].toFixed(5)}))); vec2 q=abs(l-vec2(.25,4.15))-vec2(3.95,1.95); float ed=max(q.x,q.y)+(b.r-.5)*.9; float pth=abs(vP.x-(-3.5+.75*sin((vP.z-4.5)*.42)))-.46+(b.r-.5)*.5; ed=min(ed,max(pth,5.-vP.z)); float yard=smoothstep(.06,-.06,ed);
  if(yard>0.){ vec2 g=l*1.75+ (vec2(a.r,b.r)-.5)*.5, ip=floor(g), fp=g-ip; float m1=9.; vec2 c1=vec2(0.), r1=vec2(0.); for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){ vec2 o=vec2(i,j), r=o+.5+.36*(h22(ip+o)*2.-1.)-fp; float dd=dot(r,r); if(dd<m1){ m1=dd; c1=ip+o; r1=r; } } float m2=9.; vec2 en=vec2(0.); for(int j=-2;j<=2;j++) for(int i=-2;i<=2;i++){ vec2 o=vec2(i,j), r=o+.5+.36*(h22(ip+o)*2.-1.)-fp; if(dot(r-r1,r-r1)>1e-4){ vec2 u=normalize(r-r1); float e=dot(.5*(r1+r),u); if(e<m2){ m2=e; en=u; } } }
    vec2 rnd=h22(c1+7.); float joint=smoothstep(.095,.055,m2+(d.g-.5)*.05); vec3 slab=mix(vec3(.30,.285,.26),vec3(.46,.43,.375),rnd.x)*(.72+.5*b.g)*(.9+.3*d.g); float lost=step(.80,rnd.y)*(1.-life); vec3 jc=mix(vec3(.13,.115,.085),vec3(.76,.71,.62)*(.85+.3*d.g),life); vec3 yc=mix(mix(slab*mix(.72,1.,life),dirt*.8,max(lost,(1.-life)*.75*smoothstep(.48,.62,b.r))),jc,joint);
    vec3 eu=vec3(${HU[0].toFixed(5)}*en.x+(${HN[0].toFixed(5)})*en.y,0.,${HU[2].toFixed(5)}*en.x+(${HN[2].toFixed(5)})*en.y); float bev=smoothstep(.17,.08,m2)*(1.-joint); vec3 yn=normalize(bumpN(vec3(0.,1.,0.),vP,1.3,.03,vec4(.5,.5,0.,0.))+eu*bev*.55+vec3((rnd.x-.5)*.10,0.,(rnd.y-.5)*.10)); alb=mix(alb,yc,yard); N=normalize(mix(N,yn,yard)); rough=mix(rough,.68,yard); }
#endif
#ifdef PLASTER
  float e,l; if(plasterCut(vP,vA,e,l)) discard; vec4 a=n3(vP*.21), b=n3(vP*1.3); float old=1.-smoothstep(.5,1.,l);
  alb=mix(vec3(.84,.79,.70),vec3(.80,.745,.645),a.g); alb*=.90+.16*b.r; float low=smoothstep(.55,.0,vP.y-.15*b.r); alb=mix(alb,vec3(.56,.47,.37),low*.45); alb=mix(alb,alb*vec3(.50,.50,.48)*(.6+.7*b.g),old*.8); float cr=smoothstep(.022,.0,abs(n3(vP*.37+.7).g-.5))*smoothstep(.5,.7,a.r); alb*=1.-.35*cr;
  N=bumpN(N,vP,.34,.050,vec4(.7,.5,0.,0.)); N=bumpN(N,vP*vec3(1.,1.6,1.),1.15,.014,vec4(.5,.6,0.,0.)); N=bumpN(N,vP,4.,.0035,vec4(.3,.7,.3,0.)); rough=.93; f0=.03;
  float hot=smoothstep(.045,.0,e)*smoothstep(.0,.15,l)*(1.-smoothstep(.9,1.,l)); em=GOLD*hot*.10*beamP(vP); alb*=1.-.5*smoothstep(.03,0.,e);
#endif
#ifdef BOARDS
  if(n3(vP*.5).g*.7+.15>boardLife(vP)) discard; { float pl=dot(vP.xz,vec2(${HU[0].toFixed(5)},${HU[2].toFixed(5)}))/.17; float id=floor(pl), f=abs(fract(pl)-.5); alb=mix(vec3(.20,.135,.085),vec3(.33,.225,.14),fract(sin(id*12.9)*43.7))*(.55+.8*n3(vP*vec3(1.1,1.1,1.1)+id).g); alb*=1.-.75*smoothstep(.43,.49,f); N=normalize(N+vec3(${HU[0].toFixed(5)},0.,${HU[2].toFixed(5)})*(fract(sin(id*7.1)*91.)-.5)*.12); }
#endif
#ifdef WOOD
  vec3 q=vO; float gr=n3(vec3(q.x*2.6,q.y*.22,q.z*2.6)+q.yzx*.02).g; if(vA.w>0.) gr=gr; float g2=n3(vO*3.).g; alb=vC.rgb*(.62+.72*gr); 
  if(vC.a>.5){ float worn=mix(smoothstep(.50,.62,n3(vO*1.1).g*.6+g2*.4),smoothstep(.66,.74,n3(vO*1.1).g*.6+g2*.4),vL.x); alb=mix(vC.rgb*(.82+.3*gr),vec3(.33,.29,.24)*(.5+.8*gr),worn*step(.12,vC.b)); alb=mix(mix(alb,vec3(dot(alb,vec3(.35)))*vec3(1.,.97,.9),.6*step(.12,vC.b)),alb,vL.x); rough=mix(.48,.85,worn); } else { alb=mix(vec3(.24,.22,.20)*(.5+gr),alb,vL.x); rough=.8; }
  N=bumpN(N,vO,1.6,.016,vec4(.2,.8,0.,0.));
#endif
#ifdef TILE
  vec4 a=n3(vO*.7), b=n3(vP*.55); alb=mix(vec3(.46,.185,.105),vec3(.60,.30,.18),a.r)*vC.rgb*(.72+.5*n3(vO*2.5).g); alb=mix(alb,vec3(.42,.38,.27),smoothstep(.57,.70,b.g)*.5); alb=mix(alb*.62,alb,vL.x); N=bumpN(N,vO,1.6,.022,vec4(.4,.6,0.,0.)); rough=.80;
#endif
#ifdef CLOTH
  if(vL.x<.02) discard; float wv=.94+.06*sin(vA.x*900.)*sin(vA.y*900.); alb=vec3(.84,.80,.72)*(cd<9.?wv:.95); float bd=smoothstep(.02,.0,abs(vA.z-.62)-.045); alb=mix(alb,vec3(.16,.29,.44),bd*.8); N=bumpN(N,vP,.9,.03,vec4(.6,.4,0.,0.)); tr=.35; rough=.95; f0=.02;
#endif
#ifdef LEAF
  alb=vC.rgb*mix(.82,1.1,vA.y); if(vC.r>.8) alb=mix(vec3(.60,.20,.26),alb,smoothstep(-.1,.45,vA.x)); tr=.66; rough=.6; f0=.03; 
#endif
#ifdef GRASS
  vec3 dry=mix(vec3(.19,.165,.115),vec3(.34,.295,.19),vA.y)*mix(.45,1.1,vA.x), grn=mix(vec3(.13,.155,.035),vec3(.33,.315,.085),vA.y*.6+vA.x*.5)*mix(.35,1.1,vA.x); alb=mix(dry,grn,vL.x*(vA.y<.85?1.:.45)); tr=.7; rough=.7; f0=.03;
#endif
#ifdef BARK
  vec4 a=n3(vP*vec3(1.6,.5,1.6)); alb=mix(vec3(.13,.105,.085),vec3(.27,.225,.18),a.g)*(.7+.6*n3(vP*3.).g); N=bumpN(N,vP*vec3(1.,.35,1.),1.7,.05,vec4(.5,.7,.3,0.)); rough=.9;
#endif
#ifdef TOWER
  vec4 a=n3(vP*.17), b=n3(vP*1.1); float y=vP.y-(${TOWER[1].toFixed(2)}); alb=vec3(.80,.765,.69); float bd=fract((y-.55)/2.6); float red=step(.5,bd)*step(.55,y)*step(y,6.95); vec3 rc=vec3(.42,.075,.055); float chip=smoothstep(.60,.67,a.g*.5+b.g*.5); alb=mix(alb,rc*(.8+.4*b.r),red*(1.-chip*.8)); alb*=.84+.28*b.r; alb*=mix(vec3(1.),vec3(.72,.66,.58),smoothstep(.53,.68,n3(vP*vec3(.9,.07,.9)).g)*.65); N=bumpN(N,vP,.5,.05,vec4(.6,.5,0.,0.)); N=bumpN(N,vP,1.8,.010,vec4(.5,.6,0.,0.)); rough=.85;
#endif
#ifdef CERAMIC
  alb=vC.rgb*(.80+.35*n3(vO*2.2).g); alb=mix(alb*.55,alb,vL.x); rough=mix(.82,.16,vC.a); f0=mix(.04,.07,vC.a); N=bumpN(N,vO,2.,.008,vec4(.5,.5,0.,0.));
#endif
#ifdef GLOW
  { float main=1.-vA.z, I=main>.5?uWinI:uWin2; vec2 w=vA.xy; if(I<.01&&main<.5) discard; if(I<.01){ oC=vec4(skyBase(vec3(0.,.1,-1.))*.25,1.); return; }
    vec2 lq=(w-vec2(.22,-.42))*vec2(1.,1.15); float lampg=.62*exp(-dot(lq,lq)*2.2)+1.1*exp(-dot(lq,lq)*26.); float cur=.72+.28*sin(w.x*19.+sin(w.y*2.+1.)*1.2); float open=smoothstep(.16,.5,abs(w.x+.08+.05*w.y)); vec3 warm=mix(vec3(1.,.50,.16),vec3(1.,.78,.42),lampg); vec3 col=warm*(.40+1.25*lampg)*mix(.9,.72*cur,open); float sill=smoothstep(-.60,-.64,w.y-.10*smoothstep(.16,.12,abs(w.x+.45))*step(w.y,-.3)); float vase=smoothstep(.13,.11,abs(w.x+.42)+.5*max(w.y+.55,0.)*max(w.y+.55,0.))*step(w.y,-.42); col*=1.-.9*vase; oC=vec4(col*I*1.55,1.); return; }
#endif
#ifdef LENS
  { float g=.75+.25*sin(vA.y*80.); float f=pow(max(dot(V,normalize(uBF)),0.),24.); oC=vec4(vec3(1.,.80,.50)*(uLampI*(9.*g+70.*f))+vec3(.02),1.); return; }
#endif
  oC=vec4(shade(vP,Ng,N,V,alb,rough,f0,tr)+em,1.);
}`;
const VS_SEA = GL_HEAD + `layout(location=0) in vec3 aP; uniform mat4 uVP; uniform sampler2D uTer; out vec3 vP; out vec3 vN; out float vD;
float ground(vec2 p){ vec2 u=(p+40.)/80.; if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.)))) return -9.; return texture(uTer,u).r; }
void main(){ vec2 p=aP.xy+uCam.xz; float dep=(${SEA.toFixed(2)})-ground(p); float k=smoothstep(-.2,2.5,dep)*.85+.15; float h=0.; vec2 g=vec2(0.); float r=length(aP.xy);
  for(int i=0;i<7;i++){ float f=float(i), a=.55+1.25*sin(f*2.4), w=.42*pow(1.52,f), am=.115*pow(.66,f)*smoothstep(260./w,20./w,r*.35); vec2 d=vec2(cos(a),sin(a)); float ph=dot(d,p)*w+uT*sqrt(9.8*w)*.75+f*1.7; h+=am*(sin(ph)+.25*sin(2.*ph+1.)); g+=d*w*am*(cos(ph)+.5*cos(2.*ph+1.)); }
  vP=vec3(p.x,(${SEA.toFixed(2)})+h*k,p.y); vN=normalize(vec3(-g.x*k,1.,-g.y*k)); vD=dep; gl_Position=uVP*vec4(vP,1.); }`;
const FS_SEA = GL_HEAD + `in vec3 vP; in vec3 vN; in float vD; layout(location=0) out vec4 oC;` + LIGHT_FS + `
void main(){ vec3 V=uCam-vP; float cd=length(V); V/=cd; vec3 N=normalize(vN); float fa=1./(1.+cd*.028);
  vec3 q=vec3(vP.xz*.09,uT*.035); vec3 a=n3(q).rgb-.5, b=n3(vec3(vP.zx*.33+uT*.02,uT*.07)).rgb-.5, c=n3(vec3(vP.xz*1.1-uT*.05,uT*.12)).rgb-.5; N=normalize(N+vec3(a.r,0.,a.g)*.42*(.35+.65*fa)+vec3(b.r,0.,b.g)*.50*fa+vec3(c.r,0.,c.g)*.34*fa*fa);
  float fr=.02+.98*pow(1.-max(dot(N,V),0.),5.); fr*=mix(.62,1.,fa); vec3 R=reflect(-V,N); R.y=abs(R.y)+.02; R=normalize(R); vec3 col=skyBase(R)*fr*1.1; vec3 body=vec3(.055,.115,.105); float rough=mix(.30,.20,fa);
  float s=shMoon(vP+vec3(0.,.1,0.)); col+=uMoonC*ggx(N,V,normalize(vec3(-.20,.33,-.90)),rough*.95,.02)*.5; col+=body*(vec3(.008,.012,.014)+uMoonC*.02*s);
  vec3 dl=uLamp-vP; vec3 L=normalize(dl); float bp=beamP(vP)*uLampI; if(bp>0.){ vec3 e=GOLD*LE*bp*lampAtt(vP)*shLamp(vP+vec3(0.,.05,0.)); col+=e*(vec3(.075,.10,.125)*.42*(.35+.65*max(dot(N,L),0.))+ggx(N,V,L,rough*.9,.02)*1.2); }
  col+=GOLD*uLampI*ggx(N,V,L,.24,.02)*min(30./dot(dl,dl),1.)*5.;
  // foam where the swell meets rock
  float d=vD+(vP.y-(${SEA.toFixed(2)}))*1.4; float n=n3(vec3(vP.xz*.55,uT*.05)).g*.6+n3(vec3(vP.xz*1.9,uT*.09)).b*.6; float swell=.5+.5*sin(uT*1.25-d*3.1+a.r*9.); float foam=smoothstep(.62,.28,d*.62+n*.62-.17*swell); foam=max(foam,smoothstep(.30,.0,abs(d-1.25-.5*swell))*smoothstep(.40,.25,n)*.5); foam*=step(-.6,d);
  if(foam>0.) col=mix(col,shade(vP,vec3(0.,1.,0.),normalize(N+vec3(0.,.6,0.)),V,vec3(.70,.74,.74),.9,.02,0.),clamp(foam,0.,1.)*.88);
  oC=vec4(col,1.); }`;
const VS_FULL = `#version 300 es
out vec2 vU; void main(){ vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.); vU=p*.5+.5; gl_Position=vec4(p,1.,1.); }`;
// sky, mist, the beam in the air
const FS_AIR = GL_HEAD + `in vec2 vU; layout(location=0) out vec4 oC; uniform sampler2D uCol,uDep; uniform vec3 uCX,uCY,uCZ; uniform vec2 uTan; uniform vec4 uJit; uniform float uW; uniform int uSteps; uniform vec2 uNF,uOff;
` + LIGHT_FS + `
float hash(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
float mist(vec3 P){ float h=P.y-(${SEA.toFixed(2)}); float n=n3(vec3(P.x*.035+uT*.010,P.y*.06,P.z*.035)).r*.65+n3(vec3(P.x*.11+uT*.016,P.y*.16,P.z*.11)).g*.35; return exp(-max(h,0.)*.42)*smoothstep(.36,.68,n); }
void main(){
  vec2 uv=vU*2.-1.; vec3 rd=uCX*((uv.x+uJit.x)*uTan.x)+uCY*((uv.y+uJit.y)*uTan.y)-uCZ; rd=normalize(rd); vec3 ro=uCam;
  float z=texture(uDep,vU+uOff).r; float lin=2.*uNF.x*uNF.y/(uNF.y+uNF.x-(z*2.-1.)*(uNF.y-uNF.x)); float dist=z>=1.?400.:lin/dot(rd,-uCZ); vec3 c=vec3(0.); float T=1.;
  float j=fract(hash(gl_FragCoord.xy)+uJit.z), jj=fract(hash(gl_FragCoord.yx+37.)+uJit.w); 
  // sea mist
  { float dens=0.; float far=min(dist,90.); vec3 S=vec3(0.); for(int i=0;i<5;i++){ float t=far*pow((float(i)+j)/5.,1.6); float dt=far*1.6*pow((float(i)+j)/5.,.6)/5.; vec3 P=ro+rd*t; dens+=mist(P)*dt*.022*smoothstep(5.,16.,t); } float k=1.-exp(-dens-dist*.0022); if(z>=1.) k=1.-exp(-dens); float m=max(dot(rd,uMoonD),0.); vec3 mc=skyBase(vec3(rd.x,.03,rd.z))*1.05+uMoonC*.022*pow(m,4.); c=mc*k; T=1.-k; }
  // the beam, sampled densely near the lamp
  if(uLampI>0.){ float tm=min(dist,75.); float dl=dot(uLamp-ro,rd); float D=max(length(uLamp-ro-rd*dl),.02); float a0=atan(-dl/D), a1=atan((tm-dl)/D); vec3 S=vec3(0.); 
    for(int i=0;i<uSteps;i++){ float u=(float(i)+jj)/float(uSteps); float th=mix(a0,a1,u); float t=dl+D*tan(th); if(t<.05) continue; vec3 P=ro+rd*t; float b=beamAir(P)*(.22+.78*smoothstep(2.,15.,t)); if(b<=0.) continue; vec3 d=P-uLamp; float r2=dot(d,d), r=sqrt(r2); vec3 l=d/r; if(r<.5) continue;
      float s=shLamp(P); if(s<=0.) continue; vec3 w=vec3(uT*.05,-uT*.012,uT*.02); float n=n3(P*vec3(.045,.06,.045)+w*.25+.37).r*.44+n3(P*vec3(.15,.20,.15)+w).g*.34+n3(P*vec3(.5,.7,.5)+w*2.).g*.22; float dn=.40+2.6*smoothstep(.40,.70,n)*n+.9*mist(P); float az=atan(l.z,l.x); float rib=.72+.56*n3(vec3(az*3.1,l.y*1.3,.37)).g; dn+=uDust*exp(-dot((P-vec3(0.,1.2,1.))*vec3(.22,.34,.22),(P-vec3(0.,1.2,1.))*vec3(.22,.34,.22)))*(.3+1.4*n);
      float ct=dot(l,-rd); float ph=.44+ .40*(1.-.45)/pow(1.+.3-1.1*ct,1.5)*.55; float pdf=D/((a1-a0)*(r2)); pdf=D/((a1-a0)*(D*D+(t-dl)*(t-dl))); S+=GOLD*vec3(1.,.97,.9)*(b*rib*s*dn*ph*pow(441./max(r2,2.),.8)/pdf*exp(-t*.006)); }
    c+=S/float(uSteps)*.0125*uLampI*LE*.34;
    // halo round the lantern
    float vis=dist>dl-1.5?1.:0.; if(dl>0.) c+=GOLD*uLampI*vis*(.020/(D*D+.10)+.0045/(D*.6+.2)); }
  // air lit by the window
  if(uWinI>0.){ float dl=dot(uWinP-ro,rd); vec3 cp=ro+rd*min(dl,dist)-uWinP; float D=length(cp); if(dist>dl-.6) c+=vec3(1.,.50,.18)*uWinI*.0115/(D*D+.20)*smoothstep(-.3,.5,dot(cp,uWinN)+.3); }
  oC=vec4(c,T);
}`;
const FS_COMP = GL_HEAD + `in vec2 vU; layout(location=0) out vec4 oC; uniform sampler2D uCol,uDep,uAir; uniform vec3 uCX,uCY,uCZ; uniform vec2 uTan; uniform vec4 uJit; uniform float uW;
vec3 sky(vec3 d){ vec3 c=skyBase(d); if(d.y<-.02) return c; { float a=atan(d.x,-d.z); float e1=max(0.,(n3(vec3(a*.55+.10,.2,.1)).r-.47)*.30)*smoothstep(-.1,.25,a), e2=max(0.,(n3(vec3(a*.9+.42,.6,.4)).r-.50)*.16); e1*=.8+.5*n3(vec3(a*6.,.7,.2)).g; e2*=.8+.5*n3(vec3(a*9.,.1,.2)).g; float w=.0012, hy=d.y+.0085; vec3 is=skyBase(vec3(d.x,.0,d.z)); if(e2>.0005) c=mix(c,is*.80,smoothstep(w,-w,hy-e2)); if(e1>.0005) c=mix(c,is*.58,smoothstep(w,-w,hy-e1)); if(hy<max(e1,e2)) return c; }
  vec2 u=d.xz/(d.y+.16); float cl=n3(vec3(u*.07+vec2(uT*.0012,0.),.3)).r*.55+n3(vec3(u*.19+vec2(uT*.002,.1),.6)).g*.32+n3(vec3(u*.55,.2)).g*.13; float cv=smoothstep(.47,.68,cl)*smoothstep(.0,.10,d.y); float m=max(dot(d,uMoonD),0.); vec3 cc=vec3(.050,.068,.082)*(1.+.9*smoothstep(.45,.75,cl))+uMoonC*(.035*pow(m,3.)+.05*pow(m,14.)); 
  vec3 p=d*210.; vec3 ip=floor(p); vec3 r=fract(sin(vec3(dot(ip,vec3(12.9,78.2,37.7)),dot(ip,vec3(93.9,67.3,11.1)),dot(ip,vec3(41.3,28.9,55.7))))*43758.5); float st=smoothstep(.42,.0,length(fract(p)-.3-.4*r)); float mg=pow(r.x,90.)*.0+step(.9945,r.y)*pow(r.z,5.); c+=vec3(.85,.93,1.)*st*mg*1.1*smoothstep(.03,.25,d.y)*(.8+.2*sin(uT*3.+r.x*40.)); return mix(c,cc,cv*.85); }
void main(){ float z=texture(uDep,vU).r; vec3 c; if(z>=1.){ vec2 uv=vU*2.-1.+uJit.xy; c=sky(normalize(uCX*(uv.x*uTan.x)+uCY*(uv.y*uTan.y)-uCZ)); } else c=texture(uCol,vU).rgb; vec4 a=texture(uAir,vU); oC=vec4((c*a.a+a.rgb)*uW,uW); }`;
const VS_DUST = GL_HEAD + `layout(location=0) in vec4 aS; layout(location=1) in vec4 aR; uniform mat4 uVP,uML; uniform sampler2DShadow uShL; uniform vec2 uRes; uniform vec3 uLens; out vec2 vU; out vec3 vCol; out float vZ;
void main(){ int k=gl_VertexID; vec2 q=vec2((k==1||k==2||k==4)?1.:-1.,(k==2||k==4||k==5)?1.:-1.); vec3 B=vec3(22.,8.,22.); vec3 p=aS.xyz*B; float t=uT; p+=vec3(.22,.0,.10)*t*(.5+aR.x)+vec3(sin(t*.5+aR.y*30.),.55*sin(t*.37+aR.z*30.)-t*.05*(aR.x-.3),cos(t*.43+aR.x*30.))*.28; p=mod(p,B)+vec3(-14.,-.6,-6.);
  float sz=mix(.0025,.0085,aR.w*aR.w*aR.w); vec4 c=uVP*vec4(p,1.); float d=c.w; vec4 m=uML*vec4(p,1.); vec3 s=m.xyz/m.w*.5+.5; float sh=texture(uShL,vec3(s.xy,s.z-.0002)); vec3 l=normalize(p-uLamp), v=normalize(uCam-p); float ph=.35+1.9*pow(max(dot(l,v),0.),6.); float tw=.55+.45*sin(t*(2.+5.*aR.y)+aR.z*40.);
  float coc=uLens.x*abs(1./max(d,.3)-1./uLens.y), ang=sz/max(d,.3); float px=2./(uRes.y*uLens.z); float r=sqrt(ang*ang+coc*coc+px*px*.5); vCol=GOLD*vec3(1.,1.05,1.1)*(beamP(p)*sh*uLampI*lampAtt(p)*ph*tw*ang*ang/(r*r)*24.); vZ=d; vU=q; if(d<.6||dot(vCol,vec3(1.))<.002){ gl_Position=vec4(2.,2.,2.,1.); return; } c.xy+=q*r*d*vec2(uRes.y/uRes.x,1.)*uLens.z; gl_Position=c; }`;
const FS_DUST = GL_HEAD + `in vec2 vU; in vec3 vCol; in float vZ; uniform sampler2D uDep; uniform vec2 uNF,uRes; uniform float uW,uSoftDot; layout(location=0) out vec4 oC; void main(){ float r=length(vU); if(r>1.) discard; float edge=mix(smoothstep(1.,.75,r),exp(-r*r*3.2)-.04,uSoftDot); float z=texture(uDep,gl_FragCoord.xy/uRes).r; float lin=2.*uNF.x*uNF.y/(uNF.y+uNF.x-(z*2.-1.)*(uNF.y-uNF.x)); oC=vec4(vCol*uW*edge*smoothstep(0.,.15,lin-vZ),0.); }`;
const VS_PETAL = GL_HEAD + `layout(location=0) in vec4 aS; layout(location=1) in vec4 aR; uniform mat4 uVP; out vec3 vP,vN; out vec2 vU; out float vK;
void main(){ int k=gl_VertexID; vec2 q=vec2((k==1||k==2||k==4)?1.:-1.,(k==2||k==4||k==5)?1.:-1.); float t=uT-aS.w; if(t<0.||t>4.5){ gl_Position=vec4(2.,2.,2.,1.); return; }
  float rl=aR.w>.5?1.:0.; vec3 p=aS.xyz+vec3(.35+.9*aR.x*(1.+rl*.6),-.42-.30*aR.y,.35*aR.z+.15)*t*vec3(1.,min(1.,t*1.2),1.)+vec3(sin(t*3.+aR.x*20.),.35*sin(t*5.+aR.y*20.),cos(t*2.6+aR.z*20.))*.13*min(t,1.); vec3 a=normalize(vec3(sin(t*4.+aR.x*9.),cos(t*3.1+aR.y*9.),sin(t*2.3+aR.z*9.))), b=normalize(cross(a,vec3(.3,.8,.2))); float s=.017*smoothstep(0.,.15,t)*smoothstep(4.5,3.,t); vP=p+(a*q.x+b*q.y*.75)*s; vN=cross(a,b); vU=q; vK=aR.y; gl_Position=uVP*vec4(vP,1.); }`;
const VS_SPRAY = GL_HEAD + `layout(location=0) in vec4 aS; layout(location=1) in vec4 aR; uniform mat4 uVP; uniform vec2 uRes; uniform vec3 uLens; out vec2 vU; out vec3 vCol; out float vZ;
void main(){ int k=gl_VertexID; vec2 q=vec2((k==1||k==2||k==4)?1.:-1.,(k==2||k==4||k==5)?1.:-1.); float t=uT-aS.w; gl_Position=vec4(2.,2.,2.,1.); if(t<0.||t>2.4) return; float fine=step(.55,aR.w); float dr=mix(.25,1.6,fine); vec3 v=aR.xyz; float e=(1.-exp(-dr*t))/dr; vec3 p=aS.xyz+v*e+vec3(.5,-9.8*mix(.8,.10,fine),.2)*t*t*.5*mix(1.,.5,fine); if(p.y<(${SEA.toFixed(2)})) return;
  float sz=mix(.0055,.30,fine)*(1.+fine*t*1.6), al=mix(.60,.020,fine)*smoothstep(0.,.08,t)*smoothstep(2.4,.9,t); vec4 c=uVP*vec4(p,1.); float d=c.w, ang=sz/d, px=1.4/(uRes.y*uLens.z), rr=sqrt(ang*ang+px*px); vec3 l=normalize(p-uLamp), w=normalize(uCam-p); float ph=.5+1.6*pow(max(dot(l,w),0.),3.); vCol=(GOLD*(beamP(p)*uLampI*lampAtt(p)*ph*3.4)+uMoonC*.30+vec3(.02,.028,.034))*al*ang*ang/(rr*rr); vZ=d; vU=q; c.xy+=q*rr*d*vec2(uRes.y/uRes.x,1.)*uLens.z; gl_Position=c; }`;
const FS_PETAL = GL_HEAD + `in vec3 vP,vN; in vec2 vU; in float vK; layout(location=0) out vec4 oC;` + LIGHT_FS + `void main(){ if(dot(vU,vU)>1.) discard; vec3 V=normalize(uCam-vP), N=normalize(vN); if(dot(N,V)<0.) N=-N; oC=vec4(shade(vP,N,N,V,mix(vec3(.90,.72,.70),vec3(.92,.82,.78),vK),.6,.03,.8),1.); }`;
const FS_DOWN = `#version 300 es
precision highp float; in vec2 vU; uniform sampler2D uS; uniform vec2 uPx; uniform float uFirst; out vec4 o; void main(){ vec3 a=texture(uS,vU).rgb*4.; a+=texture(uS,vU+uPx*vec2(-1.,-1.)).rgb*1.+texture(uS,vU+uPx*vec2(1.,-1.)).rgb+texture(uS,vU+uPx*vec2(-1.,1.)).rgb+texture(uS,vU+uPx*vec2(1.,1.)).rgb; a+=(texture(uS,vU+uPx*vec2(2.,0.)).rgb+texture(uS,vU+uPx*vec2(-2.,0.)).rgb+texture(uS,vU+uPx*vec2(0.,2.)).rgb+texture(uS,vU+uPx*vec2(0.,-2.)).rgb)*.5; a/=10.; if(uFirst>0.){ float l=max(a.r,max(a.g,a.b)); a*=smoothstep(.0,1.3,l); a=min(a,vec3(40.)); } o=vec4(a,1.); }`;
const FS_UP = `#version 300 es
precision highp float; in vec2 vU; uniform sampler2D uS; uniform vec2 uPx; uniform float uK; out vec4 o; void main(){ vec3 a=texture(uS,vU).rgb*4.; for(int i=0;i<4;i++){ vec2 d=vec2(i<2?1.:-1.,(i&1)==0?1.:-1.); a+=texture(uS,vU+uPx*d).rgb; } a+=2.*(texture(uS,vU+uPx*vec2(1.,0.)).rgb+texture(uS,vU-uPx*vec2(1.,0.)).rgb+texture(uS,vU+uPx*vec2(0.,1.)).rgb+texture(uS,vU-uPx*vec2(0.,1.)).rgb); o=vec4(a/16.*uK,1.); }`;
const FS_FINAL = `#version 300 es
precision highp float; in vec2 vU; uniform sampler2D uS,uB; uniform float uExp,uT,uFade,uLast; uniform vec2 uRes; out vec4 o;
float h(vec2 p){ vec3 a=fract(vec3(p.xyx)*.1031); a+=dot(a,a.yzx+33.33); return fract((a.x+a.y)*a.z); }
vec3 aces(vec3 v){ v=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777)*v; vec3 a=v*(v+.0245786)-.000090537, b=v*(.983729*v+.4329510)+.238081; return clamp(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*(a/b),0.,1.); }
void main(){ vec3 c=texture(uS,vU).rgb; vec3 b=texture(uB,vU).rgb; c=c*.90+b*.085; vec2 p=(vU-.5)*vec2(1.,.72); c*=1.-.95*dot(p,p)*1.35; c*=uExp;
  c=aces(c*1.5); float l=dot(c,vec3(.2126,.7152,.0722)); c=mix(c,c*vec3(.90,1.0,1.10)+vec3(.0,.0015,.004),smoothstep(.22,.0,l)); c=mix(vec3(l),c,mix(.84,1.04,smoothstep(.02,.25,l)));
  c=mix(c*12.92,1.055*pow(max(c,vec3(1e-5)),vec3(1./2.4))-.055,step(.0031308,c)); float g=h(gl_FragCoord.xy+fract(uT*24.)*311.)+h(gl_FragCoord.yx+fract(uT*24.+.37)*173.)-1.; c+=g*.016*(1.-.5*l); o=vec4(c*mix(uFade,uLast,uT>10.4?max(smoothstep(.05,.28,c.r-c.b*1.15),smoothstep(.55,.75,c.r)*step(c.b,c.r)):0.),1.); }`;
