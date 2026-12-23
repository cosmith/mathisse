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
	ALBEDO = col * (0.75 + heat * 0.35);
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
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sand : source_color = vec3(0.98, 0.88, 0.66);
uniform vec3 light : source_color = vec3(0.7, 0.95, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 big = texture(noise_tex, p * 0.05).rgb;
	float fine = texture(noise_tex, p * 0.8).g;
	// Ripples left by the water, bending slowly.
	float rip = 0.5 + 0.5 * sin(p.y * 5.0 + p.x * 1.2 + big.r * 14.0);
	ALBEDO = sand * (0.74 + 0.2 * big.r + 0.12 * rip + 0.2 * (fine - 0.4));
	// Light dancing on the sand: where two moving nets of cells meet.
	float a = texture(noise_tex, p * 0.10 + vec2(TIME * 0.010, TIME * 0.007)).b;
	float b = texture(noise_tex, p * 0.13 - vec2(TIME * 0.009, -TIME * 0.006) + 0.4).b;
	EMISSION = light * smoothstep(0.34, 0.62, min(a, b)) * 0.3;
	ROUGHNESS = 0.95;
}
"""

## Lava: dark crust over flowing glowing rock.
const LAVA := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.09 + vec2(TIME * 0.006, 0.0);
	vec3 a = texture(noise_tex, p).rgb;
	vec3 b = texture(noise_tex, p * 2.3 - vec2(TIME * 0.004, 0.3)).rgb;
	float n = a.r * 0.65 + b.r * 0.35;
	float crust = smoothstep(0.50, 0.60, n);
	vec3 hot = mix(vec3(1.0, 0.62, 0.12), vec3(0.9, 0.16, 0.01), smoothstep(0.25, 0.52, n));
	ALBEDO = vec3(0.09, 0.035, 0.035) * crust;
	EMISSION = hot * (1.0 - crust) * 1.25;
	ROUGHNESS = 0.9;
	float bank = abs(UV.y - 0.5) * 2.0 + (texture(noise_tex, wp.xz * 0.12).r - 0.5) * 0.9;
	ALPHA = smoothstep(0.85, 0.7, bank);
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

## Water: slow ripples, bright glints, deeper colour when looking straight down.
const WATER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.35);
uniform vec3 shallow : source_color = vec3(0.2, 0.55, 0.7);
uniform float scale = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * scale;
	vec3 a = texture(noise_tex, p * 0.11 + vec2(TIME * 0.010, TIME * 0.006)).rgb;
	vec3 b = texture(noise_tex, p * 0.17 - vec2(TIME * 0.008, -TIME * 0.011)).rgb;
	float web = smoothstep(0.62, 0.95, a.b * 0.55 + b.b * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4((a.r - 0.5) * 0.35, 1.0, (b.r - 0.5) * 0.35, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(deep, shallow, clamp(a.r * 0.5 + b.g * 0.35 + f * 0.4, 0.0, 1.0)) + shallow * web * 0.45;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
"""


static func water(deep: Color, shallow: Color, scale := 1.0) -> ShaderMaterial:
	return material(WATER, {"noise_tex": Surf.NOISE_TEX, "deep": deep, "shallow": shallow, "scale": scale})

