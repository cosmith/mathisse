class_name Shaders
## Shaders of the worlds and the things to pop. Each one is compiled once and shared.

const NOISE := """
float hash3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm3(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.07; a *= 0.5; } return s; }
"""

## Soap bubble: thin-film rainbow at the edges, clear in the middle, bright highlights.
const SOAP := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(0.6, 0.9, 1.0);
uniform float wobble = 1.0;
uniform float alpha_mul = 1.0;
""" + NOISE + """
void vertex() {
	float t = TIME * 2.0;
	VERTEX += NORMAL * (sin(VERTEX.y * 6.0 + t) * 0.015 + sin(VERTEX.x * 5.0 - t * 1.3) * 0.012) * wobble;
}
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float film = fbm3(vec3(UV * 4.0, TIME * 0.2)) * 2.0 + f * 3.0 + TIME * 0.15;
	vec3 rainbow = 0.5 + 0.5 * cos(6.28318 * (film + vec3(0.0, 0.33, 0.67)));
	vec3 col = mix(tint, rainbow, 0.55);
	ALBEDO = col * 0.6;
	EMISSION = col * pow(f, 2.5) * 0.9;
	ROUGHNESS = 0.03;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	RIM = 0.8;
	RIM_TINT = 0.0;
	ALPHA = clamp(0.12 + pow(f, 2.2) * 0.85, 0.0, 1.0) * alpha_mul;
}
"""

## Asteroid: lumpy rock with glowing cracks.
const ROCK := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.45, 0.4, 0.38);
uniform vec3 crack : source_color = vec3(1.0, 0.55, 0.2);
uniform float crack_glow = 0.0;
uniform float seed = 0.0;
varying vec3 lp;
""" + NOISE + """
void vertex() {
	lp = VERTEX;
	float n = fbm3(VERTEX * 2.2 + seed);
	VERTEX += NORMAL * (n - 0.5) * 0.35;
}
void fragment() {
	float n = fbm3(lp * 6.0 + seed);
	float c = smoothstep(0.03, 0.0, abs(fbm3(lp * 3.0 + seed * 2.0) - 0.5));
	vec3 col = base * (0.65 + n * 0.7);
	float crater = smoothstep(0.62, 0.7, vnoise(lp * 4.0 + seed));
	col *= 1.0 - crater * 0.35;
	ALBEDO = col;
	ROUGHNESS = 0.9;
	EMISSION = crack * c * crack_glow * 3.0;
}
"""

