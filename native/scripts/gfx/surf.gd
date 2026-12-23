class_name Surf
## Textured materials: grass, earth, leaves, wood, clouds, roof tiles, sand, snow. They use the
## small tileable textures of assets/textures (made by tools/make_textures.py), read from the
## position on the object, so nothing needs UVs. Textures are much cheaper than computing noise
## for every pixel, which matters on a phone.

const NOISE_TEX := preload("res://assets/textures/noise.png")
const GRASS_TEX := preload("res://assets/textures/grass.png")
const LEAVES_TEX := preload("res://assets/textures/leaves.png")
const WOOD_TEX := preload("res://assets/textures/wood.png")

## Position on the object in world units (a unit box scaled to a plank keeps the right grain).
const LOCAL := """
varying vec3 lp;
varying vec3 ln;
varying float tone;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL / s;
	tone = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.99, 78.23, 37.72))) * 4375.85);
}
"""

const GRASS := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D grass_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.2, 0.5, 0.2);
uniform vec3 light : source_color = vec3(0.6, 0.9, 0.4);
uniform float grain = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// Blades up close, wide soft patches from afar, darker on the lip that hangs over the edge.
	float blades = texture(grass_tex, lp.xz * 0.55).r;
	float patches = texture(grass_tex, lp.zx * 0.085).g;
	float k = clamp(0.5 + (blades - 0.42) * 1.0 * grain + (patches - 0.5) * 0.75, 0.0, 1.0);
	vec3 c = mix(dark, light, k);
	c *= mix(0.62, 1.0, smoothstep(-0.55, -0.03, lp.y));
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
"""

const EARTH := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.72, 0.46, 0.29);
uniform vec3 deep : source_color = vec3(0.42, 0.26, 0.22);
uniform float depth = 4.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.x, lp.z) / 6.28318;
	float r = max(length(lp.xz), 0.4);
	vec2 uv = vec2(a * 4.0, lp.y * 0.22);
	vec3 n = texture(noise_tex, uv).rgb;
	float fine = texture(noise_tex, uv * 3.0).g;
	// Layers of earth, wavy and uneven, with paler stones caught in them.
	float layer = fract(lp.y * 0.75 + n.r * 0.7);
	float band = smoothstep(0.0, 0.12, layer) * smoothstep(1.0, 0.7, layer);
	vec3 c = mix(base, deep, smoothstep(0.0, 1.0, -lp.y / depth) * 0.75);
	c *= 0.78 + 0.22 * band + (fine - 0.5) * 0.3;
	float stone = smoothstep(0.2, 0.15, n.b) * step(0.45, n.g);
	c = mix(c, vec3(0.62, 0.52, 0.46) * (0.8 + 0.4 * fine), stone * 0.6);
	// The grass above throws a soft shade on the top of the earth.
	c *= mix(1.0, 0.55, smoothstep(-0.9, -0.2, lp.y));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

const LEAF := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D leaves_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.3, 0.73, 0.37);
uniform float y0 = 0.4;
uniform float y1 = 1.6;
uniform float size = 1.4;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	// The canopy sways a little, more at the top.
	float k = smoothstep(y0, y1, VERTEX.y);
	lp = VERTEX;
	ln = NORMAL;
	float ph = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	VERTEX.x += sin(TIME * 0.9 + ph) * 0.025 * k * y1;
	VERTEX.z += cos(TIME * 0.7 + ph) * 0.018 * k * y1;
}
void fragment() {
	vec3 w = pow(abs(normalize(ln)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = lp * size;
	float h = texture(leaves_tex, q.zy).r * w.x + texture(leaves_tex, q.xz).r * w.y + texture(leaves_tex, q.xy).r * w.z;
	float k = clamp((lp.y - y0) / (y1 - y0), 0.0, 1.0);
	// Sunlit and slightly yellow at the top, cool and dark underneath and between the leaves.
	vec3 lit = mix(base, vec3(0.75, 0.95, 0.35), 0.28);
	vec3 low = base * vec3(0.42, 0.55, 0.62);
	vec3 c = mix(low, lit, clamp(k * 0.75 + ln.y * 0.25 + 0.05, 0.0, 1.0));
	c *= 0.62 + 0.62 * h;
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = base * 0.18;
}
"""