## Swaying plants (seaweed), driven by height.
const SWAY := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 color : source_color = vec3(0.2, 0.7, 0.4);
uniform float amount = 0.1;
uniform float height = 2.0;
varying float k;
void vertex() {
	k = clamp(VERTEX.y / height, 0.0, 1.0);
	VERTEX.x += sin(TIME * 0.9 - VERTEX.y * 1.4 + NODE_POSITION_WORLD.x * 1.7) * amount * height * k;
	VERTEX.z += cos(TIME * 0.7 - VERTEX.y * 1.1 + NODE_POSITION_WORLD.x) * amount * 0.6 * height * k;
}
void fragment() {
	ALBEDO = mix(color * 0.45, mix(color, vec3(0.75, 0.95, 0.4), 0.3), k);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	BACKLIGHT = color * 0.25;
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


## Bricks / stones / planks, from the position on the object (no UVs needed). The edges of each
## brick catch the light. round_r: radius of a round tower (0 for flat walls).
const MASONRY := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 brick : source_color = vec3(0.85, 0.42, 0.28);
uniform vec3 mortar : source_color = vec3(0.95, 0.88, 0.8);
uniform vec2 cell = vec2(0.32, 0.16);
uniform float rough = 0.85;
uniform float round_r = 0.0;
uniform float gap = 0.022;
varying vec3 lp;
varying vec3 ln;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL / s;
}
void fragment() {
	vec3 n = abs(normalize(ln));
	vec2 p = n.x > max(n.y, n.z) ? lp.zy : (n.y > n.z ? lp.xz : lp.xy);
	if (round_r > 0.0 && n.y < 0.7) {
		// A whole number of stones around the tower.
		p = vec2(atan(lp.x, lp.z) / 6.28318 * round(6.28318 * round_r / cell.x) * cell.x, lp.y);
	}
	vec2 q = p / cell;
	float row = floor(q.y);
	q.x += mod(row, 2.0) * 0.5;
	vec2 id = floor(q);
	// Distance to the edge of the brick, in world units, with slightly rounded corners.
	vec2 d = (0.5 - abs(fract(q) - 0.5)) * cell;
	float edge = min(d.x, d.y) - 0.012 * smoothstep(0.05, 0.0, max(d.x, d.y));
	float w = max(fwidth(p.x) + fwidth(p.y), 0.002);
	float m = smoothstep(gap * 0.5 - w * 0.5, gap * 0.5 + w * 0.5 + 0.004, edge);
	float bevel = smoothstep(gap * 0.5, gap * 0.5 + 0.03, edge);
	vec3 grain = texture(noise_tex, p * 0.9 + id * 0.37).rgb;
	vec3 b = brick * (0.80 + 0.26 * h(id)) * (0.84 + 0.32 * grain.g);
	b = mix(b, b * vec3(1.05, 0.95, 0.9), h(id + 7.0));
	b *= mix(0.82, 1.0, bevel);
	ALBEDO = mix(mortar * (0.78 + 0.2 * grain.r), b, m);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
"""


static func masonry(brick, mortar, cell := Vector2(0.32, 0.16), round_r := 0.0, rough := 0.85, gap := 0.022) -> ShaderMaterial:
	return Surf._m("masonry|%s|%s|%s|%.2f|%.2f|%.3f" % [brick, mortar, cell, round_r, rough, gap], MASONRY, {"noise_tex": Surf.NOISE_TEX, "brick": Color(brick), "mortar": Color(mortar), "cell": cell, "round_r": round_r, "rough": rough, "gap": gap})


## Boulders: grain, darker near the ground, a touch of moss-free cool light on top.
const STONE := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.6, 0.64, 0.7);
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 w = pow(abs(normalize(ln)), vec3(3.0));
	w /= w.x + w.y + w.z;
	vec3 a = texture(noise_tex, lp.zy * 0.7).rgb * w.x + texture(noise_tex, lp.xz * 0.7).rgb * w.y + texture(noise_tex, lp.xy * 0.7).rgb * w.z;
	vec3 c = base * (0.72 + 0.28 * a.r + 0.32 * (a.g - 0.35));
	c *= mix(0.6, 1.0, smoothstep(0.0, 0.45, lp.y));
	ALBEDO = mix(c, c * 1.18, smoothstep(0.3, 1.0, ln.y));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
"""

## Moon dust: soft patches, small craters with a lit rim.
const MOON := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.76, 0.79, 0.91);
uniform float scale = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * scale;
	vec3 big = texture(noise_tex, p * 0.045).rgb;
	vec3 mid = texture(noise_tex, p * 0.16 + 0.3).rgb;
	float fine = texture(noise_tex, p * 0.9).g;
	vec3 c = base * (0.66 + 0.36 * big.r + 0.24 * (fine - 0.4));
	// Craters: dark floor, bright rim.
	float d = mid.b;
	c *= 1.0 - 0.28 * smoothstep(0.16, 0.10, d) + 0.18 * smoothstep(0.05, 0.0, abs(d - 0.19));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