## Fireball: churning emissive flames.
const FIRE := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float heat = 1.0;
""" + NOISE + """
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	VERTEX += NORMAL * (fbm3(VERTEX * 3.0 + vec3(0.0, -TIME * 2.0, 0.0)) - 0.5) * 0.12;
}
void fragment() {
	float n = fbm3(lp * 3.5 + vec3(0.0, -TIME * 1.8, TIME * 0.4));
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float h = clamp(n * 1.3 - f * 0.5 + 0.2, 0.0, 1.0);
	vec3 col = mix(vec3(0.7, 0.08, 0.02), vec3(1.0, 0.45, 0.05), smoothstep(0.2, 0.55, h));
	col = mix(col, vec3(1.0, 0.92, 0.55), smoothstep(0.6, 0.9, h));
	ALBEDO = col * (1.3 + heat);
	ALPHA = 1.0;
}
"""

## Ice crystal: faceted, translucent, with an inner glow.
const ICE := """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;
uniform vec3 tint : source_color = vec3(0.55, 0.9, 1.0);
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float f = 1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0);
	ALBEDO = tint * 0.5;
	EMISSION = tint * (0.25 + pow(f, 2.0) * 1.2);
	NORMAL = n;
	ROUGHNESS = 0.05;
	SPECULAR = 1.0;
	ALPHA = 0.55 + f * 0.4;
}
"""

## Sand floor with moving caustics.
const CAUSTICS := """
shader_type spatial;
uniform vec3 sand : source_color = vec3(0.93, 0.83, 0.6);
uniform vec3 light : source_color = vec3(0.7, 0.95, 1.0);
""" + NOISE + """
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float cell(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); float d = 1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash3(vec3(i + g, 1.0)), hash3(vec3(i + g, 7.0)));
		o = 0.5 + 0.45 * sin(TIME * 0.9 + 6.2831 * o);
		d = min(d, length(g + o - f));
	}
	return d;
}
void fragment() {
	vec2 p = wp.xz * 0.9;
	float c = pow(1.0 - cell(p), 6.0) + pow(1.0 - cell(p * 1.7 + 3.0), 6.0) * 0.6;
	float ripple = vnoise(vec3(wp.xz * 2.0, 0.0)) * 0.15;
	ALBEDO = sand * (0.85 + ripple);
	EMISSION = light * c * 0.7;
	ROUGHNESS = 0.95;
}
"""

## Lava: dark crust over flowing glowing rock.
const LAVA := """
shader_type spatial;
""" + NOISE + """
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.6 + vec2(TIME * 0.05, TIME * 0.12);
	float n = fbm3(vec3(p, TIME * 0.1));
	float crust = smoothstep(0.48, 0.62, n);
	vec3 hot = mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.75, 0.2), smoothstep(0.2, 0.45, n));
	ALBEDO = mix(hot, vec3(0.12, 0.05, 0.05), crust);
	EMISSION = hot * (1.0 - crust) * 3.5;
	ROUGHNESS = mix(0.4, 0.95, crust);
}
"""

## Soft vertical light shafts (additive), for the sea.
const RAYS := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(0.6, 0.95, 1.0);
uniform float strength = 0.25;
void fragment() {
	float x = UV.x;
	float r = pow(0.5 + 0.5 * sin(x * 21.0 + TIME * 0.4), 3.0) * pow(0.5 + 0.5 * sin(x * 37.0 - TIME * 0.3 + 1.7), 2.0);
	float fade = smoothstep(1.0, 0.0, UV.y) * smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = color * r * fade * strength;
}
"""

## Water / ice surface with a soft sparkle.
const WATER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.35);
uniform vec3 shallow : source_color = vec3(0.2, 0.55, 0.7);
""" + NOISE + """
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = fbm3(vec3(wp.xz * 0.8, TIME * 0.25));
	vec3 nn = normalize(vec3(fbm3(vec3(wp.xz * 1.5, TIME * 0.3)) - 0.5, 1.6, fbm3(vec3(wp.zx * 1.5, TIME * 0.3 + 5.0)) - 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = mix(deep, shallow, n);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
}
"""

## Swaying plants (seaweed), driven by height.
const SWAY := """
shader_type spatial;
uniform vec3 color : source_color = vec3(0.2, 0.7, 0.4);
uniform float amount = 0.25;
void vertex() {
	float k = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * 1.3 + NODE_POSITION_WORLD.x * 1.7) * amount * k * k;
	VERTEX.z += cos(TIME * 1.1 + NODE_POSITION_WORLD.x) * amount * 0.5 * k * k;
}
void fragment() {
	ALBEDO = color * (0.75 + 0.25 * UV.y);
	ROUGHNESS = 0.7;
	RIM = 0.4;
	RIM_TINT = 0.6;
}
"""

## Smoke / glow puff on a camera-facing quad.
const PUFF := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float softness = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = color.rgb;
	ALPHA = color.a * pow(clamp(1.0 - d, 0.0, 1.0), softness);
}
"""

static var _shaders := {}


static func shader(code: String) -> Shader:
	var key := code.hash()
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = code
		_shaders[key] = s
	return _shaders[key]


