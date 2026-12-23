class_name Env
## Lighting and atmosphere presets: sky, sun, ambient light, fog, glow and colour grading.

const SKY_SHADER := """
shader_type sky;
uniform vec3 top_color : source_color = vec3(0.2, 0.5, 0.95);
uniform vec3 horizon_color : source_color = vec3(0.75, 0.9, 1.0);
uniform vec3 bottom_color : source_color = vec3(0.45, 0.7, 0.9);
uniform float horizon_soft = 0.25;
uniform float sun_size = 0.03;
uniform float sun_glow = 0.35;
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform float clouds = 0.0;
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform float nebula = 0.0;
uniform vec3 nebula_a : source_color = vec3(0.6, 0.2, 0.9);
uniform vec3 nebula_b : source_color = vec3(0.1, 0.4, 0.9);

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Soft noise around the sky without seams: three flat projections blended together.
float tri(vec3 d, float s, vec2 o) {
	vec3 w = pow(abs(d), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(noise_tex, d.zy * s + o).r * w.x + texture(noise_tex, d.xz * s + o.yx).r * w.y + texture(noise_tex, d.xy * s + o).r * w.z;
}
// One layer of round stars, on the faces of a cube.
vec3 star_layer(vec3 d, float cells, float density, float size) {
	vec3 a = abs(d);
	vec2 uv = a.x > a.y && a.x > a.z ? d.zy / a.x : (a.y > a.z ? d.xz / a.y + 9.0 : d.xy / a.z + 4.0);
	uv *= cells;
	vec2 id = floor(uv);
	float r = hash(id);
	vec2 c = vec2(hash(id + 3.7), hash(id + 9.2)) * 0.6 + 0.2;
	float big = pow(hash(id + 5.5), 3.0);
	float l = length(fract(uv) - c);
	float tw = 0.7 + 0.3 * sin(TIME * (0.8 + big * 1.5) + r * 60.0);
	float core = smoothstep(size * (0.6 + big), 0.0, l) * 1.6 + smoothstep(size * 4.0, 0.0, l) * big * 0.35;
	vec3 tint = mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.86, 0.68), hash(id + 1.9));
	return tint * core * tw * step(1.0 - density, r);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.6 + horizon_soft, h));
	col = mix(col, bottom_color, smoothstep(0.0, -0.25, h));
	if (LIGHT0_ENABLED) {
		float sd = distance(d, LIGHT0_DIRECTION);
		col += sun_color * sun_glow * pow(max(0.0, 1.0 - sd * 0.9), 6.0);
		if (!AT_CUBEMAP_PASS) {
			col = mix(col, sun_color * 4.0, smoothstep(sun_size, sun_size * 0.7, sd));
		}
	}
	if (nebula > 0.0) {
		float n = tri(d, 0.22, vec2(TIME * 0.0006, 0.1)) * 0.65 + tri(d, 0.6, vec2(0.4, 0.2)) * 0.35;
		float n2 = tri(d, 0.3, vec2(0.7, 0.55)) * 0.6 + tri(d, 0.9, vec2(0.15, 0.8)) * 0.4;
		float lane = tri(d, 0.8, vec2(0.33, 0.9));
		col += nebula * (nebula_a * smoothstep(0.42, 0.85, n) + nebula_b * smoothstep(0.45, 0.9, n2)) * (0.45 + 0.75 * lane);
	}
	if (stars > 0.0 && !AT_CUBEMAP_PASS) {
		col += (star_layer(d, 13.0, 0.34, 0.035) + star_layer(d.zxy, 30.0, 0.3, 0.05) * 0.6) * stars * smoothstep(-0.05, 0.15, h);
	}
	if (aurora > 0.0 && h > 0.0) {
		// Curtains: a wavy line across the sky, fading upwards, with fine vertical rays.
		vec2 uv = d.xz / (h + 0.35);
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float w = texture(noise_tex, vec2(uv.x * 0.09 + TIME * 0.0016 + fi * 0.37, fi * 0.5 + TIME * 0.0008)).r - 0.5;
			float y = -uv.y - 1.0 - fi * 0.55 + w * 2.4;
			float ray = 0.55 + 0.75 * texture(noise_tex, vec2(uv.x * 0.9 + w * 1.5, TIME * 0.004 + fi)).r;
			float curtain = smoothstep(-0.16, 0.06, y) * exp(-max(y, 0.0) * 2.6);
			vec3 ac = mix(vec3(0.08, 0.95, 0.55), vec3(0.45, 0.25, 1.0), smoothstep(0.0, 0.9, y));
			col += ac * curtain * ray * aurora * (0.85 - fi * 0.35) * smoothstep(0.02, 0.25, h);
		}
	}
	if (clouds > 0.0 && h > -0.02) {
		// High, thin clouds: brighter where they are thick, their shaded side away from the sun.
		vec2 uv = d.xz / (h + 0.28) * 0.16 + vec2(TIME * 0.0007, 0.0);
		float c = texture(noise_tex, uv).r * 0.7 + texture(noise_tex, uv * 2.7 + 0.3).r * 0.3;
		float c2 = texture(noise_tex, uv + vec2(0.012, 0.018)).r * 0.7 + texture(noise_tex, uv * 2.7 + 0.33).r * 0.3;
		float m = smoothstep(0.5, 0.8, c) * clouds * smoothstep(0.0, 0.3, h);
		col = mix(col, cloud_color * (1.0 + clamp((c - c2) * 1.6, -0.18, 0.12)), m);
	}
	COLOR = col;
}
"""

