class_name Bubble3D
extends Node3D
## One thing to pop, with its calculation written on it. Looks different in each world:
## soap bubble (sea), asteroid (space), balloon (sky), fireball (volcano), ice crystal (arctic).

const HUES := [195, 280, 330, 150, 45, 215, 10]

var theme := "sea"
var hue := 195
var radius := 1.0
var _body: Node3D
var _q: Label3D
var _a: Label3D
var _t := 0.0
var _spin := Vector3.ZERO
var _string: MeshInstance3D
var _glows: Array = [] # [mesh, base size]


func _init(th := "sea", h := 195) -> void:
	theme = th
	hue = h
	_t = randf() * 10.0
	_spin = Vector3(randf_range(-0.6, 0.6), randf_range(-0.8, 0.8), randf_range(-0.4, 0.4))
	_body = Node3D.new()
	add_child(_body)
	var col := Color.from_hsv(hue / 360.0, 0.55, 1.0)
	match theme:
		"sea":
			var mi := Gfx.sphere(_body, 1.0, Shaders.material(Shaders.SOAP, {"tint": col}), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 40)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Gfx.sphere(_body, 0.16, Gfx.unshaded(Color(1, 1, 1, 0.85)), Vector3(-0.42, 0.45, 0.72), Vector3(1.0, 0.6, 0.3), Vector3(0, 0, 35), 12)
			Gfx.sphere(_body, 0.07, Gfx.unshaded(Color(1, 1, 1, 0.7)), Vector3(0.5, -0.45, 0.72), Vector3.ONE, Vector3.ZERO, 8)
		"space":
			var rock := Shaders.material(Shaders.ROCK, {"seed": randf() * 50.0, "base": Color.from_hsv(randf_range(0.03, 0.1), 0.25, randf_range(0.45, 0.6)), "crack_glow": 0.6})
			Gfx.sphere(_body, 0.95, rock, Vector3.ZERO, Vector3(1.0, 0.9, 0.95), Vector3.ZERO, 32)
			_glow(3.2, Color(1.0, 0.55, 0.25, 0.25), -0.3)
		"sky":
			var bal := Gfx.mat(col.darkened(0.05), 0.18, 0.0, 0.4)
			bal.clearcoat_enabled = true
			bal.clearcoat = 0.6
			Gfx.sphere(_body, 1.0, bal, Vector3(0, 0.05, 0), Vector3(0.92, 1.05, 0.92), Vector3.ZERO, 40)
			Gfx.cone(_body, 0.12, 0.16, bal, Vector3(0, -1.05, 0), Vector3(180, 0, 0), 12)
			Gfx.sphere(_body, 0.2, Gfx.unshaded(Color(1, 1, 1, 0.55)), Vector3(-0.38, 0.5, 0.7), Vector3(0.7, 1.2, 0.3), Vector3(0, 0, 25), 12)
			_string = Gfx.tube(self, [Vector3(0, -1.1, 0), Vector3(0.1, -1.5, 0), Vector3(-0.1, -1.9, 0), Vector3(0.05, -2.3, 0)], 0.018, Gfx.mat("#ffffff", 0.6), 6, 4)
		"volcano":
			Gfx.sphere(_body, 0.9, Shaders.material(Shaders.FIRE, {"heat": 1.0}), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 32)
			_glow(3.6, Color(1.0, 0.45, 0.1, 0.55), -0.4)
			_glow(2.2, Color(1.0, 0.8, 0.4, 0.35), -0.2)
		"arctic":
			var ice := Shaders.material(Shaders.ICE, {"tint": Color.from_hsv(randf_range(0.5, 0.58), 0.45, 1.0)})
			var crystal := MeshInstance3D.new()
			crystal.mesh = _crystal_mesh()
			crystal.material_override = ice
			_body.add_child(crystal)
			_glow(2.8, Color(0.6, 0.9, 1.0, 0.3), -0.5)
	_q = Gfx.text3d(self, "", 120, Color.WHITE, Color("#16233f"), Vector3(0, 0, 1.05))
	_q.no_depth_test = true
	_q.render_priority = 10
	_q.outline_render_priority = 9
	_a = Gfx.text3d(self, "", 110, Color("#ffe14d"), Color("#16233f"), Vector3(0, -0.45, 1.05))
	_a.no_depth_test = true
	_a.render_priority = 10
	_a.outline_render_priority = 9
	_a.visible = false


func _glow(size: float, c: Color, z: float) -> void:
	_glows.append([Shaders.puff(self, size, c, Vector3(0, 0, z), true), size])


static var _crystal: ArrayMesh
static func _crystal_mesh() -> ArrayMesh:
	if _crystal:
		return _crystal
	# A gem: two pyramids with an 8-sided belt.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	var top := Vector3(0, 1.15, 0)
	var bot := Vector3(0, -1.15, 0)
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n
		ring_a.append(Vector3(cos(a), 0.35, sin(a)) * Vector3(0.9, 1, 0.9))
		var b := a + PI / n
		ring_b.append(Vector3(cos(b) * 0.95, -0.25, sin(b) * 0.95))
	for i in n:
		var j := (i + 1) % n
		for tri in [[top, ring_a[j], ring_a[i]], [ring_a[i], ring_a[j], ring_b[i]], [ring_a[j], ring_b[j], ring_b[i]], [bot, ring_b[i], ring_b[j]]]:
			var nrm: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
			for v in tri:
				st.set_normal(nrm)
				st.add_vertex(v)
	_crystal = st.commit()
	return _crystal


func set_fact(text: String, answer: int, learn: bool) -> void:
	_q.text = text
	_a.text = "= %d" % answer
	_a.visible = learn
	_q.position.y = 0.22 if learn else 0.0
	var long := text.length() > 6
	_q.font_size = 104 if long else 120
	_a.font_size = 96


func set_radius(r: float) -> void:
	radius = r
	_body.scale = Vector3.ONE * r
	# Text size follows the bubble: width of "10 × 10" about 1.6 radius.
	var k := r / 1.0
	_q.pixel_size = 0.0045 * k
	_a.pixel_size = 0.0045 * k
	# In the middle of the bubble (drawn over it): further forward, perspective would push the
	# text off-centre near the sides of the screen.
	_q.position.z = 0.0
	_a.position.z = 0.0
	_a.position.y = -0.38 * r
	if _a.visible:
		_q.position.y = 0.2 * r
	for g in _glows:
		g[0].scale = Vector3.ONE * r * g[1]
		g[0].position.z = -0.4 * r
	if _string:
		_string.scale = Vector3.ONE * r


func _process(delta: float) -> void:
	_t += delta
	match theme:
		"space":
			_body.rotation += _spin * delta * 0.6
		"arctic":
			_body.rotation.y += delta * 0.7
			_body.rotation.x = sin(_t * 0.8) * 0.2
		"sky":
			_body.rotation.z = sin(_t * 1.4) * 0.08
			if _string:
				_string.rotation.z = sin(_t * 1.4 - 0.6) * 0.12
		"sea":
			_body.rotation.y += delta * 0.3
		"volcano":
			_body.rotation.y += delta * 0.8
