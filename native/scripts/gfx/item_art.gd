class_name ItemArt
## 3D models of the shop items, built from simple shapes. Each one is made in the local space
## of its anchor on the avatar (see Avatar3D): top of the head, eyes, right hand, back, or the
## ground next to the avatar for pets.

static func M(c, r := 0.5, metal := 0.0) -> StandardMaterial3D:
	return Gfx.mat(c, r, metal)


static func G(c, e := 2.0) -> StandardMaterial3D:
	return Gfx.glow(c, e)


static func build(slot: String, id: String, body_color := Color("#ff8fab")) -> Node3D:
	var n := Node3D.new()
	n.name = "%s_%s" % [slot, id]
	match slot:
		"head": _head(n, id, body_color)
		"face": _face(n, id)
		"hand": _hand(n, id)
		"back": _back(n, id)
		"pet": _pet(n, id)
	return n


# ------------------------------------------------------------------ head (origin: top of head)

static func _head(n: Node3D, id: String, body: Color) -> void:
	match id:
		"flower":
			var f := Gfx.node(n, Vector3(0.16, -0.02, 0.1), Vector3(-20, 0, -25))
			for i in 6:
				var a := TAU * i / 6.0
				Gfx.sphere(f, 0.075, M("#ff6fa8", 0.6), Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), Vector3(1, 0.35, 0.7), Vector3(0, -rad_to_deg(a), 0))
			Gfx.sphere(f, 0.05, M("#ffd23f", 0.5), Vector3(0, 0.04, 0))
			Gfx.sphere(f, 0.05, M("#5cc46b", 0.6), Vector3(-0.1, -0.01, 0.06), Vector3(1.4, 0.3, 0.7), Vector3(0, 30, 0))
		"bow":
			var b := Gfx.node(n, Vector3(0.12, -0.02, 0.06), Vector3(0, 0, -20))
			var red := M("#ff4d6d", 0.45)
			Gfx.sphere(b, 0.11, red, Vector3(-0.1, 0, 0), Vector3(1.1, 0.75, 0.45), Vector3(0, 0, 15))
			Gfx.sphere(b, 0.11, red, Vector3(0.1, 0, 0), Vector3(1.1, 0.75, 0.45), Vector3(0, 0, -15))
			Gfx.sphere(b, 0.045, M("#e0234c", 0.45), Vector3.ZERO, Vector3(1, 1, 0.8))
		"cap":
			var blue := M("#2f7fff", 0.6)
			Gfx.sphere(n, 0.36, blue, Vector3(0, -0.12, 0), Vector3(1.02, 0.62, 1.0))
			Gfx.cyl(n, 0.3, 0.3, 0.025, M("#ffd23f", 0.6), Vector3(0, -0.12, 0.26), Vector3(10, 0, 0)).scale = Vector3(0.8, 1, 0.75)
			Gfx.sphere(n, 0.035, M("#ffd23f"), Vector3(0, 0.1, 0))
		"party":
			var hat := Gfx.cone(n, 0.17, 0.42, M("#a35cff", 0.4), Vector3(0.04, 0.16, 0), Vector3(0, 0, -10))
			Gfx.sphere(n, 0.06, M("#ffd23f", 0.5), Vector3(0.075, 0.38, 0))
			for i in 5:
				var y := -0.02 + i * 0.075
				Gfx.sphere(n, 0.022, M(["#ffd23f", "#4cc9f0", "#ff4d6d"][i % 3]), Vector3(0.04 + (0.17 - i * 0.034) * 0.0, y, 0.16 - i * 0.03))
			hat.name = "Hat"
		"beanie":
			var c := M("#ff7043", 0.95)
			Gfx.sphere(n, 0.38, c, Vector3(0, -0.13, -0.01), Vector3(1.0, 0.7, 1.0))
			Gfx.torus(n, 0.3, 0.42, M("#ffe0b2", 0.95), Vector3(0, -0.18, 0), Vector3(0, 0, 0), Vector3(1, 1.4, 1))
			Gfx.sphere(n, 0.1, M("#fff3e0", 1.0), Vector3(0, 0.15, 0))
		"headphones":
			var dark := M("#333a4d", 0.35, 0.2)
			Gfx.tube(n, [Vector3(-0.47, -0.3, 0), Vector3(-0.38, -0.05, 0), Vector3(0, 0.07, 0), Vector3(0.38, -0.05, 0), Vector3(0.47, -0.3, 0)], 0.035, dark)
			for s in [-1, 1]:
				Gfx.cyl(n, 0.12, 0.12, 0.1, M("#ff4d6d", 0.4), Vector3(0.48 * s, -0.34, 0), Vector3(0, 0, 90))
				Gfx.cyl(n, 0.08, 0.08, 0.11, dark, Vector3(0.49 * s, -0.34, 0), Vector3(0, 0, 90))
		"hat":
			var black := M("#20232e", 0.35)
			Gfx.cyl(n, 0.36, 0.36, 0.03, black, Vector3(0, -0.06, 0))
			Gfx.cyl(n, 0.22, 0.2, 0.4, black, Vector3(0, 0.15, 0))
			Gfx.cyl(n, 0.205, 0.205, 0.07, M("#e63946", 0.5), Vector3(0, 0.0, 0))
		"pirate":
			var black := M("#1f2130", 0.6)
			var hat := Gfx.node(n, Vector3(0, -0.02, 0))
			Gfx.sphere(hat, 0.3, black, Vector3(0, 0.0, 0), Vector3(1.0, 0.65, 0.9))
			var brim := PackedVector2Array([Vector2(-0.5, 0), Vector2(-0.25, 0.2), Vector2(0, 0.12), Vector2(0.25, 0.2), Vector2(0.5, 0), Vector2(0.3, -0.05), Vector2(-0.3, -0.05)])
			Gfx.slab(hat, Gfx.smooth_pts(Array(brim), 4), 0.04, black, Vector3(0, 0.02, 0.12), Vector3(-8, 0, 0))
			Gfx.sphere(hat, 0.07, M("#fff", 0.5), Vector3(0, 0.1, 0.17), Vector3(1, 1, 0.3))
			Gfx.sphere(hat, 0.02, black, Vector3(-0.025, 0.11, 0.19))
			Gfx.sphere(hat, 0.02, black, Vector3(0.025, 0.11, 0.19))
			Gfx.cyl(hat, 0.3, 0.31, 0.02, M("#ffc233", 0.3, 0.8), Vector3(0, -0.06, 0)).scale = Vector3(1, 1, 0.92)
		"viking":
			var steel := M("#9aa6b8", 0.3, 0.8)
			Gfx.sphere(n, 0.37, steel, Vector3(0, -0.13, 0), Vector3(1.0, 0.68, 1.0))
			Gfx.torus(n, 0.33, 0.39, M("#8d6e63", 0.6), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
			for s in [-1, 1]:
				Gfx.tube(n, [Vector3(0.3 * s, -0.04, 0), Vector3(0.48 * s, 0.06, 0), Vector3(0.55 * s, 0.25, 0), Vector3(0.5 * s, 0.4, 0)], [0.07, 0.06, 0.04, 0.01], M("#fff4e0", 0.4))
		"wizard":
			var blue := M("#3a3aa8", 0.6)
			Gfx.cyl(n, 0.38, 0.38, 0.03, blue, Vector3(0, -0.07, 0))
			Gfx.tube(n, [Vector3(0, -0.05, 0), Vector3(0, 0.2, 0), Vector3(0.05, 0.42, -0.03), Vector3(0.18, 0.55, -0.1)], [0.25, 0.17, 0.08, 0.01], blue)
			for i in 4:
				var a := i * 1.7
				Gfx.slab(n, Gfx.star_pts(0.045), 0.015, G("#ffd23f", 1.5), Vector3(cos(a) * 0.17, 0.05 + i * 0.07, sin(a) * 0.17 + 0.05), Vector3(0, rad_to_deg(-a) + 90, 0))
		"knight":
			var steel := M("#b8c2d1", 0.25, 0.9)
			Gfx.sphere(n, 0.42, steel, Vector3(0, -0.22, 0), Vector3(1.0, 0.95, 1.0))
			Gfx.box(n, Vector3(0.5, 0.035, 0.1), M("#20232e", 0.6), Vector3(0, -0.3, 0.37))
			Gfx.box(n, Vector3(0.04, 0.2, 0.06), steel, Vector3(0, -0.3, 0.41))
			Gfx.tube(n, [Vector3(0, 0.2, -0.05), Vector3(0, 0.33, -0.15), Vector3(0, 0.3, -0.35), Vector3(0, 0.15, -0.45)], [0.06, 0.07, 0.06, 0.03], M("#e63946", 0.8))
		"unicorn":
			var horn := Gfx.node(n, Vector3(0, -0.04, 0.12), Vector3(20, 0, 0))
			var pts := []
			var radii := []
			for i in 9:
				pts.append(Vector3(0, i * 0.05, 0))
				radii.append(0.07 * (1.0 - i / 8.5))
			Gfx.tube(horn, pts, radii, M("#fff2a8", 0.25, 0.2))
			Gfx.tube(horn, [Vector3(0.06, 0.02, 0), Vector3(0, 0.08, 0.06), Vector3(-0.05, 0.14, 0), Vector3(0, 0.2, -0.04), Vector3(0.03, 0.26, 0)], 0.012, M("#ffb3d9", 0.3))
			Gfx.sphere(n, 0.06, M("#ff9ad5"), Vector3(-0.15, -0.06, 0.08))
			Gfx.sphere(n, 0.06, M("#a3d8ff"), Vector3(0.15, -0.06, 0.08))
		"astronaut":
			var visor := Gfx.glass("#7fd4ff", 0.3)
			Gfx.sphere(n, 0.62, visor, Vector3(0, -0.42, 0.0))
			Gfx.torus(n, 0.5, 0.6, M("#eef2f7", 0.4), Vector3(0, -0.95, 0), Vector3.ZERO, Vector3(1, 1.3, 1))
			Gfx.cyl(n, 0.015, 0.015, 0.2, M("#c0c8d4", 0.3, 0.8), Vector3(0.3, 0.2, -0.1))
			Gfx.sphere(n, 0.035, G("#ff4d6d", 3.0), Vector3(0.3, 0.31, -0.1))
		"crown":
			_crown(n, M("#ffc233", 0.25, 1.0), ["#e63946", "#4cc9f0", "#5be37d"])
		"diamond":
			_crown(n, M("#e8eef8", 0.15, 1.0), ["#7fd4ff", "#c77dff", "#7fd4ff"], true)
		_:
			pass


static func _crown(n: Node3D, metal: Material, gems: Array, diamond := false) -> void:
	var c := Gfx.node(n, Vector3(0, -0.04, 0))
	Gfx.cyl(c, 0.24, 0.22, 0.1, metal, Vector3(0, 0, 0), Vector3.ZERO, 40)
	for i in 8:
		var a := TAU * i / 8.0
		Gfx.cone(c, 0.06, 0.16, metal, Vector3(cos(a) * 0.22, 0.12, sin(a) * 0.22), Vector3(0, 0, 0), 12)
		Gfx.sphere(c, 0.025, metal, Vector3(cos(a) * 0.22, 0.21, sin(a) * 0.22))
	for i in 3:
		var a := PI / 2 + (i - 1) * 0.7
		var gem := Gfx.glass(gems[i], 0.85) if diamond else Gfx.mat(gems[i], 0.1, 0.3)
		Gfx.sphere(c, 0.045, gem, Vector3(cos(a) * 0.235, 0.0, sin(a) * 0.235), Vector3(1, 1, 0.5), Vector3(0, -rad_to_deg(a) + 90, 0), 12)
	if diamond:
		Gfx.sphere(c, 0.07, Gfx.glass("#ffffff", 0.7), Vector3(0, 0.27, 0.2), Vector3(1, 1.3, 1), Vector3(0, 45, 0), 6)


# ------------------------------------------------------------------ face (origin: between the eyes, on the surface)

static func _face(n: Node3D, id: String) -> void:
	match id:
		"clown":
			Gfx.sphere(n, 0.075, M("#ff2b4e", 0.25), Vector3(0, -0.1, 0.06))
		"glasses":
			_glasses(n, M("#2a2f45", 0.3), null)
		"sunglasses":
			_glasses(n, M("#111", 0.2), Gfx.mat(Color("#1b1f33"), 0.05, 0.6))
		"hearts":
			var red := M("#ff3d7f", 0.3)
			for s in [-1, 1]:
				Gfx.slab(n, Gfx.heart_pts(0.12), 0.03, red, Vector3(0.14 * s, 0.0, 0.05), Vector3.ZERO)
				Gfx.slab(n, Gfx.heart_pts(0.08), 0.035, Gfx.glass("#ff9ac1", 0.6), Vector3(0.14 * s, 0.0, 0.055))
			Gfx.box(n, Vector3(0.08, 0.025, 0.02), red, Vector3(0, 0.03, 0.06))
		"mustache":
			var brown := M("#5a3a22", 0.8)
			for s in [-1, 1]:
				Gfx.tube(n, [Vector3(0.0, -0.13, 0.08), Vector3(0.08 * s, -0.15, 0.07), Vector3(0.15 * s, -0.12, 0.05), Vector3(0.19 * s, -0.08, 0.03)], [0.035, 0.04, 0.03, 0.012], brown)
		"eyepatch":
			var black := M("#1a1a22", 0.6)
			Gfx.sphere(n, 0.11, black, Vector3(0.14, 0.0, 0.03), Vector3(1, 1, 0.35))
			Gfx.tube(n, [Vector3(-0.4, 0.2, -0.15), Vector3(-0.2, 0.15, 0.02), Vector3(0.14, 0.04, 0.05), Vector3(0.38, -0.1, -0.15)], 0.012, black)
		"beard":
			var white := M("#f4f4f8", 0.95)
			var b := Gfx.node(n, Vector3(0, -0.24, 0.0))
			Gfx.sphere(b, 0.26, white, Vector3(0, -0.05, 0.0), Vector3(1.1, 0.8, 0.5))
			Gfx.sphere(b, 0.16, white, Vector3(0, -0.22, 0.02), Vector3(1.0, 1.2, 0.55))
			Gfx.sphere(b, 0.08, white, Vector3(0, -0.36, 0.04), Vector3(1, 1.2, 0.6))
			for s in [-1, 1]:
				Gfx.tube(n, [Vector3(0.0, -0.13, 0.08), Vector3(0.1 * s, -0.16, 0.07), Vector3(0.2 * s, -0.1, 0.03)], [0.04, 0.045, 0.015], white)
		"mask":
			var red := M("#e63946", 0.4)
			var pts := Gfx.smooth_pts([Vector2(-0.3, 0.02), Vector2(-0.2, 0.1), Vector2(0, 0.05), Vector2(0.2, 0.1), Vector2(0.3, 0.02), Vector2(0.2, -0.09), Vector2(0, -0.05), Vector2(-0.2, -0.09)], 5)
			Gfx.slab(n, pts, 0.03, red, Vector3(0, 0, 0.03))
			for s in [-1, 1]:
				Gfx.sphere(n, 0.055, M("#fff", 0.3), Vector3(0.14 * s, 0.0, 0.05), Vector3(1.2, 0.8, 0.3))
				Gfx.tube(n, [Vector3(0.3 * s, 0.02, 0.0), Vector3(0.45 * s, 0.0, -0.15), Vector3(0.5 * s, -0.12, -0.2)], 0.02, red)
		"diving":
			var yellow := M("#ffc233", 0.4)
			Gfx.torus(n, 0.17, 0.22, yellow, Vector3(0, 0.0, 0.04), Vector3(90, 0, 0), Vector3(1.6, 1, 1))
			Gfx.sphere(n, 0.2, Gfx.glass("#a8e6ff", 0.35), Vector3(0, 0, 0.03), Vector3(1.55, 0.95, 0.25))
			Gfx.tube(n, [Vector3(0.3, -0.05, 0.0), Vector3(0.38, 0.1, 0.0), Vector3(0.36, 0.4, -0.05), Vector3(0.34, 0.5, -0.05)], 0.035, M("#ff7043", 0.4))
			Gfx.torus(n, 0.3, 0.33, M("#1f2130", 0.6), Vector3(0, 0.0, -0.2), Vector3(0, 0, 0), Vector3(1.3, 1, 1.4))
		"visor":
			var v := Gfx.node(n, Vector3(0, 0.0, 0.03))
			var pts := Gfx.smooth_pts([Vector2(-0.38, 0.04), Vector2(0, 0.1), Vector2(0.38, 0.04), Vector2(0.36, -0.06), Vector2(0, -0.08), Vector2(-0.36, -0.06)], 5)
			Gfx.slab(v, pts, 0.05, G("#ff2bd6", 2.5), Vector3.ZERO)
			Gfx.box(v, Vector3(0.7, 0.02, 0.06), G("#ffffff", 3.0), Vector3(0, 0.0, 0.01))
			Gfx.tube(v, [Vector3(-0.37, 0, -0.02), Vector3(-0.48, 0, -0.2), Vector3(-0.45, 0, -0.4)], 0.025, M("#20232e", 0.4))
			Gfx.tube(v, [Vector3(0.37, 0, -0.02), Vector3(0.48, 0, -0.2), Vector3(0.45, 0, -0.4)], 0.025, M("#20232e", 0.4))


static func _glasses(n: Node3D, frame: Material, lens) -> void:
	for s in [-1, 1]:
		Gfx.torus(n, 0.095, 0.12, frame, Vector3(0.14 * s, 0.0, 0.05), Vector3(90, 0, 0))
		if lens:
			Gfx.cyl(n, 0.1, 0.1, 0.01, lens, Vector3(0.14 * s, 0.0, 0.05), Vector3(90, 0, 0))
		Gfx.tube(n, [Vector3(0.25 * s, 0.02, 0.03), Vector3(0.38 * s, 0.03, -0.1), Vector3(0.42 * s, 0.0, -0.25)], 0.014, frame)
	Gfx.tube(n, [Vector3(-0.03, 0.01, 0.06), Vector3(0, 0.03, 0.07), Vector3(0.03, 0.01, 0.06)], 0.014, frame)


# ------------------------------------------------------------------ hand (origin: the closed hand; items point up)

static func _hand(n: Node3D, id: String) -> void:
	match id:
		"lollipop":
			Gfx.cyl(n, 0.015, 0.015, 0.4, M("#ffffff", 0.4), Vector3(0, 0.15, 0))
			var c := Gfx.node(n, Vector3(0, 0.42, 0), Vector3(90, 0, 0))
			Gfx.cyl(c, 0.14, 0.14, 0.05, M("#ff4d8d", 0.2), Vector3.ZERO)
			var sw := []
			for i in 30:
				var a := i * 0.45
				sw.append(Vector3(cos(a) * i * 0.0045, 0.03, sin(a) * i * 0.0045))
			Gfx.tube(c, sw, 0.012, M("#ffffff", 0.2), 8, 2)
		"balloon":
			Gfx.tube(n, [Vector3(0, -0.02, 0), Vector3(0.03, 0.3, 0), Vector3(-0.03, 0.6, 0), Vector3(0, 0.85, 0)], 0.006, M("#ffffff", 0.6), 6)
			Gfx.sphere(n, 0.23, M("#ff3d5a", 0.15), Vector3(0, 1.1, 0), Vector3(0.9, 1.05, 0.9))
			Gfx.cone(n, 0.04, 0.05, M("#e02a47", 0.2), Vector3(0, 0.86, 0), Vector3(0, 0, 0))
			Gfx.sphere(n, 0.05, Gfx.unshaded(Color(1, 1, 1, 0.6)), Vector3(-0.08, 1.2, 0.16), Vector3(0.6, 1, 0.3))
		"icecream":
			var cone := Gfx.cone(n, 0.11, 0.3, M("#e3a45c", 0.8), Vector3(0, 0.15, 0), Vector3(180, 0, 0), 16)
			cone.name = "Cone"
			Gfx.sphere(n, 0.13, M("#ffb3c7", 0.7), Vector3(0, 0.33, 0))
			Gfx.sphere(n, 0.11, M("#fff1c9", 0.7), Vector3(0, 0.48, 0))
			Gfx.sphere(n, 0.04, M("#e63946", 0.2), Vector3(0, 0.6, 0))
		"woodsword":
			_sword(n, M("#c48a4a", 0.8), M("#8d5a2b", 0.8), M("#6b4423", 0.8), 0.75)
		"fishing":
			Gfx.tube(n, [Vector3(0, -0.1, 0), Vector3(0.05, 0.4, 0), Vector3(0.2, 0.85, 0)], [0.025, 0.018, 0.008], M("#6b4423", 0.6))
			Gfx.cyl(n, 0.05, 0.05, 0.05, M("#9aa6b8", 0.3, 0.8), Vector3(0.04, 0.05, 0.04), Vector3(90, 0, 0))
			Gfx.tube(n, [Vector3(0.2, 0.85, 0), Vector3(0.3, 0.7, 0), Vector3(0.33, 0.3, 0)], 0.004, Gfx.unshaded("#ffffff"), 4)
			Gfx.sphere(n, 0.04, M("#ff3d5a", 0.3), Vector3(0.33, 0.28, 0))
			Gfx.sphere(n, 0.04, M("#ffffff", 0.3), Vector3(0.33, 0.24, 0), Vector3(1, 0.6, 1))
		"shield":
			var s := Gfx.node(n, Vector3(0.05, 0.1, 0.12), Vector3(0, -20, 0))
			var pts := Gfx.smooth_pts([Vector2(-0.22, 0.2), Vector2(0, 0.25), Vector2(0.22, 0.2), Vector2(0.2, -0.05), Vector2(0, -0.3), Vector2(-0.2, -0.05)], 6)
			Gfx.slab(s, pts, 0.06, M("#c0c8d4", 0.3, 0.9), Vector3.ZERO)
			Gfx.slab(s, Gfx.smooth_pts([Vector2(-0.17, 0.16), Vector2(0, 0.2), Vector2(0.17, 0.16), Vector2(0.15, -0.04), Vector2(0, -0.23), Vector2(-0.15, -0.04)], 6), 0.07, M("#2f6fe0", 0.5), Vector3(0, 0, 0.005))
			Gfx.slab(s, Gfx.star_pts(0.08), 0.08, M("#ffc233", 0.3, 0.8), Vector3(0, 0, 0.01))
		"wand":
			Gfx.cyl(n, 0.018, 0.022, 0.5, M("#3b2a5a", 0.3), Vector3(0, 0.2, 0))
			Gfx.slab(n, Gfx.star_pts(0.1), 0.04, G("#ffd23f", 2.5), Vector3(0, 0.5, 0))
			Gfx.sphere(n, 0.15, Gfx.unshaded(Color(1, 0.9, 0.4, 0.18), true), Vector3(0, 0.5, 0))
		"guitar":
			var g := Gfx.node(n, Vector3(0.05, 0.05, 0.15), Vector3(0, -10, -30))
			Gfx.sphere(g, 0.17, M("#e86a33", 0.4), Vector3(0, -0.05, 0), Vector3(1, 1, 0.35))
			Gfx.sphere(g, 0.13, M("#e86a33", 0.4), Vector3(0, 0.15, 0), Vector3(1, 1, 0.35))
			Gfx.cyl(g, 0.05, 0.05, 0.02, M("#2a1a12", 0.8), Vector3(0, 0.05, 0.06), Vector3(90, 0, 0))
			Gfx.box(g, Vector3(0.06, 0.45, 0.04), M("#6b4423", 0.6), Vector3(0, 0.45, 0))
			Gfx.box(g, Vector3(0.09, 0.1, 0.05), M("#2a1a12", 0.6), Vector3(0, 0.7, 0))
		"trident":
			var gold := M("#ffc233", 0.25, 1.0)
			Gfx.cyl(n, 0.02, 0.02, 0.9, gold, Vector3(0, 0.25, 0))
			Gfx.tube(n, [Vector3(-0.13, 0.85, 0), Vector3(-0.12, 0.7, 0), Vector3(0, 0.68, 0), Vector3(0.12, 0.7, 0), Vector3(0.13, 0.85, 0)], 0.02, gold)
			for x in [-0.13, 0.0, 0.13]:
				Gfx.cone(n, 0.035, 0.12, gold, Vector3(x, 0.92 if x != 0.0 else 0.95, 0), Vector3.ZERO, 12)
		"sword":
			_sword(n, M("#dfe6f0", 0.15, 1.0), M("#ffc233", 0.3, 1.0), M("#3b2a5a", 0.6), 0.9)
		"laser":
			Gfx.cyl(n, 0.035, 0.035, 0.22, M("#3a3f52", 0.3, 0.8), Vector3(0, 0.0, 0))
			Gfx.cyl(n, 0.04, 0.04, 0.03, M("#c0c8d4", 0.3, 0.9), Vector3(0, 0.1, 0))
			Gfx.capsule(n, 0.03, 0.9, G("#5cf2ff", 4.0), Vector3(0, 0.56, 0))
			Gfx.capsule(n, 0.06, 0.95, Gfx.unshaded(Color(0.3, 0.9, 1, 0.25), true), Vector3(0, 0.56, 0))
		"firesword":
			_sword(n, G("#ff7a1a", 2.5), M("#3a1f1f", 0.5, 0.6), M("#1f1f2a", 0.6), 0.9)
			Gfx.capsule(n, 0.09, 0.85, Gfx.unshaded(Color(1, 0.5, 0.1, 0.22), true), Vector3(0, 0.6, 0))
		"crystal":
			_sword(n, Gfx.glass("#8fe8ff", 0.65), M("#c77dff", 0.2, 0.6), M("#e8eef8", 0.3, 0.8), 0.95)


static func _sword(n: Node3D, blade: Material, guard: Material, grip: Material, length: float) -> void:
	Gfx.cyl(n, 0.025, 0.025, 0.18, grip, Vector3(0, 0.0, 0))
	Gfx.sphere(n, 0.04, guard, Vector3(0, -0.1, 0))
	Gfx.box(n, Vector3(0.26, 0.04, 0.06), guard, Vector3(0, 0.1, 0))
	var pts := PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.045, length - 0.12), Vector2(0, length), Vector2(-0.045, length - 0.12)])
	Gfx.slab(n, pts, 0.03, blade, Vector3(0, 0.12, 0))