static var _sky_shader: Shader


static func sky_material(p: Dictionary) -> ShaderMaterial:
	if _sky_shader == null:
		_sky_shader = Shader.new()
		_sky_shader.code = SKY_SHADER
	var m := ShaderMaterial.new()
	m.shader = _sky_shader
	m.set_shader_parameter("noise_tex", Surf.NOISE_TEX)
	for k in p:
		m.set_shader_parameter(k, p[k])
	return m


## preset: lobby, sea, space, sky, volcano, arctic, shop, house, path
static func make(preset: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Env"
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# The light coming from the sky is computed once: the drifting clouds barely change it, and
	# computing it at every frame is expensive on a phone.
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.55
	e.ambient_light_color = Color("#fff4e8")
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Linear: colours stay as vivid as they were picked (filmic curves turned everything milky).
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 1.0
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.set_glow_level(0, 0.0)
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 1.0)
	e.set_glow_level(3, 0.8)
	e.set_glow_level(4, 0.5)
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.04
	e.adjustment_contrast = 1.02
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_normal_bias = 3.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.light_angular_distance = 1.5
	var p := {}
	match preset:
		"sea":
			# Lighter towards the surface, deeper blue below the horizon.
			p = {"top_color": Color("#3fc6ee"), "horizon_color": Color("#127fb8"), "bottom_color": Color("#0a4f7c"), "horizon_soft": -0.2, "sun_glow": 0.0, "sun_size": 0.0001}
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#b4dcf0")
			e.ambient_light_energy = 0.9
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			e.fog_enabled = true
			e.fog_mode = Environment.FOG_MODE_DEPTH
			e.fog_light_color = Color("#127fb8")
			e.fog_depth_begin = 4.0
			e.fog_depth_end = 52.0
			e.fog_depth_curve = 1.4
			e.fog_density = 1.0
			sun.light_color = Color("#eafbff")
			sun.light_energy = 1.3
			sun.rotation_degrees = Vector3(-70, 15, 0)
		"space":
			p = {"top_color": Color("#05020f"), "horizon_color": Color("#120a33"), "bottom_color": Color("#05020f"), "stars": 1.0, "nebula": 0.9,
				"nebula_a": Color("#7b3fe4"), "nebula_b": Color("#1f6fd1"), "sun_size": 0.02, "sun_glow": 0.6, "sun_color": Color("#fff1d6")}
			e.ambient_light_energy = 0.6
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#8d80d8")
			sun.light_color = Color("#fff1d6")
			sun.light_energy = 1.6
			sun.rotation_degrees = Vector3(-25, 60, 0)
			e.glow_intensity = 0.9
		"sky":
			p = {"top_color": Color("#1f78f5"), "horizon_color": Color("#a8dcff"), "bottom_color": Color("#c4e6ff"), "horizon_soft": -0.2, "clouds": 0.5, "sun_glow": 0.25}
			e.ambient_light_energy = 0.5
			sun.light_color = Color("#fff0d2")
			sun.light_energy = 1.25
			sun.rotation_degrees = Vector3(-45, 30, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#bfe3ff")
			e.fog_density = 0.0025
			e.fog_sky_affect = 0.0
		"volcano":
			# Dusk behind a sleeping volcano: deep violet sky, warm haze at the horizon.
			p = {"top_color": Color("#1d0f33"), "horizon_color": Color("#e0663a"), "bottom_color": Color("#3a1418"), "horizon_soft": -0.38, "clouds": 0.45, "cloud_color": Color("#5a2a3a"), "sun_glow": 0.0, "stars": 0.35}
			e.ambient_light_energy = 0.55
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#c79aa6")
			sun.light_color = Color("#ffd0a6")
			sun.light_energy = 1.25
			sun.rotation_degrees = Vector3(-22, -62, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#7e3a46")
			e.fog_density = 0.0045
			e.fog_sky_affect = 0.0
			e.glow_intensity = 0.8
		"arctic":
			p = {"top_color": Color("#040a24"), "horizon_color": Color("#25588a"), "horizon_soft": -0.2, "bottom_color": Color("#0c1d3d"), "stars": 0.8, "aurora": 1.0, "sun_glow": 0.2, "sun_size": 0.015, "sun_color": Color("#cfe6ff")}
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#a3bbe4")
			e.ambient_light_energy = 0.85
			sun.light_color = Color("#dfe9ff")
			sun.light_energy = 1.05
			sun.rotation_degrees = Vector3(-35, -40, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#1b3a66")
			e.fog_density = 0.015
			e.fog_sky_affect = 0.0
		"shop":
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color("#2a1b5e")
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#a99cff")
			e.ambient_light_energy = 0.7
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			sun.light_color = Color("#fff3e6")
			sun.light_energy = 0.75
			sun.rotation_degrees = Vector3(-55, 25, 0)
		_:
			# lobby / house / path: sunny late morning.
			p = {"top_color": Color("#1f7cff"), "horizon_color": Color("#9fdcff"), "bottom_color": Color("#bfe6ff"), "horizon_soft": -0.3, "clouds": 0.55, "sun_glow": 0.3}
			e.ambient_light_energy = 0.5
			sun.light_color = Color("#fff0d2")
			sun.light_energy = 1.45
			sun.rotation_degrees = Vector3(-50, 35, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#d0ecff")
			e.fog_density = 0.003
			e.fog_sky_affect = 0.0
	if e.background_mode == Environment.BG_SKY:
		sky.sky_material = sky_material(p)
	we.environment = e
	root.add_child(we)
	root.add_child(sun)
	return root
