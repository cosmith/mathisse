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

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise(p); p *= 2.03; a *= 0.5; } return s; }

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.6 + horizon_soft, h));
	col = mix(col, bottom_color, smoothstep(0.0, -0.25, h));
	if (LIGHT0_ENABLED) {
		float sd = distance(d, LIGHT0_DIRECTION);
		col += sun_color * sun_glow * pow(max(0.0, 1.0 - sd * 0.9), 6.0);
		col = mix(col, sun_color * 4.0, smoothstep(sun_size, sun_size * 0.7, sd));
	}
	if (nebula > 0.0) {
		float n = fbm(d * 2.2 + vec3(0.0, 0.0, TIME * 0.003));
		float n2 = fbm(d * 4.0 + vec3(3.1, 1.7, 0.0));
		col += nebula * (nebula_a * smoothstep(0.45, 0.9, n) + nebula_b * smoothstep(0.5, 0.95, n2)) * 0.9;
	}
	if (stars > 0.0) {
		vec3 p = d * 220.0;
		float s = hash(floor(p));
		float tw = 0.6 + 0.4 * sin(TIME * 2.0 + s * 50.0);
		float star = smoothstep(0.985, 1.0, s) * tw;
		vec3 f = fract(p) - 0.5;
		star *= smoothstep(0.5, 0.0, length(f));
		col += vec3(star) * stars * 2.5 * smoothstep(-0.05, 0.15, h);
	}
	if (aurora > 0.0 && h > 0.0) {
		vec2 uv = d.xz / (h + 0.25);
		float band = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float w = sin(uv.x * (1.2 + fi * 0.4) + TIME * (0.15 + fi * 0.05) + fbm(vec3(uv * 0.8, TIME * 0.05 + fi)) * 3.0);
			band += smoothstep(0.35, 0.0, abs(uv.y * 0.5 + 0.6 - w * 0.25 - fi * 0.18)) * (0.6 - fi * 0.15);
		}
		vec3 ac = mix(vec3(0.1, 1.0, 0.6), vec3(0.6, 0.3, 1.0), smoothstep(0.2, 0.7, h));
		col += ac * band * aurora * smoothstep(0.0, 0.3, h) * 1.4;
	}
	if (clouds > 0.0 && h > -0.05) {
		vec2 uv = d.xz / (h + 0.12) * 0.6;
		float c = fbm(vec3(uv + vec2(TIME * 0.006, 0.0), 0.0));
		c = smoothstep(0.5, 0.78, c) * clouds * smoothstep(-0.05, 0.25, h);
		col = mix(col, cloud_color * (1.0 + 0.3 * h), c);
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
	sky.process_mode = Sky.PROCESS_MODE_REALTIME if preset in ["arctic", "space"] else Sky.PROCESS_MODE_AUTOMATIC
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.55
	e.ambient_light_color = Color("#fff4e8")
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.tonemap_exposure = 1.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.set_glow_level(0, 0.0)
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 1.0)
	e.set_glow_level(3, 0.8)
	e.set_glow_level(4, 0.5)
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.2
	e.adjustment_contrast = 1.04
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
			e.ambient_light_color = Color("#3fb4e6")
			e.ambient_light_energy = 0.9
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			e.fog_enabled = true
			e.fog_mode = Environment.FOG_MODE_DEPTH
			e.fog_light_color = Color("#127fb8")
			e.fog_depth_begin = 4.0
			e.fog_depth_end = 52.0
			e.fog_depth_curve = 1.4
			e.fog_density = 1.0
			sun.light_color = Color("#bff3ff")
			sun.light_energy = 1.3
			sun.rotation_degrees = Vector3(-70, 15, 0)
		"space":
			p = {"top_color": Color("#05020f"), "horizon_color": Color("#120a33"), "bottom_color": Color("#05020f"), "stars": 1.0, "nebula": 0.9,
				"nebula_a": Color("#7b3fe4"), "nebula_b": Color("#1f6fd1"), "sun_size": 0.02, "sun_glow": 0.6, "sun_color": Color("#fff1d6")}
			e.ambient_light_energy = 0.6
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#5a4ba8")
			sun.light_color = Color("#fff1d6")
			sun.light_energy = 1.6
			sun.rotation_degrees = Vector3(-25, 60, 0)
			e.glow_intensity = 0.9
		"sky":
			p = {"top_color": Color("#3a8ef0"), "horizon_color": Color("#ffe3c9"), "bottom_color": Color("#bfe0ff"), "horizon_soft": -0.3, "clouds": 0.4, "sun_glow": 0.5, "cloud_color": Color("#fff8f0")}
			e.ambient_light_energy = 0.8
			sun.light_color = Color("#fff4dc")
			sun.light_energy = 1.25
			sun.rotation_degrees = Vector3(-45, 30, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#e8f2ff")
			e.fog_density = 0.005
			e.fog_sky_affect = 0.0
		"volcano":
			# Dusk behind a sleeping volcano: deep violet sky, warm haze at the horizon.
			p = {"top_color": Color("#1d0f33"), "horizon_color": Color("#e0663a"), "bottom_color": Color("#3a1418"), "horizon_soft": -0.38, "clouds": 0.45, "cloud_color": Color("#5a2a3a"), "sun_glow": 0.0, "stars": 0.35}
			e.ambient_light_energy = 0.55
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#a4626a")
			sun.light_color = Color("#ffb37a")
			sun.light_energy = 1.4
			sun.rotation_degrees = Vector3(-22, -62, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#7e3a46")
			e.fog_density = 0.0045
			e.fog_sky_affect = 0.0
			e.glow_intensity = 0.8
		"arctic":
			p = {"top_color": Color("#040a24"), "horizon_color": Color("#25588a"), "horizon_soft": -0.2, "bottom_color": Color("#0c1d3d"), "stars": 0.8, "aurora": 1.0, "sun_glow": 0.2, "sun_size": 0.015, "sun_color": Color("#cfe6ff")}
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("#6f9cd6")
			e.ambient_light_energy = 0.9
			sun.light_color = Color("#b9d6ff")
			sun.light_energy = 1.0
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
			sun.light_energy = 1.2
			sun.rotation_degrees = Vector3(-55, 25, 0)
		_:
			# lobby / house / path: sunny late morning.
			p = {"top_color": Color("#1f7cff"), "horizon_color": Color("#9fdcff"), "bottom_color": Color("#bfe6ff"), "horizon_soft": -0.3, "clouds": 0.45, "sun_glow": 0.45}
			e.ambient_light_energy = 1.0
			sun.light_color = Color("#fff1d9")
			sun.light_energy = 1.5
			sun.rotation_degrees = Vector3(-50, 35, 0)
			e.fog_enabled = true
			e.fog_light_color = Color("#d0ecff")
			e.fog_density = 0.006
			e.fog_sky_affect = 0.0
	if e.background_mode == Environment.BG_SKY:
		sky.sky_material = sky_material(p)
	we.environment = e
	root.add_child(we)
	root.add_child(sun)
	return root