const WOOD := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D wood_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.6, 0.4, 0.25);
uniform float contrast = 1.0;
uniform float rough = 0.75;
uniform vec3 along = vec3(0.0, 1.0, 0.0);
""" + LOCAL + """void fragment() {
	// The grain runs along the given axis of the object.
	vec3 p = lp;
	vec3 n = abs(ln);
	if (along.x > 0.5) { p = p.yxz; n = n.yxz; }
	else if (along.z > 0.5) { p = p.xzy; n = n.xzy; }
	vec2 uv = n.x > n.z ? p.zy : p.xy;
	if (n.y > max(n.x, n.z)) { uv = p.xz; }
	uv = uv * vec2(1.1, 0.45) + vec2(tone * 3.7, tone * 1.3);
	vec2 g = texture(wood_tex, uv).rg;
	vec3 c = base * (0.9 + 0.2 * tone);
	c *= mix(1.0, 0.68 + 0.62 * g.r, contrast);
	c = mix(c, c * vec3(1.08, 0.98, 0.86), g.g);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
"""

## Clouds: white on top, blue-grey underneath, a sunny edge; no lights needed.
const CLOUD := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade : source_color = vec3(0.68, 0.79, 0.93);
uniform vec3 sun_dir = vec3(0.45, 0.75, 0.5);
varying vec3 wn;
varying vec3 lp;
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize(wn);
	float soft = texture(noise_tex, lp.xy * 0.13 + lp.zz * 0.05).r - 0.5;
	float k = dot(n, normalize(sun_dir)) * 0.5 + 0.5 + soft * 0.35;
	vec3 c = mix(shade, lit, smoothstep(0.12, 0.72, k));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, lit, rim * 0.5);
}
"""

## Rows of rounded roof tiles running down the slope (local x), each one lapping over the next.
const ROOF := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tile : source_color = vec3(0.85, 0.28, 0.23);
uniform vec2 cell = vec2(0.24, 0.26);
uniform float dir = 1.0;
""" + LOCAL + """
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = vec2(lp.z / cell.y, lp.x * dir / cell.x);
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(p);
	float x = f.x * 2.0 - 1.0;
	// The lower edge of each tile is an arc; under it shows the tile of the next row.
	float edge = 0.72 + 0.28 * sqrt(max(0.0, 1.0 - x * x));
	float under = step(edge, f.y);
	vec2 id = vec2(floor(p.x + under * 0.5), row + under);
	float v = under > 0.5 ? (f.y - edge) : f.y;
	float shade = mix(0.55, 1.0, smoothstep(0.0, 0.28, v + (under > 0.5 ? 0.0 : 0.28 * (1.0 - edge))));
	float gap = under > 0.5 ? 1.0 : smoothstep(1.0, 0.92, abs(x));
	vec3 c = tile * (0.84 + 0.3 * h(id)) * shade * mix(0.7, 1.0, gap);
	c *= 0.9 + 0.2 * texture(noise_tex, lp.xz * 0.9).g;
	ALBEDO = c;
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
"""

const TUFT := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
uniform vec3 root : source_color = vec3(0.25, 0.55, 0.22);
uniform vec3 tip : source_color = vec3(0.65, 0.93, 0.42);
varying float k;
varying float t;
void vertex() {
	k = UV.y;
	vec3 o = MODEL_MATRIX[3].xyz;
	t = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	float wind = sin(TIME * 1.6 + o.x * 1.3 + o.z * 0.9) * 0.6 + sin(TIME * 2.7 + o.x * 3.1) * 0.4;
	VERTEX.x += wind * 0.035 * k * k;
	// Lit like the ground under it, so that the tufts melt into the lawn.
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(root, tip, k) * (0.88 + 0.24 * t);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
"""

## Soft dark spot where something touches the ground (there is no ambient occlusion on phones).
const CONTACT := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(0.05, 0.12, 0.1);
uniform float strength = 0.4;
uniform vec2 inner = vec2(0.0);
void fragment() {
	// Distance to a rounded rectangle: inner is the solid part (0..1), the rest fades out.
	vec2 q = max(abs(UV - 0.5) * 2.0 - inner, vec2(0.0)) / max(vec2(1.0) - inner, vec2(0.001));
	ALBEDO = color;
	ALPHA = strength * pow(clamp(1.0 - length(q), 0.0, 1.0), 1.4);
}
"""

static var _mats := {}


static func _m(key: String, code: String, params: Dictionary) -> ShaderMaterial:
	if not _mats.has(key):
		_mats[key] = Shaders.material(code, params)
	return _mats[key]


static func _c(color) -> Color:
	return color if color is Color else Color(color)


static func grass(color, grain := 1.0) -> ShaderMaterial:
	var c := _c(color)
	return _m("grass|%s|%.1f" % [c.to_html(), grain], GRASS, {"grass_tex": GRASS_TEX, "grain": grain,
		"dark": Color.from_hsv(fposmod(c.h + 0.035, 1.0), minf(1.0, c.s * 1.12), c.v * 0.66), "light": Color.from_hsv(c.h, c.s * 0.92, minf(1.0, c.v * 1.06))})


static func earth(color, depth: float) -> ShaderMaterial:
	var c := _c(color)
	return _m("earth|%s|%.1f" % [c.to_html(), depth], EARTH, {"noise_tex": NOISE_TEX, "base": c, "deep": Color.from_hsv(fposmod(c.h - 0.03, 1.0), c.s * 0.85, c.v * 0.55), "depth": depth})


static func leaf(color, y0: float, y1: float, size := 0.8) -> ShaderMaterial:
	var c := _c(color)
	return _m("leaf|%s|%.2f|%.2f|%.2f" % [c.to_html(), y0, y1, size], LEAF, {"leaves_tex": LEAVES_TEX, "noise_tex": NOISE_TEX, "base": c, "y0": y0, "y1": y1, "size": size})


## along: local axis of the grain ("x", "y" or "z").
static func wood(color, along := "y", contrast := 1.0, rough := 0.75) -> ShaderMaterial:
	var c := _c(color)
	var ax := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}
	return _m("wood|%s|%s|%.2f|%.2f" % [c.to_html(), along, contrast, rough], WOOD, {"wood_tex": WOOD_TEX, "base": c, "along": ax[along], "contrast": contrast, "rough": rough})


static func cloud(lit := Color.WHITE, shade := Color("#aecbee"), sun := Vector3(0.45, 0.75, 0.5)) -> ShaderMaterial:
	return _m("cloud|%s|%s|%s" % [lit.to_html(), shade.to_html(), sun], CLOUD, {"noise_tex": NOISE_TEX, "lit": lit, "shade": shade, "sun_dir": sun})


## dir: which way is down along the local x of the slab (1 or -1).
static func roof(color, dir := 1.0, cell := Vector2(0.24, 0.26)) -> ShaderMaterial:
	var c := _c(color)
	return _m("roof|%s|%.0f|%s" % [c.to_html(), dir, cell], ROOF, {"noise_tex": NOISE_TEX, "tile": c, "dir": dir, "cell": cell})


static func tuft(color) -> ShaderMaterial:
	var c := _c(color)
	return _m("tuft|%s" % c.to_html(), TUFT, {"root": Color.from_hsv(fposmod(c.h + 0.025, 1.0), minf(1.0, c.s * 1.08), c.v * 0.76), "tip": Color.from_hsv(fposmod(c.h - 0.02, 1.0), c.s * 0.88, minf(1.0, c.v * 1.08))})


## Contact shadow lying on the ground: size is the outside of the fade, inner the solid part.
static func contact(parent: Node3D, pos: Vector3, size: Vector2, strength := 0.4, inner := Vector2.ZERO, rot_y := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.name = "Contact"
	mi.mesh = q
	mi.material_override = _m("contact|%.2f|%s" % [strength, inner], CONTACT, {"strength": strength, "inner": inner})
	mi.rotation_degrees = Vector3(-90, rot_y, 0)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
