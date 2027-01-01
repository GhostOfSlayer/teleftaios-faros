// Renders the sky of the film as pictures for the game: node film/sky.mjs OUT_DIR
// sky.png: everything that stands still, clouds.png: how thick the clouds are. Both cover azimuth -75 to 75 degrees and height -3 to 57 degrees.
import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const dir = path.dirname(new URL(import.meta.url).pathname), out = process.argv[2] || '.', src = n => fs.readFileSync(path.join(dir, 'src', n), 'utf8');
const code = src('1_math.js') + src('3_world.js').split('const smax')[0] + src('4_glsl.js').replace(/^const FS_(DOWN|UP|FIN)/gm, 'const FS_$1');
const page = `<canvas id=c></canvas><script>${code}
const W=4096,H=1640,c=document.getElementById('c');c.width=W;c.height=H;const gl=c.getContext('webgl2',{preserveDrawingBuffer:true});
const body=FS_COMP.slice(FS_COMP.indexOf('vec3 sky(vec3 d){'),FS_COMP.indexOf('void main(){'));
const HILLS=\`{ float a=atan(d.x,-d.z), hy=d.y+.006; vec3 is=skyBase(vec3(d.x,.0,d.z));
  for(int k=0;k<4;k++){ float f=float(k), h=0., am=1., w=k==3?7.:2.2+f*1.1; for(int o=0;o<6;o++){ h+=am*(1.-abs(2.*n3(vec3((a+f*1.7+.31)*w*.11,f*.37+.13,.21)).r-1.)*1.0-.62); am*=.47; w*=2.07; }
    float big=k==3?smoothstep(.05,.11,a)*smoothstep(.37,.25,a)*.9+smoothstep(-.56,-.52,a)*smoothstep(-.40,-.45,a)*.4:mix(smoothstep(.10,-.75,a),smoothstep(.45,1.0,a),f*.5)*(1.-f*.12)+.10;
    float e=max(0.,(h*.055+.040)*big*(k==3?.52:1.)); float cov=smoothstep(.0011,-.0011,hy-e);
    float haze=(k==3?.50:.80-f*.10)+.34*exp(-hy*(k==3?190.:70.)); c=mix(c,is*min(haze,1.05),cov); if(cov>.99&&false) return c; } if(hy<.0) return c; }\`;
const cloudAt=body.indexOf('  vec2 u=d.xz'), starAt=body.indexOf('  vec3 p=d*210.');
const still=body.slice(0,body.indexOf('{ float a=atan(d.x'))+HILLS+body.slice(starAt).replace('return mix(c,cc,cv*.85);','return c;');
const FS=GL_HEAD+\`in vec2 vU; layout(location=0) out vec4 oC; uniform int uMode;
\${still}
float fb(vec3 p){ float s=0.,a=.5; for(int i=0;i<6;i++){ s+=a*n3(p).r; a*=.5; p=p*2.03+.37; } return s; }
float clouds(vec3 d){ vec2 u=d.xz/(d.y+.16); vec3 w=vec3(u*.07,.3); vec2 q=vec2(fb(vec3(u*.11,.7)),fb(vec3(u*.11,.1)))-.5; float cl=fb(vec3(u*.055+q*.16,.3))*.62+fb(vec3(u*.17+q*.30,.6))*.38; return smoothstep(.45,.61,cl)*smoothstep(.0,.075,d.y); }
void main(){ float az=mix(-75.,75.,vU.x)*PI/180., el=mix(-3.,57.,vU.y)*PI/180.; vec3 d=vec3(sin(az)*cos(el),sin(el),-cos(az)*cos(el)); if(uMode==0) oC=vec4(sqrt(sky(d)/.9),1.); else oC=vec4(vec3(clouds(d)),1.); }\`;
const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw gl.getShaderInfoLog(o);return o};
const p=gl.createProgram();gl.attachShader(p,sh(gl.VERTEX_SHADER,VS_FULL));gl.attachShader(p,sh(gl.FRAGMENT_SHADER,FS));gl.linkProgram(p);gl.useProgram(p);
const t=gl.createTexture();gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_3D,t);gl.texImage3D(gl.TEXTURE_3D,0,gl.RGBA8,64,64,64,0,gl.RGBA,gl.UNSIGNED_BYTE,noiseVolume());gl.generateMipmap(gl.TEXTURE_3D);gl.texParameteri(gl.TEXTURE_3D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
const L=n=>gl.getUniformLocation(p,n);gl.uniform1i(L('uN3'),1);gl.uniform3fv(L('uMoonD'),[-.66/.978,.50/.978,-.60/.978]);gl.uniform3fv(L('uMoonC'),[.34,.45,.60]);gl.uniform1f(L('uT'),0);
gl.viewport(0,0,W,H);window.shot=m=>{gl.uniform1i(L('uMode'),m);gl.drawArrays(gl.TRIANGLES,0,3);return c.toDataURL('image/png')};
window.noise3=()=>btoa(String.fromCharCode(...[])); window.vol=()=>{const n=noiseVolume();let s='';for(let i=0;i<n.length;i+=8192)s+=String.fromCharCode(...n.subarray(i,i+8192));return btoa(s)};
</script>`;
const b = await chromium.launch(), g = await b.newPage(); g.on('console', m => console.log(m.text())); g.on('pageerror', e => console.log(String(e).slice(0, 1500)));
await g.setContent(page); const save = (n, d) => fs.writeFileSync(path.join(out, n), Buffer.from(d.split(',').pop(), 'base64'));
save('sky.png', await g.evaluate(() => shot(0))); save('clouds.png', await g.evaluate(() => shot(1))); save('noise.raw', await g.evaluate(() => vol())); await b.close();