## Hologram of the next house part.
const HOLO := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 color : source_color = vec3(0.25, 0.62, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lines = smoothstep(0.35, 0.5, abs(fract(wp.y * 6.0 - TIME * 0.6) - 0.5));
	float pulse = 0.8 + 0.2 * sin(TIME * 2.4);
	ALBEDO = mix(color, vec3(0.85, 0.97, 1.0), clamp(pow(f, 2.0) + lines * 0.35, 0.0, 1.0));
	ALPHA = clamp(0.2 + pow(f, 2.0) * 0.6 + lines * 0.16, 0.0, 0.85) * pulse;
}
"""

const STAR_SDF := """
float star_shape(vec2 p, float r) {
	// Distance to a five-pointed star (negative inside).
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.5 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
"""

## Cloth waving from its left edge (or hanging from its top), with a star printed on it.
const FLAG := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.5, 0.6);
uniform vec3 star : source_color = vec3(1.0);
uniform vec2 size = vec2(0.8, 0.5);
uniform float hang = 0.0;
uniform float amount = 0.06;
uniform float star_r = 0.17;
varying vec2 q;
varying float fold;
""" + STAR_SDF + """
void vertex() {
	q = VERTEX.xy;
	float k = hang > 0.5 ? (0.5 - q.y / size.y) : (q.x / size.x + 0.5);
	float ph = (hang > 0.5 ? -q.y : q.x) * 8.0 - TIME * 4.0;
	VERTEX.z += sin(ph) * amount * k;
	fold = cos(ph) * k;
	NORMAL = normalize(vec3(hang > 0.5 ? 0.0 : -fold * 0.45, hang > 0.5 ? fold * 0.45 : 0.0, 1.0));
}
void fragment() {
	float d = star_shape(q - vec2(0.0, hang * 0.08 * size.y), star_r);
	vec3 c = mix(star, color, smoothstep(-0.004, 0.004, d));
	// A lighter band along the edges.
	vec2 e = size * 0.5 - abs(q);
	c = mix(c, star, 0.55 * smoothstep(0.012, 0.02, min(e.x, e.y)) * smoothstep(0.034, 0.026, min(e.x, e.y)));
	ALBEDO = c * (1.0 + fold * 0.1);
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""

## Star that always faces the camera.
const STAR := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.9, 0.5);
varying float ph;
""" + STAR_SDF + """
void vertex() {
	ph = NODE_POSITION_WORLD.y * 7.0;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	float d = star_shape(UV * 2.0 - 1.0, 0.62);
	ALBEDO = mix(color, vec3(1.0), smoothstep(0.0, -0.3, d) * 0.6);
	ALPHA = clamp(smoothstep(0.03, -0.03, d) + 0.35 * smoothstep(0.35, 0.0, d), 0.0, 1.0) * (0.8 + 0.2 * sin(TIME * 2.0 + ph));
}
"""

## Window pane: warm light inside, a curtain on each side, a slanted reflection of the sky.
const PANE := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 warm : source_color = vec3(1.0, 0.85, 0.5);
varying vec2 q;
void vertex() { q = VERTEX.xy; }
void fragment() {
	vec3 c = mix(vec3(1.0, 0.72, 0.36), warm, smoothstep(-0.5, 0.4, q.y));
	float curtain = smoothstep(0.22, 0.26, abs(q.x) + (0.5 - q.y) * 0.12);
	c = mix(c, vec3(1.0, 0.95, 0.88) * (0.86 + 0.14 * sin(q.x * 60.0)), curtain * 0.8);
	float s = q.x * 0.8 + q.y;
	float shine = smoothstep(0.02, 0.05, s) * smoothstep(0.2, 0.17, s) + smoothstep(0.26, 0.28, s) * smoothstep(0.34, 0.32, s);
	ALBEDO = c * 0.55;
	EMISSION = c * 0.42 + vec3(0.75, 0.9, 1.0) * shine * 0.28;
	ROUGHNESS = 0.15;
}
"""


static func star(parent: Node3D, size: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	mi.mesh = q
	mi.material_override = Surf._m("star|" + color.to_html(), STAR, {"color": color})
	mi.scale = Vector3.ONE * size
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Waving flag with its left edge at pos (hang: banner with its top edge at pos).
static func flag(parent: Node3D, size: Vector2, color: Color, star_color: Color, pos: Vector3, hang := false, star_r := 0.15) -> Node3D:
	var n := Gfx.node(parent, pos)
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = size
	pm.subdivide_width = 2 if hang else 14
	pm.subdivide_depth = 14 if hang else 2
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = Surf._m("flag|%s|%s|%s|%s" % [color.to_html(), star_color.to_html(), size, hang], FLAG, {"color": color, "star": star_color, "size": size, "hang": 1.0 if hang else 0.0, "amount": 0.03 if hang else size.x * 0.09, "star_r": star_r})
	mi.position = Vector3(0, -size.y / 2.0, 0) if hang else Vector3(size.x / 2.0, 0, 0)
	n.add_child(mi)
	return n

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
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.42, 0.29, 0.32);
uniform vec3 glow : source_color = vec3(1.0, 0.38, 0.08);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 big = texture(noise_tex, p * 0.05).rgb;
	vec3 mid = texture(noise_tex, p * 0.13 + 0.2).rgb;
	float fine = texture(noise_tex, p * 0.8).g;
	// Thin glowing cracks: a contour line of the soft noise.
	float n = big.r * 0.7 + mid.r * 0.3;
	float w = abs(n - 0.5);
	float c = smoothstep(0.014, 0.003, w) * smoothstep(-45.0, -8.0, wp.z);
	float halo = smoothstep(0.06, 0.0, w) * smoothstep(-45.0, -8.0, wp.z);
	float pulse = 0.75 + 0.25 * sin(TIME * 0.45 + p.x * 0.25);
	ALBEDO = base * (0.62 + 0.4 * mid.r + 0.4 * (fine - 0.35)) * (1.0 - c);
	EMISSION = glow * (c * 1.1 + halo * 0.12) * pulse;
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

## Coral: tiny bumps, paler tips.
const CORAL := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 w = pow(abs(normalize(ln)), vec3(4.0));
	w /= w.x + w.y + w.z;
	float d = texture(noise_tex, lp.zy * 1.6).b * w.x + texture(noise_tex, lp.xz * 1.6).b * w.y + texture(noise_tex, lp.xy * 1.6).b * w.z;
	vec3 c = mix(mix(base, vec3(1.0), 0.45), base, smoothstep(0.08, 0.3, d));
	ALBEDO = c * mix(0.55, 1.05, smoothstep(-0.1, 0.45, lp.y));
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = base * 0.15;
}
"""

const FISH := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 col : source_color;
uniform vec3 belly : source_color;
uniform float stripes = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 q = lp;
	vec3 c = mix(belly, col, smoothstep(-0.6, -0.1, q.y));
	if (stripes > 0.0) {
		float s = abs(fract(q.x * stripes * 0.42 + 0.32 + q.y * q.y * 0.08) - 0.5);
		c = mix(c, vec3(1.0), smoothstep(0.30, 0.34, s) * smoothstep(0.75, 0.6, abs(q.x)));
	}
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.5;
}
"""

const SHELL := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 base : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float fan = atan(lp.x, lp.z + 1.15);
	float rib = 0.5 + 0.5 * cos(fan * 21.0);
	float d = length(vec2(lp.x, lp.z + 1.0));
	float bands = 0.5 + 0.5 * sin(d * 11.0);
	vec3 c = mix(base * 0.72, mix(base, vec3(1.0), 0.45), rib * 0.75 + bands * 0.25);
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.45;
}
"""