static func material(code: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(code)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## A camera-facing glowing / smoky disc.
static func puff(parent: Node3D, size: float, color: Color, pos := Vector3.ZERO, additive := false, softness := 1.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mi.mesh = q
	# Additive glows skip the fog: fog would add its own colour over the whole quad.
	var code := PUFF.replace("blend_mix", "blend_add, fog_disabled") if additive else PUFF
	mi.material_override = material(code, {"color": color, "softness": softness})
	mi.scale = Vector3.ONE * size
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Bricks / stones / tiles from world position (no UVs needed).
const MASONRY := """
shader_type spatial;
uniform vec3 brick : source_color = vec3(0.85, 0.42, 0.28);
uniform vec3 mortar : source_color = vec3(0.95, 0.88, 0.8);
uniform vec2 cell = vec2(0.32, 0.16);
uniform float rough = 0.85;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 p = abs(wn.x) > 0.5 ? wp.zy : (abs(wn.y) > 0.5 ? wp.xz : wp.xy);
	p /= cell;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(p);
	vec2 id = floor(p);
	float m = step(0.06, f.x) * step(f.x, 0.94) * step(0.1, f.y) * step(f.y, 0.9);
	vec3 b = brick * (0.82 + 0.3 * h(id));
	ALBEDO = mix(mortar, b, m);
	ROUGHNESS = rough;
}
"""

## Hologram of the next house part.
const HOLO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec3 color : source_color = vec3(0.4, 0.8, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lines = smoothstep(0.4, 0.5, fract(wp.y * 8.0 - TIME * 0.8)) * 0.35;
	float pulse = 0.55 + 0.45 * sin(TIME * 3.0);
	ALBEDO = color * (0.15 + pow(f, 2.0) * 0.9 + lines) * pulse;
}
"""

## Big volcano: rocky slopes with soft vertical ridges and a few slow, glowing lava rivulets.
const VOLCANO := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 base : source_color = vec3(0.2, 0.13, 0.14);
uniform vec3 high : source_color = vec3(0.4, 0.25, 0.24);
uniform vec3 lava : source_color = vec3(1.0, 0.4, 0.08);
uniform float height = 16.0;
uniform float flows = 1.0;
varying vec3 lp;
""" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.x, lp.z);
	float k = clamp(lp.y / height, 0.0, 1.0);
	float n = fbm3(lp * 0.35);
	float ridge = vnoise(vec3(a * 11.0, lp.y * 0.07, 1.0));
	vec3 col = mix(base, high, k * 0.6 + ridge * 0.5) * (0.6 + 0.7 * n);
	float w = vnoise(vec3(a * 3.2 + (fbm3(lp * 0.12) - 0.5) * 2.0, 0.0, 7.0));
	float ch = smoothstep(0.03, 0.0, abs(w - 0.5)) * smoothstep(0.3, 0.92, k);
	float breathe = 0.85 + 0.15 * sin(TIME * 0.5 + lp.y * 0.2);
	ALBEDO = mix(col, lava * 0.5, ch);
	EMISSION = lava * (ch * flows * 2.0 * breathe + smoothstep(0.9, 1.0, k) * 0.25);
	ROUGHNESS = 0.95;
}
"""

## Dark volcanic ground with thin glowing cracks that breathe slowly; they fade with distance.
const BASALT := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 base : source_color = vec3(0.17, 0.11, 0.12);
uniform vec3 glow : source_color = vec3(1.0, 0.38, 0.08);
uniform float cracks = 1.0;
varying vec3 wp;
""" + NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float n = fbm3(vec3(p * 0.45, 0.0));
	float c = smoothstep(0.025, 0.0, abs(fbm3(vec3(p * 0.2, 3.0)) - 0.5)) * smoothstep(-45.0, -8.0, wp.z);
	float pulse = 0.7 + 0.3 * sin(TIME * 0.45 + p.x * 0.25);
	ALBEDO = base * (0.7 + 0.6 * n) * (1.0 - c * 0.4);
	EMISSION = glow * c * cracks * pulse;
	ROUGHNESS = 0.92;
}
"""

## Far-away mountain range seen as a layered silhouette (lit from the front, fogged by distance).
const RIDGE := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform vec3 top : source_color = vec3(0.4, 0.3, 0.4);
uniform vec3 bottom : source_color = vec3(0.2, 0.15, 0.2);
uniform float y0 = 0.0;
uniform float y1 = 10.0;
varying vec3 wp;
""" + NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; NORMAL = vec3(0.0, 0.6, 0.8); }
void fragment() {
	float n = fbm3(vec3(wp.x * 0.12, wp.y * 0.35, 0.0));
	ALBEDO = mix(bottom, top, clamp((wp.y - y0) / (y1 - y0), 0.0, 1.0)) * (0.85 + 0.3 * n);
	ROUGHNESS = 1.0;
}
"""