# ------------------------------------------------------------------ back (origin: middle of the back; +z points out of the back)

static func _wing(parent: Node3D, outline: Array, mat: Material, side: int, pos: Vector3, tilt := 15.0) -> MeshInstance3D:
	var pts := Gfx.smooth_pts(outline, 6)
	if side < 0:
		for i in pts.size():
			pts[i].x = -pts[i].x
		pts.reverse()
	var w := Gfx.slab(parent, pts, 0.03, mat, pos, Vector3(0, -tilt * side, 0))
	w.name = "WingL" if side < 0 else "WingR"
	return w


static func _back(n: Node3D, id: String) -> void:
	match id:
		"backpack":
			Gfx.rbox(n, Vector3(0.5, 0.55, 0.25), M("#3f8cff", 0.7), Vector3(0, 0, -0.08))
			Gfx.rbox(n, Vector3(0.36, 0.22, 0.12), M("#2f6fe0", 0.7), Vector3(0, -0.1, -0.21))
			for s in [-1, 1]:
				Gfx.tube(n, [Vector3(0.17 * s, 0.25, 0.02), Vector3(0.22 * s, 0.32, 0.25), Vector3(0.25 * s, 0.1, 0.5), Vector3(0.22 * s, -0.15, 0.48)], 0.03, M("#2f6fe0", 0.7))
		"cape":
			var red := M("#e63946", 0.7)
			var pts := Gfx.smooth_pts([Vector2(-0.25, 0.25), Vector2(0.25, 0.25), Vector2(0.42, -0.5), Vector2(0.15, -0.55), Vector2(-0.15, -0.55), Vector2(-0.42, -0.5)], 5)
			var c := Gfx.slab(n, pts, 0.03, red, Vector3(0, -0.05, -0.08), Vector3(12, 0, 0))
			c.name = "Cape"
			Gfx.slab(n, Gfx.star_pts(0.1), 0.04, M("#ffc233", 0.3, 0.8), Vector3(0, -0.1, -0.14), Vector3(12, 180, 0))
		"butterfly":
			var m := M("#ff7ad9", 0.35)
			var m2 := M("#7a5cff", 0.35)
			for s in [-1, 1]:
				_wing(n, [Vector2(0.05, 0.05), Vector2(0.3, 0.4), Vector2(0.55, 0.35), Vector2(0.5, 0.05), Vector2(0.15, -0.02)], m, s, Vector3(0, 0.05, -0.05))
				_wing(n, [Vector2(0.05, -0.02), Vector2(0.35, -0.1), Vector2(0.38, -0.35), Vector2(0.15, -0.3)], m2, s, Vector3(0, 0.05, -0.06))
		"angel":
			var m := M("#ffffff", 0.8)
			for s in [-1, 1]:
				var w := _wing(n, [Vector2(0.05, 0.05), Vector2(0.35, 0.45), Vector2(0.75, 0.55), Vector2(0.65, 0.2), Vector2(0.6, -0.05), Vector2(0.4, -0.2), Vector2(0.15, -0.1)], m, s, Vector3(0, 0.05, -0.05), 25)
				w.name = "Wing%d" % s
		"jetpack":
			var steel := M("#c0c8d4", 0.3, 0.8)
			for s in [-1, 1]:
				Gfx.capsule(n, 0.12, 0.5, steel, Vector3(0.14 * s, 0.0, -0.12))
				Gfx.cone(n, 0.08, 0.1, M("#3a3f52", 0.4, 0.6), Vector3(0.14 * s, -0.3, -0.12), Vector3(180, 0, 0))
				var flame := Gfx.cone(n, 0.07, 0.25, G("#ff9a2e", 3.0), Vector3(0.14 * s, -0.45, -0.12), Vector3(180, 0, 0), 12)
				flame.name = "Flame%d" % s
			Gfx.box(n, Vector3(0.2, 0.3, 0.1), M("#e63946", 0.5), Vector3(0, 0.02, -0.1))
		"dragonwings":
			var m := M("#38b26b", 0.55)
			for s in [-1, 1]:
				_wing(n, [Vector2(0.05, 0.1), Vector2(0.3, 0.45), Vector2(0.7, 0.6), Vector2(0.62, 0.3), Vector2(0.7, 0.1), Vector2(0.5, 0.05), Vector2(0.55, -0.15), Vector2(0.3, -0.1)], m, s, Vector3(0, 0.05, -0.05), 25)
		"phoenix":
			var m := G("#ff7a1a", 1.6)
			var m2 := G("#ffd23f", 2.2)
			for s in [-1, 1]:
				_wing(n, [Vector2(0.05, 0.1), Vector2(0.35, 0.5), Vector2(0.8, 0.65), Vector2(0.7, 0.35), Vector2(0.75, 0.15), Vector2(0.5, 0.05), Vector2(0.55, -0.2), Vector2(0.25, -0.1)], m, s, Vector3(0, 0.05, -0.05), 25)
				_wing(n, [Vector2(0.08, 0.08), Vector2(0.3, 0.3), Vector2(0.55, 0.35), Vector2(0.4, 0.05)], m2, s, Vector3(0, 0.05, -0.02), 25)