## Rings of a planet: thin bands, see-through, seen from both sides.
const RING := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float band = 0.6 + 0.4 * sin(d * 60.0) * sin(d * 23.0 + 1.0);
	float gap = smoothstep(0.012, 0.03, abs(d - 0.84));
	ALBEDO = mix(vec3(0.85, 0.5, 0.32), vec3(1.0, 0.86, 0.66), band);
	ALPHA = smoothstep(0.62, 0.65, d) * smoothstep(1.0, 0.97, d) * gap * (0.55 + 0.4 * band);
}
"""

const GEM := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 tint : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// Flat facets: the normal of each little face.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	NORMAL = n;
	float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	ALBEDO = tint * 0.55;
	EMISSION = tint * (0.22 + 0.3 * smoothstep(0.0, 0.7, lp.y) + f * 0.35);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
}
"""

const BERG := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	NORMAL = n;
	float up = dot((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float g = texture(noise_tex, lp.xy * 0.12 + lp.zz * 0.07).r;
	vec3 c = mix(vec3(0.24, 0.55, 0.80), vec3(0.72, 0.90, 1.0), smoothstep(-0.5, 5.0, lp.y + g * 2.0));
	ALBEDO = mix(c, vec3(0.95, 0.98, 1.0), smoothstep(0.35, 0.6, up + g * 0.3));
	EMISSION = vec3(0.05, 0.16, 0.24) * smoothstep(2.5, 0.0, lp.y);
	ROUGHNESS = 0.35;
}
"""

const SNOW := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz + wp.y * 0.6;
	float big = texture(noise_tex, p * vec2(0.045, 0.09)).r;
	float mid = texture(noise_tex, p * vec2(0.16, 0.3) + 0.4).r;
	float fine = texture(noise_tex, p * 1.3).g;
	float k = clamp(big * 0.7 + mid * 0.45 - 0.08, 0.0, 1.0);
	vec3 c = mix(vec3(0.56, 0.74, 0.95), vec3(0.96, 0.98, 1.0), k);
	ALBEDO = c * (0.95 + 0.1 * (fine - 0.4));
	// Sparkles that come and go.
	float sp = smoothstep(0.80, 0.9, texture(noise_tex, p * 2.1).g) * (0.5 + 0.5 * sin(TIME * 1.5 + p.x * 9.0 + p.y * 7.0));
	EMISSION = vec3(0.5) * sp * smoothstep(-14.0, 0.0, wp.z);
	ROUGHNESS = 0.9;
}
"""

const PENGUIN := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// White tummy and two white cheeks, painted on.
	float belly = length((lp.xy - vec2(0.0, -0.28)) / vec2(0.68, 0.70)) - 1.0;
	float face = min(length((lp.xy - vec2(0.27, 0.62)) / vec2(0.33, 0.30)), length((lp.xy - vec2(-0.27, 0.62)) / vec2(0.33, 0.30))) - 1.0;
	float d = min(belly, face);
	float w = fwidth(d);
	float k = smoothstep(w, -w, d) * step(0.0, lp.z);
	ALBEDO = mix(vec3(0.028, 0.04, 0.095), vec3(0.95, 0.96, 1.0), k);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
}
"""

const BALLOON := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float an = atan(lp.x, lp.z) / 6.28318 * 12.0;
	float s = abs(fract(an * 0.5) - 0.5) * 2.0;
	float w = fwidth(s) + 0.001;
	vec3 c = mix(a, b, smoothstep(0.5 - w, 0.5 + w, s) * step(-1.25, lp.y));
	c *= 0.82 + 0.18 * smoothstep(0.0, 0.16, abs(fract(an) - 0.0) * abs(fract(an) - 1.0) * 4.0);
	ALBEDO = c;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.2;
}
"""

