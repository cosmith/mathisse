class_name Fx
## One-shot effects: bursts of particles, flashes, shockwaves.

static func particles(parent: Node3D, pos: Vector3, mesh: Mesh, m: Material, amount: int, speed: Vector2, gravity: Vector3, life: float, scale_range: Vector2, spread := 180.0, dir := Vector3.UP) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = m
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	p.scale_amount_min = scale_range.x
	p.scale_amount_max = scale_range.y
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	p.angle_min = 0
	p.angle_max = 360
	p.damping_min = 1.0
	p.damping_max = 3.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.7, 0.8))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(life + 0.2).timeout.connect(p.queue_free)
	return p


static var _sphere: SphereMesh
static var _quad: QuadMesh
static var _box: BoxMesh


static func _meshes() -> void:
	if _sphere:
		return
	_sphere = SphereMesh.new()
	_sphere.radius = 0.5
	_sphere.height = 1.0
	_sphere.radial_segments = 8
	_sphere.rings = 4
	_quad = QuadMesh.new()
	_quad.size = Vector2(1, 1)
	_box = BoxMesh.new()
	_box.size = Vector3(1, 0.15, 0.6)


static func flash(parent: Node3D, pos: Vector3, size: float, color: Color, life := 0.35) -> void:
	var f := Shaders.puff(parent, size * 0.4, color, pos, true, 1.2)
	var tw := f.create_tween().set_parallel(true)
	tw.tween_property(f, "scale", Vector3.ONE * size, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var m := f.material_override as ShaderMaterial
	tw.tween_method(func(a: float): m.set_shader_parameter("color", Color(color, a)), color.a, 0.0, life)
	tw.chain().tween_callback(f.queue_free)


static func ring(parent: Node3D, pos: Vector3, r: float, color: Color, life := 0.45) -> void:
	var t := Gfx.torus(parent, 0.92, 1.0, Gfx.unshaded(color, true), pos, Vector3(90, 0, 0), Vector3.ONE * r * 0.5)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := t.create_tween().set_parallel(true)
	tw.tween_property(t, "scale", Vector3.ONE * r * 2.0, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(t, "transparency", 1.0, life)
	tw.chain().tween_callback(t.queue_free)


## The burst when a bubble is popped, in the style of the world.
static func pop(parent: Node3D, pos: Vector3, theme: String, r: float, hue := 200) -> void:
	_meshes()
	var col := Color.from_hsv(hue / 360.0, 0.55, 1.0)
	var front := pos + Vector3(0, 0, 0.3)
	match theme:
		"sea":
			particles(parent, front, _sphere, Gfx.glass(Color(0.8, 0.95, 1.0), 0.5), 26, Vector2(3, 8) * r, Vector3(0, 2.0, 0), 0.9, Vector2(0.08, 0.25) * r)
			particles(parent, front, _sphere, Gfx.unshaded(Color(1, 1, 1, 0.9)), 14, Vector2(2, 6) * r, Vector3(0, 3.0, 0), 0.7, Vector2(0.04, 0.1) * r)
			ring(parent, front, r, Color(0.7, 0.95, 1.0, 0.8))
			flash(parent, front, r * 3.0, Color(0.8, 0.95, 1.0, 0.6))
		"space":
			var rock := Shaders.material(Shaders.ROCK, {"seed": randf() * 50.0, "crack_glow": 1.0})
			particles(parent, front, _sphere, rock, 16, Vector2(3, 9) * r, Vector3.ZERO, 1.2, Vector2(0.15, 0.4) * r)
			particles(parent, front, _sphere, Gfx.glow(Color(1.0, 0.6, 0.2), 4.0), 24, Vector2(4, 12) * r, Vector3.ZERO, 0.6, Vector2(0.04, 0.09) * r)
			flash(parent, front, r * 5.0, Color(1.0, 0.7, 0.35, 0.9), 0.4)
			flash(parent, front, r * 3.5, Color(0.5, 0.45, 0.6, 0.5), 0.9)
		"sky":
			particles(parent, front, _box, Gfx.mat(col, 0.3), 12, Vector2(3, 7) * r, Vector3(0, -6, 0), 1.0, Vector2(0.15, 0.3) * r)
			var conf := [Color("#ff4d6d"), Color("#ffd23f"), Color("#4cc9f0"), Color("#5be37d"), Color("#c77dff")]
			for c in conf:
				particles(parent, front, _quad, Gfx.unshaded(c), 7, Vector2(3, 9) * r, Vector3(0, -5, 0), 1.4, Vector2(0.08, 0.16) * r)
			flash(parent, front, r * 2.5, Color(1, 1, 1, 0.7), 0.25)
		"volcano":
			particles(parent, front, _sphere, Gfx.glow(Color(1.0, 0.55, 0.1), 5.0), 30, Vector2(3, 10) * r, Vector3(0, 4, 0), 1.0, Vector2(0.05, 0.14) * r)
			flash(parent, front, r * 5.0, Color(1.0, 0.55, 0.15, 1.0), 0.45)
			flash(parent, front + Vector3(0, 0.5, -0.2), r * 4.0, Color(0.25, 0.12, 0.12, 0.6), 1.2)
		"arctic":
			var ice := Shaders.material(Shaders.ICE, {"tint": Color(0.6, 0.9, 1.0)})
			var shard := Bubble3D._crystal_mesh()
			particles(parent, front, shard, ice, 14, Vector2(3, 9) * r, Vector3(0, -8, 0), 1.1, Vector2(0.12, 0.3) * r)
			particles(parent, front, _sphere, Gfx.unshaded(Color(0.9, 1.0, 1.0)), 24, Vector2(2, 7) * r, Vector3(0, -2, 0), 1.0, Vector2(0.03, 0.07) * r)
			flash(parent, front, r * 3.5, Color(0.7, 0.95, 1.0, 0.8), 0.35)
			ring(parent, front, r, Color(0.8, 1.0, 1.0, 0.7))


## A bubble that got away: a soft fizzle.
static func fizzle(parent: Node3D, pos: Vector3, r: float) -> void:
	_meshes()
	particles(parent, pos, _sphere, Gfx.unshaded(Color(1, 1, 1, 0.6)), 10, Vector2(1, 3) * r, Vector3(0, 1, 0), 0.8, Vector2(0.05, 0.12) * r)
	flash(parent, pos, r * 2.5, Color(1, 1, 1, 0.35), 0.5)


## Confetti rain (end of a game, new item, house built).
static func confetti(parent: Node3D, pos: Vector3, spread := 3.0) -> void:
	_meshes()
	var conf := [Color("#ff4d6d"), Color("#ffd23f"), Color("#4cc9f0"), Color("#5be37d"), Color("#c77dff"), Color("#ff8a3d")]
	for c in conf:
		var p := particles(parent, pos, _quad, Gfx.unshaded(c), 14, Vector2(4, 9), Vector3(0, -6, 0), 2.6, Vector2(0.08, 0.15), 50.0, Vector3.UP)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(spread * 0.3, 0.1, spread * 0.2)