# ------------------------------------------------------------------ pets (origin: on the ground)

static func _pet(n: Node3D, id: String) -> void:
	var p := Gfx.node(n)
	p.name = "Pet"
	match id:
		"chick":
			var y := M("#ffd23f", 0.6)
			Gfx.sphere(p, 0.16, y, Vector3(0, 0.16, 0))
			Gfx.sphere(p, 0.11, y, Vector3(0, 0.34, 0.03))
			Gfx.cone(p, 0.035, 0.07, M("#ff8a1f", 0.4), Vector3(0, 0.33, 0.15), Vector3(90, 0, 0), 12)
			_eyes(p, 0.045, 0.37, 0.12, 0.018)
			Gfx.sphere(p, 0.05, y, Vector3(0.15, 0.2, 0), Vector3(0.5, 1, 1.4))
			Gfx.sphere(p, 0.05, y, Vector3(-0.15, 0.2, 0), Vector3(0.5, 1, 1.4))
		"bunny":
			var w := M("#f4f1ee", 0.7)
			Gfx.sphere(p, 0.17, w, Vector3(0, 0.17, 0), Vector3(1, 0.95, 1.1))
			Gfx.sphere(p, 0.13, w, Vector3(0, 0.36, 0.06))
			for s in [-1, 1]:
				Gfx.capsule(p, 0.04, 0.24, w, Vector3(0.05 * s, 0.55, 0.03), Vector3(0, 0, -10 * s))
				Gfx.capsule(p, 0.022, 0.16, M("#ffb3c7", 0.7), Vector3(0.05 * s, 0.55, 0.06), Vector3(0, 0, -10 * s))
			_eyes(p, 0.05, 0.38, 0.16, 0.02)
			Gfx.sphere(p, 0.02, M("#ff7aa2", 0.4), Vector3(0, 0.34, 0.19))
			Gfx.sphere(p, 0.06, w, Vector3(0, 0.12, -0.18))
		"cat":
			_cat(p, Color("#ff9f43"))
		"dog":
			var b := M("#c68a4e", 0.7)
			Gfx.sphere(p, 0.17, b, Vector3(0, 0.17, 0), Vector3(1, 0.9, 1.2))
			Gfx.sphere(p, 0.14, b, Vector3(0, 0.38, 0.08))
			Gfx.sphere(p, 0.07, M("#f2d2a9", 0.7), Vector3(0, 0.34, 0.2), Vector3(1, 0.8, 1))
			Gfx.sphere(p, 0.03, M("#222", 0.3), Vector3(0, 0.37, 0.27))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.07, M("#7a4b28", 0.8), Vector3(0.13 * s, 0.4, 0.05), Vector3(0.5, 1.2, 0.8), Vector3(0, 0, 25 * s))
			_eyes(p, 0.05, 0.42, 0.19, 0.02)
			Gfx.tube(p, [Vector3(0, 0.2, -0.18), Vector3(0, 0.3, -0.25), Vector3(0, 0.38, -0.22)], 0.025, b)
		"owl":
			var br := M("#8d6e63", 0.7)
			Gfx.sphere(p, 0.2, br, Vector3(0, 0.22, 0), Vector3(1, 1.2, 0.95))
			Gfx.sphere(p, 0.14, M("#d7ccc8", 0.8), Vector3(0, 0.17, 0.08), Vector3(1, 1.1, 0.7))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.07, M("#fff", 0.3), Vector3(0.08 * s, 0.33, 0.15))
				Gfx.sphere(p, 0.04, M("#222", 0.2), Vector3(0.08 * s, 0.33, 0.2))
				Gfx.cone(p, 0.04, 0.1, br, Vector3(0.12 * s, 0.48, 0.0), Vector3(0, 0, -20 * s), 8)
			Gfx.cone(p, 0.025, 0.06, M("#ffb300", 0.4), Vector3(0, 0.28, 0.2), Vector3(-100, 0, 0), 8)
		"robot":
			var steel := M("#b8c2d1", 0.3, 0.8)
			Gfx.rbox(p, Vector3(0.3, 0.26, 0.26), steel, Vector3(0, 0.18, 0))
			Gfx.rbox(p, Vector3(0.28, 0.2, 0.24), steel, Vector3(0, 0.43, 0))
			Gfx.rbox(p, Vector3(0.22, 0.1, 0.02), Gfx.mat("#1b2235", 0.1, 0.3), Vector3(0, 0.44, 0.12))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.025, G("#5cf2ff", 3.0), Vector3(0.05 * s, 0.44, 0.135))
			Gfx.cyl(p, 0.01, 0.01, 0.12, steel, Vector3(0, 0.58, 0))
			Gfx.sphere(p, 0.03, G("#ff4d6d", 3.0), Vector3(0, 0.65, 0))
			Gfx.sphere(p, 0.04, G("#5be37d", 2.0), Vector3(0, 0.2, 0.13))
		"unicornpet":
			var w := M("#ffffff", 0.6)
			Gfx.sphere(p, 0.17, w, Vector3(0, 0.25, 0), Vector3(1, 0.85, 1.3))
			for x in [-0.08, 0.08]:
				for z in [-0.12, 0.12]:
					Gfx.cyl(p, 0.035, 0.035, 0.18, w, Vector3(x, 0.09, z))
			Gfx.sphere(p, 0.12, w, Vector3(0, 0.45, 0.17), Vector3(0.9, 1, 1.1))
			Gfx.cone(p, 0.03, 0.15, M("#ffd23f", 0.3, 0.4), Vector3(0, 0.6, 0.22), Vector3(20, 0, 0), 12)
			for i in 4:
				Gfx.sphere(p, 0.05, M(["#ff9ad5", "#a3d8ff", "#c7a8ff", "#a8ffcf"][i], 0.6), Vector3(0, 0.5 - i * 0.07, 0.07 - i * 0.06))
			_eyes(p, 0.05, 0.47, 0.27, 0.02)
			Gfx.tube(p, [Vector3(0, 0.3, -0.2), Vector3(0, 0.22, -0.3), Vector3(0, 0.12, -0.3)], [0.05, 0.04, 0.02], M("#c7a8ff", 0.6))
		"dragon":
			var g := M("#4bc27a", 0.5)
			Gfx.sphere(p, 0.18, g, Vector3(0, 0.2, 0), Vector3(1, 1, 1.15))
			Gfx.sphere(p, 0.12, M("#c6f0a8", 0.6), Vector3(0, 0.17, 0.1), Vector3(1, 1.1, 0.6))
			Gfx.sphere(p, 0.14, g, Vector3(0, 0.42, 0.08))
			Gfx.sphere(p, 0.08, g, Vector3(0, 0.38, 0.19), Vector3(1, 0.8, 1))
			for s in [-1, 1]:
				Gfx.cone(p, 0.03, 0.1, M("#fff4e0", 0.4), Vector3(0.06 * s, 0.56, 0.05), Vector3(-15, 0, -15 * s), 8)
				_wing(p, [Vector2(0.05, 0.0), Vector2(0.2, 0.2), Vector2(0.32, 0.15), Vector2(0.3, 0.0), Vector2(0.15, -0.05)], M("#2f9a5c", 0.5), s, Vector3(0, 0.3, -0.05), 30)
			_eyes(p, 0.05, 0.46, 0.18, 0.022)
			Gfx.tube(p, [Vector3(0, 0.15, -0.18), Vector3(0, 0.1, -0.32), Vector3(0.08, 0.12, -0.42)], [0.07, 0.04, 0.015], g)


