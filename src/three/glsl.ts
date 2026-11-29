import { ShaderMaterial, UniformsLib, UniformsUtils, type ShaderMaterialParameters } from 'three';

/** 3D simplex noise, Stefan Gustavson / Ashima Arts (MIT). */
export const NOISE = /* glsl */ `
vec3 mod289(vec3 x){return x-floor(x*(1.0/289.0))*289.0;}
vec4 mod289(vec4 x){return x-floor(x*(1.0/289.0))*289.0;}
vec4 permute(vec4 x){return mod289(((x*34.0)+10.0)*x);}
vec4 taylorInvSqrt(vec4 r){return 1.79284291400159-0.85373472095314*r;}
float snoise(vec3 v){
  const vec2 C=vec2(1.0/6.0,1.0/3.0);
  const vec4 D=vec4(0.0,0.5,1.0,2.0);
  vec3 i=floor(v+dot(v,C.yyy));
  vec3 x0=v-i+dot(i,C.xxx);
  vec3 g=step(x0.yzx,x0.xyz);
  vec3 l=1.0-g;
  vec3 i1=min(g.xyz,l.zxy);
  vec3 i2=max(g.xyz,l.zxy);
  vec3 x1=x0-i1+C.xxx;
  vec3 x2=x0-i2+C.yyy;
  vec3 x3=x0-D.yyy;
  i=mod289(i);
  vec4 p=permute(permute(permute(i.z+vec4(0.0,i1.z,i2.z,1.0))+i.y+vec4(0.0,i1.y,i2.y,1.0))+i.x+vec4(0.0,i1.x,i2.x,1.0));
  float n_=0.142857142857;
  vec3 ns=n_*D.wyz-D.xzx;
  vec4 j=p-49.0*floor(p*ns.z*ns.z);
  vec4 x_=floor(j*ns.z);
  vec4 y_=floor(j-7.0*x_);
  vec4 x=x_*ns.x+ns.yyyy;
  vec4 y=y_*ns.x+ns.yyyy;
  vec4 h=1.0-abs(x)-abs(y);
  vec4 b0=vec4(x.xy,y.xy);
  vec4 b1=vec4(x.zw,y.zw);
  vec4 s0=floor(b0)*2.0+1.0;
  vec4 s1=floor(b1)*2.0+1.0;
  vec4 sh=-step(h,vec4(0.0));
  vec4 a0=b0.xzyw+s0.xzyw*sh.xxyy;
  vec4 a1=b1.xzyw+s1.xzyw*sh.zzww;
  vec3 p0=vec3(a0.xy,h.x);
  vec3 p1=vec3(a0.zw,h.y);
  vec3 p2=vec3(a1.xy,h.z);
  vec3 p3=vec3(a1.zw,h.w);
  vec4 norm=taylorInvSqrt(vec4(dot(p0,p0),dot(p1,p1),dot(p2,p2),dot(p3,p3)));
  p0*=norm.x;p1*=norm.y;p2*=norm.z;p3*=norm.w;
  vec4 m=max(0.5-vec4(dot(x0,x0),dot(x1,x1),dot(x2,x2),dot(x3,x3)),0.0);
  m=m*m;
  return 105.0*dot(m*m,vec4(dot(p0,x0),dot(p1,x1),dot(p2,x2),dot(p3,x3)));
}
float fbm(vec3 p){
  float a=0.5, s=0.0;
  for(int i=0;i<4;i++){ s+=a*snoise(p); p*=2.03; a*=0.5; }
  return s;
}
float hash12(vec2 p){ vec3 p3=fract(vec3(p.xyx)*0.1031); p3+=dot(p3,p3.yzx+33.33); return fract((p3.x+p3.y)*p3.z); }
vec2 hash22(vec2 p){ vec3 p3=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973)); p3+=dot(p3,p3.yzx+33.33); return fract((p3.xx+p3.yz)*p3.zy); }
`;

/** Procedural star field: cells with one star each, twinkling. */
export const STARS = /* glsl */ `
float starLayer(vec2 uv, float scale, float t, float density){
  vec2 g = uv*scale;
  vec2 id = floor(g);
  vec2 f = fract(g)-0.5;
  float h = hash12(id);
  if(h > density) return 0.0;
  vec2 o = hash22(id)-0.5;
  float d = length(f-o*0.8);
  float tw = 0.6+0.4*sin(t*(1.0+h*3.0)+h*40.0);
  float size = 0.02+0.05*hash12(id+7.3);
  return smoothstep(size, 0.0, d)*tw;
}
`;

interface Opts extends Omit<ShaderMaterialParameters, 'vertexShader' | 'fragmentShader'> {
  vertex: string;
  fragment: string;
  /** Hook the material into scene fog. The shaders must use the fog chunks. */
  useFog?: boolean;
}

/**
 * ShaderMaterial with the boilerplate needed to play well with three's pipeline:
 * fog, tone mapping and output color space.
 * In the vertex shader, call FOG_VERTEX after computing mvPosition.
 * In the fragment shader, call FINISH at the end.
 */
export function shader({ vertex, fragment, useFog, uniforms, ...rest }: Opts) {
  const u = useFog ? UniformsUtils.merge([UniformsLib.fog, uniforms ?? {}]) : (uniforms ?? {});
  // UniformsUtils.merge clones values; keep the caller's uniform objects instead.
  if (useFog && uniforms) for (const k of Object.keys(uniforms)) u[k] = uniforms[k];
  return new ShaderMaterial({
    ...rest,
    uniforms: u,
    fog: !!useFog,
    vertexShader: `#include <common>\n#include <fog_pars_vertex>\n${vertex}`.replace(/FOG_VERTEX/g, '\n#include <fog_vertex>\n'),
    fragmentShader: `#include <common>\n#include <fog_pars_fragment>\n${fragment}`.replace(
      /FINISH/g,
      '\n#include <fog_fragment>\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n',
    ),
  });
}
