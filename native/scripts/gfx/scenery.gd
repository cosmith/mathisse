class_name Scenery
## Shared scenery pieces: grassy floating islands, trees, flowers, clouds, rocks.

static func rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r


## Floating island: grass top, earthy underside, a few rocks. radius in world units.
static func island(parent: Node3D, radius: float, pos := Vector3.ZERO, seed_v := 1, grass := Color("#7bd85c")) -> Node3D:
	var n := Gfx.node(parent, pos)
	var r := rng(seed_v)
	var top := Gfx.cyl(n, radius, radius * 0.97, 0.3, Gfx.mat(grass, 0.85, 0.0, 0.1), Vector3(0, -0.15, 0), Vector3.ZERO, 48)
	top.name = "Top"
	Gfx.cyl(n, radius * 0.99, radius * 0.99, 0.08, Gfx.mat(grass.darkened(0.12), 0.9, 0.0, 0.0), Vector3(0, -0.33, 0), Vector3.ZERO, 48)
	var dirt := Gfx.mat("#b9764a", 0.95, 0.0, 0.05)
	var dirt2 := Gfx.mat("#93583a", 0.95, 0.0, 0.05)
	Gfx.cone(n, radius * 0.97, radius * 1.3, dirt, Vector3(0, -0.37 - radius * 0.65, 0), Vector3(180, 0, 0), 24)
	for i in 7:
		var a := r.randf() * TAU
		var d := r.randf_range(0.3, 0.8) * radius
		Gfx.sphere(n, r.randf_range(0.25, 0.5) * radius * 0.5, dirt2 if i % 2 else dirt, Vector3(cos(a) * d, -0.5 - r.randf() * radius * 0.4, sin(a) * d), Vector3(1, 0.8, 1), Vector3(0, r.randf() * 360, 0), 12)
	return n


static func tree(parent: Node3D, pos: Vector3, h := 1.6, seed_v := 1, leaf := Color("#4cbb5e")) -> Node3D:
	var r := rng(seed_v)
	var n := Gfx.node(parent, pos, Vector3(0, r.randf() * 360, 0))
	Gfx.cyl(n, 0.07 * h, 0.11 * h, h * 0.55, Gfx.mat("#8a5a3b", 0.9, 0.0, 0.05), Vector3(0, h * 0.27, 0), Vector3.ZERO, 12)
	var lm := Gfx.mat(leaf, 0.75, 0.0, 0.25)
	var lm2 := Gfx.mat(leaf.lightened(0.15), 0.75, 0.0, 0.25)
	Gfx.sphere(n, h * 0.36, lm, Vector3(0, h * 0.72, 0), Vector3.ONE, Vector3.ZERO, 20)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		Gfx.sphere(n, h * r.randf_range(0.2, 0.26), lm2 if i % 2 else lm, Vector3(cos(a) * h * 0.26, h * r.randf_range(0.6, 0.9), sin(a) * h * 0.26), Vector3.ONE, Vector3.ZERO, 16)
	return n


static func pine(parent: Node3D, pos: Vector3, h := 1.6, col := Color("#2f9e6a"), snow := false) -> Node3D:
	var n := Gfx.node(parent, pos)
	Gfx.cyl(n, 0.06 * h, 0.08 * h, h * 0.3, Gfx.mat("#7a4b2c", 0.9), Vector3(0, h * 0.15, 0), Vector3.ZERO, 8)
	for i in 3:
		var k := 1.0 - i * 0.25
		Gfx.cone(n, h * 0.34 * k, h * 0.42 * k, Gfx.mat(col, 0.8, 0.0, 0.2), Vector3(0, h * (0.42 + i * 0.22), 0), Vector3.ZERO, 16)
		if snow:
			Gfx.cone(n, h * 0.18 * k, h * 0.2 * k, Gfx.mat("#ffffff", 0.7, 0.0, 0.3), Vector3(0, h * (0.53 + i * 0.22), 0), Vector3.ZERO, 16)
	return n