static func _eyes(p: Node3D, dx: float, y: float, z: float, r: float) -> void:
	for s in [-1, 1]:
		Gfx.sphere(p, r, M("#1d2233", 0.2), Vector3(dx * s, y, z))
		Gfx.sphere(p, r * 0.35, Gfx.unshaded("#ffffff"), Vector3(dx * s + r * 0.3, y + r * 0.35, z + r * 0.8))


static func _cat(p: Node3D, color: Color) -> void:
	var o := M(color, 0.7)
	Gfx.sphere(p, 0.17, o, Vector3(0, 0.17, 0), Vector3(1, 0.9, 1.2))
	Gfx.sphere(p, 0.14, o, Vector3(0, 0.38, 0.08))
	for s in [-1, 1]:
		Gfx.cone(p, 0.06, 0.1, o, Vector3(0.08 * s, 0.52, 0.06), Vector3(0, 0, -15 * s), 4)
		Gfx.tube(p, [Vector3(0.05 * s, 0.35, 0.21), Vector3(0.14 * s, 0.36, 0.22)], 0.004, Gfx.unshaded("#ffffff"), 4)
	Gfx.sphere(p, 0.02, M("#ff7aa2", 0.4), Vector3(0, 0.37, 0.215))
	_eyes(p, 0.055, 0.41, 0.19, 0.022)
	Gfx.tube(p, [Vector3(0, 0.15, -0.2), Vector3(0.05, 0.3, -0.28), Vector3(0.12, 0.45, -0.24)], [0.03, 0.03, 0.02], o)


## Pet the house's cat uses too.
static func cat(color := Color("#ff9f43")) -> Node3D:
	var n := Node3D.new()
	_cat(n, color)
	return n