## Small volcano cone: ashy slopes, lava in its mouth and a few drips.
const VENT := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.x, lp.z) / 6.28318;
	vec3 n = texture(noise_tex, vec2(a * 3.0, lp.y * 0.8)).rgb;
	float r = length(lp.xz);
	vec3 c = mix(vec3(0.16, 0.085, 0.10), vec3(0.34, 0.20, 0.21), smoothstep(0.0, 0.6, lp.y)) * (0.7 + 0.5 * n.r + 0.3 * (n.g - 0.4));
	float mouth = smoothstep(0.29, 0.26, r) * step(0.4, lp.y);
	float len = 0.20 + 0.32 * texture(noise_tex, vec2(a * 2.0, 0.3)).r;
	float ch = smoothstep(0.60, 0.66, texture(noise_tex, vec2(a * 5.0, 0.7)).r) * smoothstep(len, len - 0.12, 0.64 - lp.y);
	float hot = max(mouth, ch);
	ALBEDO = c * (1.0 - hot);
	EMISSION = mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.55, 0.12), clamp(mouth + n.r * 0.3, 0.0, 1.0)) * hot * (1.0 + 0.1 * sin(TIME * 1.1));
	ROUGHNESS = 0.95;
}
"""

## Fine sand seen from any side.
const SAND_WALL := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(wp.x, wp.y - wp.z);
	float big = texture(noise_tex, p * vec2(0.06, 0.1)).r;
	float fine = texture(noise_tex, p * 0.9).g;
	float rip = 0.5 + 0.5 * sin(p.y * 7.0 + big * 16.0 + p.x * 0.7);
	ALBEDO = vec3(0.93, 0.75, 0.45) * (0.8 + 0.18 * big + 0.09 * rip + 0.2 * (fine - 0.4));
	ROUGHNESS = 0.95;
}
"""

## Palm leaf: a flattened tube, folded along its middle, darker veins.
const LEAFLET := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 color : source_color;
varying vec3 lp;
void vertex() {
	float side = VERTEX.z;
	// Flatten the tube into a blade whose two halves hang down.
	VERTEX.y -= abs(side) * 0.7;
	lp = VERTEX;
	VERTEX.y += sin(TIME * 1.1 + NODE_POSITION_WORLD.x * 3.0 + VERTEX.x) * 0.02 * VERTEX.x;
}
void fragment() {
	float vein = 0.5 + 0.5 * sin((lp.x * 1.2 - abs(lp.z) * 1.6) * 46.0);
	ALBEDO = color * (0.72 + 0.28 * vein) * mix(0.75, 1.1, smoothstep(0.0, 0.8, lp.x));
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	BACKLIGHT = color * 0.3;
}
"""