static func flower(parent: Node3D, pos: Vector3, col: Color, s := 1.0) -> Node3D:
	var n := Gfx.node(parent, pos, Vector3.ZERO, Vector3.ONE * s)
	Gfx.cyl(n, 0.012, 0.012, 0.2, Gfx.mat("#3f9b4a", 0.8), Vector3(0, 0.1, 0), Vector3.ZERO, 6)
	var pm := Gfx.mat(col, 0.6, 0.0, 0.3)
	for i in 5:
		var a := TAU * i / 5.0
		Gfx.sphere(n, 0.045, pm, Vector3(cos(a) * 0.045, 0.21, sin(a) * 0.045), Vector3(1, 0.4, 1), Vector3.ZERO, 10)
	Gfx.sphere(n, 0.03, Gfx.mat("#ffd23f", 0.5), Vector3(0, 0.225, 0), Vector3.ONE, Vector3.ZERO, 10)
	return n


static func rock(parent: Node3D, pos: Vector3, s := 0.4, col := Color("#9aa3b5"), seed_v := 1) -> MeshInstance3D:
	var r := rng(seed_v)
	return Gfx.sphere(parent, s, Gfx.mat(col, 0.9, 0.0, 0.1), pos, Vector3(1.0, r.randf_range(0.55, 0.8), r.randf_range(0.8, 1.1)), Vector3(r.randf() * 20, r.randf() * 360, 0), 16)


## Puffy cartoon cloud.
static func cloud(parent: Node3D, pos: Vector3, s := 1.0, seed_v := 1, col := Color("#ffffff")) -> Node3D:
	var r := rng(seed_v)
	var n := Gfx.node(parent, pos, Vector3.ZERO, Vector3.ONE * s)
	var m := Gfx.mat(col, 1.0, 0.0, 0.6)
	var count := 5 + r.randi() % 3
	for i in count:
		var x := (i - count / 2.0) * 0.45 + r.randf_range(-0.1, 0.1)
		var rr := r.randf_range(0.35, 0.6) * (1.0 - absf(x) * 0.25)
		Gfx.sphere(n, rr, m, Vector3(x, rr * 0.4, r.randf_range(-0.15, 0.15)), Vector3(1, 0.85, 0.8), Vector3.ZERO, 16)
	Gfx.sphere(n, 0.5, m, Vector3(0, 0.05, 0), Vector3(count * 0.5, 0.45, 0.9), Vector3.ZERO, 16)
	for c in n.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Sunny meadow on a floating island with trees, flowers and clouds: the menus' backdrop.
static func lobby(parent: Node3D, radius := 4.0) -> Node3D:
	var n := Gfx.node(parent)
	n.name = "Lobby"
	island(n, radius, Vector3.ZERO, 3)
	var r := rng(7)
	var cols := [Color("#ff6fa8"), Color("#ffd23f"), Color("#ffffff"), Color("#a78bfa"), Color("#ff8a5b")]
	for i in 40:
		var a := r.randf() * TAU
		var d := r.randf_range(1.2, radius - 0.25)
		flower(n, Vector3(cos(a) * d, 0, sin(a) * d), cols[i % cols.size()], r.randf_range(0.8, 1.3))
	for i in 5:
		var a := PI * 1.1 + i * 0.35 + r.randf() * 0.2
		tree(n, Vector3(cos(a) * (radius - 0.8), 0, sin(a) * (radius - 0.8) - 0.2), r.randf_range(1.5, 2.3), i + 1)
	# Rocks only at the back and on the sides, never in front of the players.
	for i in 3:
		var a := PI * (1.15 + i * 0.35) + r.randf_range(-0.1, 0.1)
		rock(n, Vector3(cos(a) * (radius - 0.6), 0.05, sin(a) * (radius - 0.6)), r.randf_range(0.18, 0.3), Color("#a9b4c4"), i)
	island(n, 1.6, Vector3(-7.5, 1.6, -9.0), 11)
	tree(n, Vector3(-7.5, 1.6, -9.0), 1.8, 4)
	island(n, 1.1, Vector3(7.0, 3.2, -11.0), 12)
	pine(n, Vector3(7.0, 3.2, -11.0), 1.5)
	for i in 6:
		cloud(n, Vector3(r.randf_range(-14, 14), r.randf_range(2.5, 7.0), r.randf_range(-22, -12)), r.randf_range(1.2, 2.4), i + 20)
	return n
