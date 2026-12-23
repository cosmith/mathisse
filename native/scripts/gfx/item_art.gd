class_name ItemArt
## 3D models of the shop items, built in code. Each one is made in the local space of its
## anchor on the avatar (see Avatar3D): top of the head, between the eyes, in the right hand,
## middle of the back (+z out of the back), or on the ground next to the avatar for pets.
## Style: soft toy shapes (lathe, puffy outlines), a few shiny details, kawaii faces on pets.

## Eyes of the avatar, seen from the face anchor.
const EX := 0.19
const EZ := -0.04


static func M(c, r := 0.5, metal := 0.0) -> StandardMaterial3D:
	return Gfx.mat(c, r, metal)


static func G(c, e := 2.0) -> StandardMaterial3D:
	return Gfx.glow(c, e)


static func GOLD() -> StandardMaterial3D:
	return Gfx.mat("#ffc83d", 0.28, 0.75, 0.35)


static func STEEL() -> StandardMaterial3D:
	return Gfx.mat("#c9d3e0", 0.25, 0.8, 0.3)


static func build(slot: String, id: String, body_color := Color("#ff8fab")) -> Node3D:
	var n := Node3D.new()
	n.name = "%s_%s" % [slot, id]
	match slot:
		"head": _head(n, id, body_color)
		"face": _face(n, id)
		"hand": _hand(n, id)
		"back": _back(n, id)
		"pet":
			_pet(n, id)
			n.scale = Vector3.ONE * 1.25
	return n


## Hats that fit the round head: the body's radius at height h is about 0.275 (h = 0), 0.40
## (-0.1), 0.47 (-0.2), 0.52 (-0.3), and its top is at h = 0.08. These stay just outside it.
const DOME := [Vector2(0.5, -0.2), Vector2(0.455, -0.11), Vector2(0.36, 0.01), Vector2(0.225, 0.1), Vector2(0.0, 0.14)]


## Point on the body for a face item: angles in degrees (pitch from the eyes), distance outside.
static func _on_face(yaw: float, pitch: float, out := 0.0) -> Vector3:
	return Avatar3D.surface(yaw, Avatar3D.EYE_PITCH + pitch, out).origin - Avatar3D.surface(0.0, Avatar3D.EYE_PITCH).origin


## Headband going over the head from ear to ear, up to this angle from the top.
static func _band_pts(max_deg: float, out := 0.0) -> Array:
	var pts := []
	for i in 13:
		var a := deg_to_rad(lerpf(-max_deg, max_deg, i / 12.0))
		pts.append(Vector3(sin(a) * (0.55 + out), cos(a) * (0.518 + out) - 0.42, 0.0))
	return pts


static func _ring_pts(r: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := TAU * i / n
		out.append(Vector3(cos(a) * r, 0, sin(a) * r))
	return out


# ------------------------------------------------------------------ head (origin: top of head)

static func _head(n: Node3D, id: String, body: Color) -> void:
	match id:
		"flower":
			var f := Gfx.node(n, Vector3(0.25, 0.04, 0.12), Vector3(-15, 25, -35))
			for i in 5:
				var a := TAU * i / 5.0
				Gfx.puffy(f, Gfx.circle_pts(0.07, 16), 0.04, M("#ff7eb6", 0.55), Vector3(cos(a) * 0.075, sin(a) * 0.075, 0), Vector3.ZERO, Vector3(1, 1.25, 1))
			Gfx.sphere(f, 0.05, M("#ffd23f", 0.45), Vector3(0, 0, 0.02), Vector3(1, 1, 0.7))
			Gfx.puffy(f, _leaf_pts(0.12), 0.025, M("#5cc46b", 0.6), Vector3(-0.1, -0.08, -0.02), Vector3(0, 0, 130))
		"catears":
			for s in [-1, 1]:
				var e := Gfx.node(n, Vector3(0.22 * s, 0.01, 0.0), Vector3(-5, 0, -24 * s), Vector3.ONE * 1.25)
				Gfx.lathe(e, [Vector2(0.09, 0), Vector2(0.075, 0.07), Vector2(0.03, 0.15), Vector2(0.0, 0.17)], M("#3a3346", 0.7), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.45), 4, 3).rotation_degrees.y = 45
				Gfx.lathe(e, [Vector2(0.055, 0), Vector2(0.045, 0.05), Vector2(0.015, 0.11), Vector2(0.0, 0.12)], M("#ff9fc0", 0.7), Vector3(0, 0.01, 0.025), Vector3.ZERO, Vector3(1, 1, 0.3), 4, 3).rotation_degrees.y = 45
			Gfx.tube(n, _band_pts(62.0), 0.022, M("#3a3346", 0.5))
		"bow":
			var b := Gfx.node(n, Vector3(0.25, 0.04, 0.1), Vector3(0, 18, -30))
			var red := M("#ff4d7d", 0.42)
			for s in [-1, 1]:
				var loop := PackedVector2Array([Vector2(0, 0.02), Vector2(0.06 * s, 0.09), Vector2(0.14 * s, 0.1), Vector2(0.17 * s, 0.03), Vector2(0.16 * s, -0.06), Vector2(0.1 * s, -0.08), Vector2(0, -0.02)])
				Gfx.puffy(b, Gfx.smooth_pts(Array(loop), 4) if s > 0 else _mirror(Gfx.smooth_pts(Array(_mirror(loop)), 4)), 0.06, red, Vector3.ZERO)
			Gfx.sphere(b, 0.045, M("#e8295f", 0.4), Vector3(0, 0, 0.01), Vector3(1, 1.1, 0.9))
			for s in [-1, 1]:
				Gfx.tube(b, [Vector3(0.0, -0.02, 0), Vector3(0.04 * s, -0.1, 0.0), Vector3(0.07 * s, -0.16, 0.0)], [0.022, 0.02, 0.016], red)
		"cap":
			var blue := M("#2f7fff", 0.6)
			Gfx.lathe(n, DOME, blue)
			# Seams and a button.
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				var pts := []
				for q in DOME:
					pts.append(Vector3(cos(a) * (q.x + 0.003), q.y + 0.004, sin(a) * (q.x + 0.003)))
				Gfx.tube(n, pts, 0.007, M("#1d5fd6", 0.6), 6, 4)
			Gfx.sphere(n, 0.04, M("#ffd23f", 0.4), Vector3(0, 0.145, 0), Vector3(1, 0.6, 1))
			Gfx.torus(n, 0.485, 0.515, M("#1d5fd6", 0.6), Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			var visor := PackedVector2Array()
			for i in 25:
				var a := lerpf(-1.4, 1.4, i / 24.0)
				visor.append(Vector2(sin(a) * 0.46, cos(a) * 0.46))
			for i in range(23, 0, -1):
				var a := lerpf(-1.4, 1.4, i / 24.0)
				var rr := lerpf(0.47, 0.75, pow(maxf(0.0, cos(a * PI / 2.8)), 0.7))
				visor.append(Vector2(sin(a) * rr, cos(a) * rr))
			Gfx.puffy(n, visor, 0.035, M("#ffd23f", 0.55), Vector3(0, -0.17, 0), Vector3(92, 0, 0))
		"party":
			var hat := Gfx.node(n, Vector3(0.05, -0.05, 0), Vector3(0, 0, -12))
			Gfx.lathe(hat, [Vector2(0.17, 0), Vector2(0.12, 0.15), Vector2(0.06, 0.3), Vector2(0.0, 0.42)], Shaders.material(STRIPES, {"a": Color("#a35cff"), "b": Color("#ffd23f"), "count": 5.0}))
			Gfx.torus(hat, 0.15, 0.19, M("#4cc9f0", 0.5), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1.6, 1))
			Gfx.sphere(hat, 0.065, M("#ff4d7d", 0.6), Vector3(0, 0.44, 0))
			Gfx.tube(hat, [Vector3(-0.16, 0, 0.05), Vector3(-0.28, -0.2, 0.15), Vector3(-0.3, -0.42, 0.2)], 0.008, M("#ffffff", 0.5), 6)
		"bunnyears":
			for s in [-1, 1]:
				var e := Gfx.node(n, Vector3(0.12 * s, -0.04, 0), Vector3(-8, 0, -12 * s))
				Gfx.capsule(e, 0.065, 0.42, M("#fbf7f4", 0.7), Vector3(0, 0.2, 0), Vector3.ZERO).scale = Vector3(1, 1, 0.55)
				Gfx.capsule(e, 0.038, 0.3, M("#ffb3cc", 0.7), Vector3(0, 0.21, 0.025), Vector3.ZERO).scale = Vector3(1, 1, 0.35)
			Gfx.tube(n, _band_pts(62.0), 0.024, M("#ff8fb8", 0.5))
		"beanie":
			var knit := Shaders.material(KNIT, {"color": Color("#ff7043")})
			Gfx.lathe(n, [Vector2(0.49, -0.16), Vector2(0.46, -0.08), Vector2(0.37, 0.04), Vector2(0.22, 0.13), Vector2(0.0, 0.17)], knit)
			Gfx.lathe(n, [Vector2(0.475, -0.235), Vector2(0.52, -0.22), Vector2(0.53, -0.15), Vector2(0.51, -0.08), Vector2(0.44, -0.07)], Shaders.material(KNIT, {"color": Color("#fff1e0"), "ribs": 48.0}))
			Gfx.sphere(n, 0.1, M("#fff3e0", 1.0), Vector3(0, 0.23, 0))
			for i in 14:
				var a := randf() * TAU
				Gfx.sphere(n, 0.02, M("#fff3e0", 1.0), Vector3(cos(a) * 0.06, 0.23 + sin(a) * 0.07, sin(a) * 0.06))
		"flowercrown":
			n = Gfx.node(n, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(1.2, 1.1, 1.2))
			Gfx.torus(n, 0.285, 0.315, M("#5cae5a", 0.7), Vector3(0, 0.01, 0), Vector3(4, 0, 0), Vector3(1, 1.4, 0.95))
			var cols := ["#ff7eb6", "#ffd23f", "#9ad0ff", "#ffffff", "#c79bff"]
			for i in 9:
				var a := TAU * i / 9.0 + 0.2
				var f := Gfx.node(n, Vector3(cos(a) * 0.305, 0.02 + sin(i * 2.0) * 0.015, sin(a) * 0.29), Vector3(0, -rad_to_deg(a) + 90, 0))
				f.rotate_object_local(Vector3.RIGHT, deg_to_rad(-60))
				for k in 5:
					var b := TAU * k / 5.0
					Gfx.sphere(f, 0.035, M(cols[i % 5], 0.6), Vector3(cos(b) * 0.035, sin(b) * 0.035, 0), Vector3(1, 1, 0.5))
				Gfx.sphere(f, 0.022, M("#ffb300", 0.5), Vector3(0, 0, 0.012))
				if i % 2 == 0:
					Gfx.puffy(f, _leaf_pts(0.07), 0.015, M("#5cc46b", 0.6), Vector3(0.05, -0.04, -0.01), Vector3(0, 0, -40))
		"headphones":
			var band := M("#3b4256", 0.35, 0.2)
			var pts := _band_pts(76.0, 0.03)
			Gfx.tube(n, pts, 0.036, band)
			Gfx.tube(n, pts.slice(4, 9), 0.05, M("#ff6f91", 0.6))
			for s in [-1, 1]:
				var cup := Gfx.node(n, Vector3(0.6 * s, -0.36, 0), Vector3(0, 0, 90 * s))
				Gfx.lathe(cup, [Vector2(0.0, -0.06), Vector2(0.12, -0.06), Vector2(0.14, -0.02), Vector2(0.135, 0.03), Vector2(0.1, 0.06), Vector2(0.0, 0.065)], M("#ff6f91", 0.4))
				Gfx.torus(cup, 0.08, 0.13, M("#2b3142", 0.8), Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
				Gfx.sphere(cup, 0.05, G("#7af0ff", 1.5), Vector3(0, -0.07, 0), Vector3(1, 0.3, 1))
		"hat":
			var black := M("#2f3447", 0.35)
			n = Gfx.node(n, Vector3(0, 0.095, 0), Vector3(0, 0, -5), Vector3.ONE * 1.08)
			Gfx.lathe(n, [Vector2(0.0, -0.08), Vector2(0.4, -0.08), Vector2(0.43, -0.06), Vector2(0.42, -0.04), Vector2(0.24, -0.04), Vector2(0.22, 0.05), Vector2(0.21, 0.28), Vector2(0.23, 0.34), Vector2(0.0, 0.345)], black, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.92), 40, 2)
			Gfx.lathe(n, [Vector2(0.225, -0.035), Vector2(0.228, 0.02), Vector2(0.226, 0.06)], M("#e63946", 0.45), Vector3.ZERO, Vector3.ZERO, Vector3(1.01, 1, 0.93), 40, 1)
			Gfx.puffy(n, Gfx.circle_pts(0.045, 12), 0.03, GOLD(), Vector3(0.12, 0.015, 0.18), Vector3(0, 35, 0))
		"chef":
			var w := M("#dfe4f0", 0.9)
			Gfx.lathe(n, [Vector2(0.33, -0.16), Vector2(0.34, -0.05), Vector2(0.33, 0.04)], w)
			for i in 7:
				var a := TAU * i / 7.0
				Gfx.sphere(n, 0.17, w, Vector3(cos(a) * 0.22, 0.17, sin(a) * 0.2), Vector3(1, 0.9, 1))
			Gfx.sphere(n, 0.22, w, Vector3(0, 0.24, 0), Vector3(1, 0.8, 1))
			Gfx.torus(n, 0.32, 0.345, M("#e8eef6", 0.8), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1.5, 0.95))
		"pirate":
			var black := M("#22243a", 0.55)
			var hat := Gfx.node(n, Vector3(0, -0.06, 0))
			Gfx.lathe(hat, [Vector2(0.36, -0.06), Vector2(0.34, 0.06), Vector2(0.25, 0.16), Vector2(0.0, 0.2)], black, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.9))
			var brim := Gfx.smooth_pts([Vector2(-0.62, 0.06), Vector2(-0.3, 0.3), Vector2(0, 0.2), Vector2(0.3, 0.3), Vector2(0.62, 0.06), Vector2(0.3, -0.02), Vector2(-0.3, -0.02)], 5)
			Gfx.puffy(hat, brim, 0.05, black, Vector3(0, 0.0, 0.17), Vector3(-6, 0, 0))
			Gfx.tube(hat, _gold_edge(brim, 0.17, -6.0), 0.012, GOLD(), 6, 1)
			# Skull and bones.
			var w := M("#ffffff", 0.5)
			Gfx.sphere(hat, 0.055, w, Vector3(0, 0.15, 0.205), Vector3(1, 0.95, 0.4))
			for s in [-1, 1]:
				Gfx.sphere(hat, 0.014, black, Vector3(0.022 * s, 0.155, 0.226))
				Gfx.capsule(hat, 0.012, 0.15, w, Vector3(0, 0.1, 0.2), Vector3(0, 0, 50 * s)).scale = Vector3(1, 1, 0.5)
		"cowboy":
			var tan := M("#c98a4b", 0.75)
			n = Gfx.node(n, Vector3(0, 0.085, 0))
			var crown := Gfx.lathe(n, [Vector2(0.0, -0.06), Vector2(0.24, -0.06), Vector2(0.25, 0.1), Vector2(0.23, 0.22), Vector2(0.12, 0.2), Vector2(0.0, 0.16)], tan, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.82))
			crown.name = "Crown"
			Gfx.lathe(n, [Vector2(0.24, 0.0), Vector2(0.252, 0.015), Vector2(0.252, 0.06), Vector2(0.24, 0.07)], M("#5a3a22", 0.6), Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1.0, 1, 0.83), 40, 1)
			# Brim curled up on the sides.
			var brim := Gfx.lathe(n, [Vector2(0.22, -0.02), Vector2(0.4, -0.04), Vector2(0.55, 0.0), Vector2(0.6, 0.04)], tan, Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(1, 1, 0.85), 40, 3)
			brim.name = "Brim"
			Gfx.puffy(n, Gfx.star_pts(0.05), 0.02, GOLD(), Vector3(0, -0.02, 0.215))
		"viking":
			var steel := STEEL()
			Gfx.lathe(n, DOME, steel)
			Gfx.lathe(n, [Vector2(0.475, -0.25), Vector2(0.52, -0.24), Vector2(0.53, -0.2), Vector2(0.515, -0.16), Vector2(0.47, -0.15)], M("#8d6e63", 0.6), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 48, 2)
			for i in 12:
				var a := TAU * (i + 0.5) / 12.0
				Gfx.sphere(n, 0.022, GOLD(), Vector3(cos(a) * 0.525, -0.2, sin(a) * 0.525))
			for a in [0.0, PI / 2]:
				var arc := []
				for q in DOME + [Vector2(-0.225, 0.1), Vector2(-0.36, 0.01), Vector2(-0.455, -0.11), Vector2(-0.49, -0.18)]:
					arc.append(Vector3(sin(a) * q.x, q.y + 0.004, cos(a) * q.x))
				Gfx.tube(n, arc, 0.02, GOLD(), 10, 3)
			for s in [-1, 1]:
				var horn := []
				var radii := []
				for i in 8:
					var t := i / 7.0
					horn.append(Vector3((0.40 + t * 0.26) * s, -0.06 + sin(t * 2.2) * 0.34, -0.02 + t * 0.05))
					radii.append(lerpf(0.075, 0.008, t))
				Gfx.tube(n, horn, radii, M("#fff1d6", 0.45))
		"wizard":
			var blue := Shaders.material(STARRY, {"color": Color("#3a3ab0")})
			var hat := Gfx.node(n, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE * 1.05)
			Gfx.lathe(hat, [Vector2(0.0, -0.02), Vector2(0.5, -0.02), Vector2(0.52, 0.0), Vector2(0.48, 0.02), Vector2(0.0, 0.025)], blue, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 40, 2)
			var cone := []
			var radii := []
			for i in 9:
				var t := i / 8.0
				cone.append(Vector3(pow(t, 2.5) * 0.22, t * 0.62, -pow(t, 2.5) * 0.08))
				radii.append(lerpf(0.27, 0.012, pow(t, 0.8)))
			Gfx.tube(hat, cone, radii, blue, 24, 3)
			Gfx.torus(hat, 0.25, 0.29, M("#ffd23f", 0.5, 0.3), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 1.4, 1))
			Gfx.puffy(hat, Gfx.star_pts(0.06), 0.03, G("#ffd23f", 1.6), Vector3(0.22, 0.66, -0.08), Vector3(0, 0, 20))
		"propeller":
			var cap := Gfx.node(n)
			Gfx.lathe(cap, DOME, Shaders.material(QUARTERS, {"a": Color("#ff4d6d"), "b": Color("#ffd23f")}))
			Gfx.cyl(cap, 0.015, 0.015, 0.12, STEEL(), Vector3(0, 0.18, 0))
			var spin := Gfx.node(cap, Vector3(0, 0.245, 0))
			spin.name = "Spin"
			for s in [-1, 1]:
				Gfx.puffy(spin, Gfx.smooth_pts([Vector2(0.02, -0.03), Vector2(0.2, -0.05), Vector2(0.28, 0.0), Vector2(0.2, 0.05), Vector2(0.02, 0.03)], 4), 0.02, M("#ff4d6d" if s > 0 else "#4cc9f0", 0.4), Vector3.ZERO, Vector3(90, 90 - 90 * s, 0))
			Gfx.sphere(spin, 0.035, M("#ffd23f", 0.4))
		"knight":
			var steel := STEEL()
			Gfx.lathe(n, DOME, steel)
			Gfx.torus(n, 0.475, 0.53, GOLD(), Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.9, 1))
			# Slits of the visor on the brow, and a ridge from the front to the back.
			for k in 2:
				var h := -0.075 - k * 0.055
				var rr := lerpf(0.455, 0.36, (h + 0.11) / 0.12) if h > -0.11 else lerpf(0.5, 0.455, (h + 0.2) / 0.09)
				var sl := []
				for i in 9:
					var a := lerpf(-0.62, 0.62, i / 8.0)
					sl.append(Vector3(sin(a) * (rr + 0.006), h, cos(a) * (rr + 0.006)))
				Gfx.tube(n, sl, 0.014, M("#2a3042", 0.6), 8, 3)
			var ridge := []
			for q in DOME + [Vector2(-0.225, 0.1), Vector2(-0.36, 0.01), Vector2(-0.455, -0.11), Vector2(-0.49, -0.18)]:
				ridge.append(Vector3(0, q.y + 0.004, q.x))
			Gfx.tube(n, ridge, 0.022, GOLD(), 10, 3)
			for s in [-1, 1]:
				Gfx.sphere(n, 0.05, GOLD(), Vector3(0.44 * s, -0.09, 0.02), Vector3(0.6, 1, 1))
			# Plume.
			var plume := []
			for i in 6:
				var t := i / 5.0
				plume.append(Vector3(0, 0.13 + sin(t * 2.6) * 0.22, 0.05 - t * 0.55))
			Gfx.tube(n, plume, [0.04, 0.08, 0.09, 0.08, 0.06, 0.02], M("#e63946", 0.85))
		"unicorn":
			var horn := Gfx.node(n, Vector3(0, -0.02, 0.24), Vector3(30, 0, 0))
			var pts := []
			var radii := []
			for i in 13:
				var t := i / 12.0
				pts.append(Vector3(sin(t * 24.0) * 0.004, t * 0.42, 0))
				radii.append(0.075 * (1.0 - t) * (0.92 + 0.08 * sin(t * 40.0)) + 0.004)
			Gfx.tube(horn, pts, radii, Shaders.material(PEARL, {}), 16, 3)
			Gfx.torus(n, 0.35, 0.385, M("#ffb3d9", 0.5), Vector3(0, -0.05, 0), Vector3(4, 0, 0), Vector3(1, 1.4, 0.95))
			for s in [-1, 1]:
				Gfx.puffy(n, _leaf_pts(0.1), 0.03, M("#ffffff", 0.6), Vector3(0.2 * s, -0.1, 0.1), Vector3(0, 30 * s, -30 * s))
			for i in 5:
				Gfx.sphere(n, 0.045, M(["#ff9ad5", "#a3d8ff", "#c7a8ff", "#a8ffcf", "#ffe08a"][i], 0.6), Vector3(sin((i - 2) * 0.42) * 0.37, -0.055, cos((i - 2) * 0.42) * 0.35))
		"astronaut":
			var visor := Gfx.glass("#8fd8ff", 0.28)
			Gfx.sphere(n, 0.64, visor, Vector3(0, -0.44, 0.02), Vector3.ONE, Vector3.ZERO, 40)
			Gfx.lathe(n, [Vector2(0.5, -1.0), Vector2(0.6, -0.98), Vector2(0.64, -0.9), Vector2(0.6, -0.84), Vector2(0.5, -0.84)], M("#eef2f7", 0.4), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1, 1, 1), 40, 2)
			Gfx.sphere(n, 0.1, M("#eef2f7", 0.4), Vector3(0.52, -0.42, 0.0), Vector3(0.6, 1, 1))
			Gfx.sphere(n, 0.1, M("#eef2f7", 0.4), Vector3(-0.52, -0.42, 0.0), Vector3(0.6, 1, 1))
			Gfx.cyl(n, 0.012, 0.012, 0.22, STEEL(), Vector3(0.36, 0.12, -0.1), Vector3(0, 0, -25))
			Gfx.sphere(n, 0.035, G("#ff4d6d", 3.0), Vector3(0.41, 0.23, -0.1))
			Gfx.sphere(n, 0.12, Gfx.unshaded(Color(1, 1, 1, 0.35)), Vector3(-0.22, -0.12, 0.46), Vector3(1.4, 0.6, 0.2), Vector3(0, -25, 30))
		"halo":
			var fl := Gfx.node(n, Vector3(0, 0.16, 0))
			fl.name = "Float"
			Gfx.torus(fl, 0.22, 0.27, Gfx.mat("#ffcf3a", 0.25, 0.6, 0.6), Vector3.ZERO, Vector3(8, 0, 0))
			Gfx.torus(fl, 0.235, 0.255, G("#fff2a8", 2.0), Vector3(0, 0.012, 0), Vector3(8, 0, 0))
		"crown":
			_crown(n, GOLD(), ["#e63946", "#4cc9f0", "#5be37d"])
		"diamond":
			_crown(n, Gfx.mat("#eef3ff", 0.15, 0.9, 0.4), ["#7fd4ff", "#ff7ad9", "#7fd4ff"], true)
		_:
			pass


static func _crown(n: Node3D, metal: Material, gems: Array, diamond := false) -> void:
	var c := Gfx.node(n, Vector3(0, -0.01, 0), Vector3.ZERO, Vector3.ONE * 1.06)
	# A band with five rounded points, wrapped around the head.
	var band := Gfx.lathe(c, [Vector2(0.27, 0.0), Vector2(0.275, 0.06), Vector2(0.27, 0.12)], metal, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 48, 1)
	band.name = "Band"
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2
		var tip := Gfx.node(c, Vector3(cos(a) * 0.255, 0.1, sin(a) * 0.255), Vector3(0, -rad_to_deg(a) + 90, 0))
		Gfx.puffy(tip, PackedVector2Array([Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0.03, 0.13), Vector2(0, 0.16), Vector2(-0.03, 0.13)]), 0.035, metal, Vector3.ZERO, Vector3(-8, 0, 0))
		Gfx.sphere(tip, 0.028, Gfx.mat(gems[i % 3], 0.05, 0.2) if not diamond else Gfx.glass(gems[i % 3], 0.8), Vector3(0, 0.17, -0.005))
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2 + PI / 5
		var gem := Gfx.glass(gems[i % 3], 0.85) if diamond else Gfx.mat(gems[i % 3], 0.08, 0.25)
		Gfx.sphere(c, 0.035, gem, Vector3(cos(a) * 0.278, 0.06, sin(a) * 0.278), Vector3(1, 1, 0.5), Vector3(0, -rad_to_deg(a) + 90, 0), 16)
	Gfx.lathe(c, [Vector2(0.0, 0.03), Vector2(0.26, 0.03), Vector2(0.24, 0.12), Vector2(0.12, 0.16), Vector2(0.0, 0.17)], M("#c62f4a" if not diamond else "#6a5cff", 0.9), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 32, 2)
	if diamond:
		Gfx.sphere(c, 0.075, Gfx.glass("#ffffff", 0.7), Vector3(0, 0.33, 0.0), Vector3(1, 1.3, 1), Vector3(0, 45, 0), 6)
		Gfx.puffy(c, Gfx.star_pts(0.04), 0.01, G("#ffffff", 3.0), Vector3(0.05, 0.4, 0.06))


# ------------------------------------------------------------------ face (origin: between the eyes, on the surface)

static func _face(n: Node3D, id: String) -> void:
	match id:
		"clown":
			Gfx.sphere(n, 0.075, Gfx.mat("#ff2b4e", 0.15, 0.0, 0.2), Vector3(0, -0.065, 0.07))
			Gfx.sphere(n, 0.013, Gfx.unshaded(Color(1, 1, 1, 0.85), true), Vector3(0.028, -0.035, 0.137), Vector3(1.3, 1, 0.4))
		"glasses":
			_glasses(n, M("#2a2f45", 0.3), null, Gfx.circle_pts(0.105, 28))
		"starglasses":
			_glasses(n, M("#ff4fb0", 0.35), Gfx.glass("#ffd6f0", 0.35), Gfx.star_pts(0.15, 0.55))
		"mustache":
			var brown := M("#5a3a22", 0.85)
			for s in [-1, 1]:
				Gfx.tube(n, [_on_face(0, -10, 0.05), _on_face(8 * s, -12.5, 0.055), _on_face(17 * s, -10, 0.045), _on_face(24 * s, -4.5, 0.03), _on_face(22 * s, -1, 0.03)], [0.032, 0.042, 0.034, 0.018, 0.009], brown, 12, 5)
		"sunglasses":
			var frame := M("#1c1f2b", 0.25)
			var lens_pts := Gfx.smooth_pts([Vector2(-0.13, 0.07), Vector2(0.12, 0.07), Vector2(0.13, -0.02), Vector2(0.06, -0.09), Vector2(-0.07, -0.09), Vector2(-0.13, -0.02)], 5)
			_glasses(n, frame, Gfx.mat(Color("#20263f"), 0.05, 0.7, 0.6), lens_pts)
		"hearts":
			var red := M("#ff3d7f", 0.3)
			for s in [-1, 1]:
				Gfx.puffy(n, Gfx.heart_pts(0.13), 0.04, red, Vector3(EX * s, 0.0, EZ + 0.09))
				Gfx.puffy(n, Gfx.heart_pts(0.09), 0.02, Gfx.glass("#ff9ac1", 0.55), Vector3(EX * s, 0.0, EZ + 0.115))
				Gfx.tube(n, [Vector3(0.3 * s, 0.03, EZ + 0.07), Vector3(0.42 * s, 0.04, -0.12), Vector3(0.46 * s, 0.0, -0.3)], 0.014, red)
			Gfx.tube(n, [Vector3(-0.07, 0.02, 0.06), Vector3(0, 0.04, 0.075), Vector3(0.07, 0.02, 0.06)], 0.016, red)
		"eyepatch":
			var black := M("#1a1a22", 0.6)
			Gfx.puffy(n, Gfx.smooth_pts([Vector2(-0.11, 0.08), Vector2(0.11, 0.08), Vector2(0.12, -0.03), Vector2(0, -0.12), Vector2(-0.12, -0.03)], 4), 0.03, black, Vector3(EX, 0.0, EZ + 0.065), Vector3(0, 20, 0))
			Gfx.puffy(n, Gfx.star_pts(0.035), 0.01, GOLD(), Vector3(EX + 0.01, -0.01, EZ + 0.09), Vector3(0, 20, 0))
			# The strap goes all the way around the head.
			var strap := []
			for i in 25:
				var a := i * 15.0
				strap.append(_on_face(a, 3.0 - 24.0 * sin(deg_to_rad(a - Avatar3D.EYE_YAW)), 0.012))
			Gfx.tube(n, strap, 0.016, black, 8, 3)
		"monocle":
			var g := GOLD()
			Gfx.torus(n, 0.1, 0.125, g, Vector3(EX, 0.0, EZ + 0.075), Vector3(90, -20, 0))
			Gfx.cyl(n, 0.1, 0.1, 0.008, Gfx.glass("#e8f6ff", 0.3), Vector3(EX, 0.0, EZ + 0.075), Vector3(90, -20, 0))
			var chain := []
			for i in 9:
				var t := i / 8.0
				chain.append(Vector3(EX + 0.1 + t * 0.06, -0.08 - t * 0.35 + sin(t * PI) * 0.05, EZ + 0.05 - t * 0.08))
			Gfx.tube(n, chain, 0.007, g, 6, 3)
		"beard":
			var white := M("#ccd3e4", 0.95)
			# One soft mass of curls following the chin, longer in the middle.
			var balls := []
			for i in 9:
				var a := lerpf(-1.0, 1.0, i / 8.0)
				balls.append([_on_face(a * 40.0, -13.0 - 13.0 * cos(a * 1.4), 0.0), 0.085])
			for i in 5:
				var a := (i - 2) / 2.0
				balls.append([_on_face(a * 26.0, -40.0 + 4.0 * absf(a), 0.01), 0.1])
			for i in 3:
				balls.append([_on_face((i - 1) * 13.0, -53.0, 0.03), 0.09])
			balls.append([_on_face(0, -63.0, 0.05), 0.07])
			var curls := MeshInstance3D.new()
			curls.mesh = Gfx._cached("beard", func(): return Scenery.blob(balls, 5, 0.035, 2.5, 26))
			curls.material_override = white
			n.add_child(curls)
			for s in [-1, 1]:
				Gfx.tube(n, [_on_face(0, -10, 0.05), _on_face(10 * s, -13, 0.055), _on_face(21 * s, -9, 0.045), _on_face(27 * s, -2, 0.035)], [0.04, 0.045, 0.03, 0.01], white, 12, 5)
		"mask":
			var red := M("#e63946", 0.4)
			var pts := Gfx.smooth_pts([Vector2(-0.34, 0.03), Vector2(-0.22, 0.12), Vector2(0, 0.07), Vector2(0.22, 0.12), Vector2(0.34, 0.03), Vector2(0.24, -0.1), Vector2(0, -0.05), Vector2(-0.24, -0.1)], 5)
			var m := Gfx.puffy(n, pts, 0.04, red, Vector3(0, 0, EZ + 0.04))
			m.scale = Vector3(1, 1, 1)
			for s in [-1, 1]:
				Gfx.sphere(n, 0.075, M("#ffffff", 0.3), Vector3(EX * s, 0.0, EZ + 0.065), Vector3(1.15, 0.75, 0.3))
				Gfx.tube(n, [Vector3(0.33 * s, 0.02, -0.0), Vector3(0.45 * s, 0.0, -0.15), Vector3(0.52 * s, -0.14, -0.22)], [0.025, 0.02, 0.008], red)
		"diving":
			var yellow := M("#ffc233", 0.4)
			var frame := Gfx.smooth_pts([Vector2(-0.34, 0.1), Vector2(0, 0.14), Vector2(0.34, 0.1), Vector2(0.36, -0.06), Vector2(0.1, -0.13), Vector2(0, -0.08), Vector2(-0.1, -0.13), Vector2(-0.36, -0.06)], 5)
			Gfx.puffy(n, frame, 0.06, yellow, Vector3(0, 0, EZ + 0.06))
			Gfx.puffy(n, frame, 0.03, Gfx.glass("#a8e6ff", 0.4), Vector3(0, 0, EZ + 0.1), Vector3.ZERO, Vector3(0.88, 0.8, 1))
			Gfx.tube(n, [Vector3(0.35, -0.04, 0.0), Vector3(0.42, 0.1, 0.0), Vector3(0.4, 0.42, -0.06), Vector3(0.36, 0.52, -0.06)], 0.038, M("#ff7043", 0.4))
			Gfx.torus(n, 0.04, 0.05, M("#ff7043", 0.4), Vector3(0.36, 0.55, -0.06), Vector3(0, 0, 0))
			Gfx.torus(n, 0.525, 0.56, M("#3a3f55", 0.6), Vector3(0, 0.0, -0.5), Vector3.ZERO, Vector3(1, 1.2, 0.94))
		"visor":
			var v := Gfx.node(n, Vector3(0, 0.0, EZ + 0.05))
			var pts := Gfx.smooth_pts([Vector2(-0.4, 0.05), Vector2(0, 0.11), Vector2(0.4, 0.05), Vector2(0.38, -0.07), Vector2(0, -0.09), Vector2(-0.38, -0.07)], 5)
			Gfx.puffy(v, pts, 0.06, Gfx.glass("#ff2bd6", 0.75), Vector3.ZERO)
			Gfx.box(v, Vector3(0.72, 0.018, 0.02), G("#ffffff", 3.0), Vector3(0, 0.0, 0.03))
			for s in [-1, 1]:
				Gfx.tube(v, [Vector3(0.39 * s, 0, -0.02), Vector3(0.48 * s, 0, -0.2), Vector3(0.46 * s, 0, -0.4)], 0.028, M("#20232e", 0.4))


static func _glasses(n: Node3D, frame: Material, lens, outline: PackedVector2Array) -> void:
	for s in [-1, 1]:
		var ring := []
		for p in outline:
			ring.append(Vector3(EX * s + p.x, p.y, EZ + 0.08))
		ring.append(ring[0])
		ring.append(ring[1])
		Gfx.tube(n, ring, 0.016, frame, 8, 2)
		if lens:
			Gfx.puffy(n, outline, 0.012, lens, Vector3(EX * s, 0.0, EZ + 0.08))
		Gfx.tube(n, [Vector3((EX + 0.12) * s, 0.02, EZ + 0.07), _on_face(55 * s, 3, 0.02), _on_face(72 * s, 3, 0.014), _on_face(88 * s, 2, 0.012), _on_face(95 * s, -4, 0.008)], 0.014, frame)
	Gfx.tube(n, [Vector3(-0.08, 0.01, EZ + 0.09), Vector3(0, 0.035, 0.07), Vector3(0.08, 0.01, EZ + 0.09)], 0.015, frame)


# ------------------------------------------------------------------ hand (origin: the closed hand; items point up)

static func _hand(n: Node3D, id: String) -> void:
	match id:
		"lollipop":
			Gfx.cyl(n, 0.016, 0.016, 0.42, M("#ffffff", 0.4), Vector3(0, 0.16, 0), Vector3.ZERO, 12)
			var c := Gfx.node(n, Vector3(0, 0.44, 0))
			Gfx.puffy(c, Gfx.circle_pts(0.15, 40), 0.06, Shaders.material(SWIRL, {"a": Color("#ff4d8d"), "b": Color("#ffffff")}), Vector3.ZERO)
		"flowers":
			var stems := M("#3fa45b", 0.7)
			var cols := ["#ff7eb6", "#ffd23f", "#9ad0ff", "#ff6b4a", "#ffffff"]
			for i in 5:
				var a := TAU * i / 5.0
				var top := Vector3(cos(a) * 0.1, 0.4 + (i % 2) * 0.05, sin(a) * 0.1)
				Gfx.tube(n, [Vector3(0, -0.05, 0), top * Vector3(0.5, 0.5, 0.5), top], 0.01, stems, 6, 2)
				var f := Gfx.node(n, top, Vector3(48 + rad_to_deg(sin(a) * 0.35), 0, -rad_to_deg(cos(a) * 0.5)))
				for k in 6:
					var b := TAU * k / 6.0
					Gfx.sphere(f, 0.042, M(cols[i], 0.6), Vector3(cos(b) * 0.045, 0.01, sin(b) * 0.045), Vector3(1, 0.4, 1))
				Gfx.sphere(f, 0.028, M("#ffb300", 0.5), Vector3(0, 0.02, 0))
			Gfx.lathe(n, [Vector2(0.05, -0.05), Vector2(0.09, 0.08), Vector2(0.155, 0.31), Vector2(0.17, 0.35), Vector2(0.15, 0.33), Vector2(0.0, 0.25)], M("#fff3d6", 0.8), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, 7, 2)
			Gfx.torus(n, 0.07, 0.1, M("#ff4d8d", 0.5), Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
		"balloon":
			Gfx.tube(n, [Vector3(0, -0.02, 0), Vector3(0.04, 0.3, 0), Vector3(-0.03, 0.6, 0), Vector3(0, 0.85, 0)], 0.006, M("#ffffff", 0.6), 6)
			Gfx.lathe(n, [Vector2(0.0, 0.86), Vector2(0.05, 0.89), Vector2(0.19, 1.0), Vector2(0.24, 1.15), Vector2(0.2, 1.3), Vector2(0.0, 1.36)], Gfx.mat("#ff3d5a", 0.12, 0.0, 0.4), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 32, 4)
			Gfx.lathe(n, [Vector2(0.0, 0.83), Vector2(0.035, 0.84), Vector2(0.03, 0.88), Vector2(0.0, 0.89)], M("#e02a47", 0.2), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 16, 1)
			Gfx.sphere(n, 0.05, Gfx.unshaded(Color(1, 1, 1, 0.55)), Vector3(-0.09, 1.22, 0.16), Vector3(0.6, 1, 0.3))
		"icecream":
			Gfx.lathe(n, [Vector2(0.0, -0.05), Vector2(0.11, 0.26), Vector2(0.12, 0.28)], Shaders.material(WAFFLE, {}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 32, 1)
			Gfx.sphere(n, 0.13, M("#ffb3c7", 0.7), Vector3(0, 0.33, 0))
			Gfx.sphere(n, 0.115, M("#fff1c9", 0.7), Vector3(0, 0.48, 0))
			Gfx.sphere(n, 0.1, M("#8a5a3b", 0.6), Vector3(0, 0.6, 0), Vector3(1, 0.8, 1))
			Gfx.sphere(n, 0.035, M("#e63946", 0.15), Vector3(0, 0.7, 0))
			for i in 8:
				var a := i * 2.3
				Gfx.capsule(n, 0.008, 0.035, M(["#ff4d8d", "#4cc9f0", "#ffd23f", "#5be37d"][i % 4], 0.4), Vector3(cos(a) * 0.1, 0.36 + (i % 3) * 0.08, sin(a) * 0.1), Vector3(i * 40, i * 25, 0))
		"teddy":
			var b := M("#b07a4d", 0.95)
			var light := M("#e6c39b", 0.95)
			var t := Gfx.node(n, Vector3(0.02, 0.12, 0.08), Vector3(0, -15, -10))
			Gfx.sphere(t, 0.13, b, Vector3(0, 0.0, 0), Vector3(1, 1.1, 0.9))
			Gfx.sphere(t, 0.07, light, Vector3(0, -0.02, 0.08), Vector3(1, 1.1, 0.5))
			Gfx.sphere(t, 0.11, b, Vector3(0, 0.2, 0.0))
			Gfx.sphere(t, 0.05, light, Vector3(0, 0.18, 0.09), Vector3(1, 0.8, 0.7))
			Gfx.sphere(t, 0.018, M("#2a1d18", 0.3), Vector3(0, 0.195, 0.13))
			for s in [-1, 1]:
				Gfx.sphere(t, 0.045, b, Vector3(0.08 * s, 0.3, 0.0), Vector3(1, 1, 0.6))
				Gfx.sphere(t, 0.022, light, Vector3(0.08 * s, 0.3, 0.025), Vector3(1, 1, 0.4))
				Gfx.sphere(t, 0.045, b, Vector3(0.12 * s, 0.02, 0.03), Vector3(0.8, 1.2, 0.8))
				Gfx.sphere(t, 0.05, b, Vector3(0.07 * s, -0.12, 0.04), Vector3(1, 0.8, 1))
				Gfx.sphere(t, 0.016, M("#1d1520", 0.15), Vector3(0.04 * s, 0.24, 0.095))
			Gfx.puffy(t, _bow_pts(), 0.03, M("#ff4d7d", 0.5), Vector3(0, 0.1, 0.07), Vector3.ZERO, Vector3(0.6, 0.6, 1))
		"woodsword":
			_sword(n, M("#d3a062", 0.8), M("#8d5a2b", 0.8), M("#6b4423", 0.85), 0.75)
		"umbrella":
			Gfx.tube(n, [Vector3(0, -0.12, 0), Vector3(0, 0.75, 0)], 0.014, M("#6b4423", 0.5), 8, 1)
			Gfx.tube(n, [Vector3(0, -0.1, 0), Vector3(0.0, -0.16, 0), Vector3(0.05, -0.2, 0), Vector3(0.09, -0.16, 0)], 0.018, M("#6b4423", 0.5), 8, 3)
			var canopy := Gfx.node(n, Vector3(0, 0.75, 0))
			_umbrella_canopy(canopy)
			Gfx.sphere(canopy, 0.03, M("#6b4423", 0.5), Vector3(0, 0.14, 0))
		"fishing":
			Gfx.tube(n, [Vector3(0, -0.12, 0), Vector3(0.05, 0.4, 0), Vector3(0.22, 0.88, 0)], [0.026, 0.018, 0.008], M("#6b4423", 0.55))
			Gfx.cyl(n, 0.055, 0.055, 0.05, STEEL(), Vector3(0.045, 0.05, 0.05), Vector3(90, 0, 0), 20)
			Gfx.tube(n, [Vector3(0.22, 0.88, 0), Vector3(0.32, 0.72, 0), Vector3(0.35, 0.3, 0)], 0.004, Gfx.unshaded("#ffffff"), 4)
			Gfx.sphere(n, 0.045, M("#ff3d5a", 0.2), Vector3(0.35, 0.29, 0), Vector3(1, 0.9, 1))
			Gfx.sphere(n, 0.045, M("#ffffff", 0.2), Vector3(0.35, 0.24, 0), Vector3(1, 0.7, 1))
			var fish := Gfx.node(n, Vector3(0.35, 0.1, 0.0), Vector3(0, 0, 80))
			_fish(fish, Color("#ff9a2e"), 0.5)
		"shield":
			var s := Gfx.node(n, Vector3(0.05, 0.12, 0.12), Vector3(0, -20, 0))
			var pts := Gfx.smooth_pts([Vector2(-0.24, 0.22), Vector2(0, 0.27), Vector2(0.24, 0.22), Vector2(0.22, -0.05), Vector2(0, -0.32), Vector2(-0.22, -0.05)], 6)
			Gfx.puffy(s, pts, 0.08, STEEL(), Vector3.ZERO)
			Gfx.puffy(s, pts, 0.07, M("#2f6fe0", 0.5), Vector3(0, 0, 0.012), Vector3.ZERO, Vector3(0.82, 0.82, 1))
			Gfx.puffy(s, Gfx.star_pts(0.09), 0.04, GOLD(), Vector3(0, 0, 0.05))
			for p in [Vector2(-0.17, 0.17), Vector2(0.17, 0.17), Vector2(0, -0.22)]:
				Gfx.sphere(s, 0.018, GOLD(), Vector3(p.x, p.y, 0.04))
		"wand":
			Gfx.cyl(n, 0.018, 0.024, 0.5, M("#3b2a5a", 0.3), Vector3(0, 0.2, 0), Vector3.ZERO, 12)
			Gfx.cyl(n, 0.026, 0.026, 0.04, GOLD(), Vector3(0, 0.0, 0), Vector3.ZERO, 12)
			Gfx.puffy(n, Gfx.star_pts(0.11, 0.48), 0.06, G("#ffd23f", 2.0), Vector3(0, 0.52, 0))
			for i in 5:
				Gfx.puffy(n, Gfx.star_pts(0.025), 0.01, G("#fff2a8", 2.5), Vector3(cos(i * 1.3) * 0.18, 0.5 + sin(i * 2.1) * 0.15, 0.02))
		"guitar":
			var g := Gfx.node(n, Vector3(0.05, 0.05, 0.15), Vector3(0, -10, -30))
			var body := Gfx.smooth_pts([Vector2(0, -0.22), Vector2(0.17, -0.17), Vector2(0.18, -0.02), Vector2(0.1, 0.06), Vector2(0.13, 0.17), Vector2(0, 0.24), Vector2(-0.13, 0.17), Vector2(-0.1, 0.06), Vector2(-0.18, -0.02), Vector2(-0.17, -0.17)], 5)
			Gfx.puffy(g, body, 0.09, M("#e86a33", 0.35), Vector3.ZERO)
			Gfx.puffy(g, body, 0.08, M("#ffd9a8", 0.6), Vector3(0, 0, 0.012), Vector3.ZERO, Vector3(0.88, 0.9, 1))
			Gfx.cyl(g, 0.05, 0.05, 0.03, M("#2a1a12", 0.8), Vector3(0, 0.02, 0.045), Vector3(90, 0, 0), 20)
			Gfx.rbox(g, Vector3(0.065, 0.48, 0.04), M("#6b4423", 0.6), Vector3(0, 0.42, 0.01), Vector3.ZERO, 0.6)
			Gfx.rbox(g, Vector3(0.1, 0.12, 0.05), M("#2a1a12", 0.6), Vector3(0, 0.7, 0.0), Vector3.ZERO, 0.7)
			for k in 4:
				Gfx.box(g, Vector3(0.004, 0.62, 0.004), Gfx.unshaded("#f0f0f0"), Vector3(-0.015 + k * 0.01, 0.34, 0.05))
		"book":
			var b := Gfx.node(n, Vector3(0.05, 0.12, 0.12), Vector3(-10, -30, -10))
			Gfx.rbox(b, Vector3(0.3, 0.38, 0.09), M("#6a2fb5", 0.5), Vector3.ZERO, Vector3.ZERO, 0.85)
			Gfx.box(b, Vector3(0.27, 0.35, 0.07), M("#fff4dc", 0.9), Vector3(0.015, 0, 0))
			Gfx.puffy(b, Gfx.star_pts(0.07), 0.02, G("#ffd23f", 1.8), Vector3(0, 0.02, 0.05))
			for c in [Vector2(-0.12, 0.16), Vector2(0.12, 0.16), Vector2(-0.12, -0.16), Vector2(0.12, -0.16)]:
				Gfx.sphere(b, 0.025, GOLD(), Vector3(c.x, c.y, 0.045), Vector3(1, 1, 0.5))
		"trident":
			var gold := GOLD()
			Gfx.cyl(n, 0.022, 0.022, 0.95, gold, Vector3(0, 0.25, 0), Vector3.ZERO, 12)
			Gfx.tube(n, [Vector3(-0.15, 0.88, 0), Vector3(-0.13, 0.72, 0), Vector3(0, 0.68, 0), Vector3(0.13, 0.72, 0), Vector3(0.15, 0.88, 0)], 0.022, gold)
			for x in [-0.15, 0.0, 0.15]:
				Gfx.lathe(n, [Vector2(0.04, 0.0), Vector2(0.03, 0.08), Vector2(0.0, 0.16)], gold, Vector3(x, 0.88 if x != 0.0 else 0.72, 0), Vector3.ZERO, Vector3.ONE, 12, 2)
			Gfx.sphere(n, 0.045, Gfx.glass("#5cf2ff", 0.8), Vector3(0, 0.66, 0))
		"sword":
			_sword(n, Gfx.mat("#e8eef6", 0.12, 0.9, 0.35), GOLD(), M("#3b2a5a", 0.6), 0.9)
			Gfx.sphere(n, 0.03, Gfx.mat("#e63946", 0.05, 0.2), Vector3(0, 0.1, 0.035), Vector3(1, 1, 0.5))
		"laser":
			Gfx.cyl(n, 0.036, 0.036, 0.24, M("#3a3f52", 0.3, 0.8), Vector3(0, 0.0, 0), Vector3.ZERO, 16)
			for k in 3:
				Gfx.cyl(n, 0.04, 0.04, 0.015, STEEL(), Vector3(0, -0.07 + k * 0.05, 0), Vector3.ZERO, 16)
			Gfx.sphere(n, 0.012, G("#ff4d6d", 3.0), Vector3(0, 0.06, 0.035))
			Gfx.capsule(n, 0.028, 0.9, G("#ffffff", 3.0), Vector3(0, 0.57, 0))
			Gfx.capsule(n, 0.05, 0.95, Gfx.unshaded(Color(0.3, 0.9, 1, 0.45), true), Vector3(0, 0.57, 0))
			Gfx.capsule(n, 0.09, 1.0, Gfx.unshaded(Color(0.3, 0.9, 1, 0.15), true), Vector3(0, 0.57, 0))
		"firesword":
			_sword(n, G("#ff7a1a", 2.2), M("#3a1f1f", 0.5, 0.6), M("#1f1f2a", 0.6), 0.9)
			for i in 6:
				var t := i / 5.0
				Gfx.puffy(n, _flame_pts(0.08 * (1.0 - t * 0.5)), 0.02, G("#ffd23f" if i % 2 else "#ff4d1a", 2.5), Vector3(0.05 * (1 if i % 2 else -1), 0.25 + t * 0.7, 0.0), Vector3(0, 0, 10 * (1 if i % 2 else -1)))
			Gfx.capsule(n, 0.09, 0.85, Gfx.unshaded(Color(1, 0.5, 0.1, 0.2), true), Vector3(0, 0.6, 0))
		"crystal":
			_sword(n, Gfx.glass("#8fe8ff", 0.65), M("#c77dff", 0.2, 0.6), M("#e8eef8", 0.3, 0.8), 0.95)
			for i in 4:
				Gfx.puffy(n, Gfx.star_pts(0.02), 0.008, G("#ffffff", 3.0), Vector3(cos(i * 1.7) * 0.06, 0.4 + i * 0.15, 0.03))
			Gfx.sphere(n, 0.04, Gfx.glass("#c77dff", 0.8), Vector3(0, -0.12, 0), Vector3.ONE, Vector3.ZERO, 8)


static func _sword(n: Node3D, blade: Material, guard: Material, grip: Material, length: float) -> void:
	Gfx.cyl(n, 0.026, 0.026, 0.18, grip, Vector3(0, 0.0, 0), Vector3.ZERO, 12)
	for k in 3:
		Gfx.torus(n, 0.022, 0.032, grip, Vector3(0, -0.06 + k * 0.05, 0))
	Gfx.sphere(n, 0.042, guard, Vector3(0, -0.11, 0))
	Gfx.puffy(n, Gfx.smooth_pts([Vector2(-0.15, 0.0), Vector2(-0.06, 0.03), Vector2(0, 0.025), Vector2(0.06, 0.03), Vector2(0.15, 0.0), Vector2(0.06, -0.025), Vector2(0, -0.02), Vector2(-0.06, -0.025)], 4), 0.06, guard, Vector3(0, 0.11, 0))
	var pts := PackedVector2Array([Vector2(-0.055, 0), Vector2(0.055, 0), Vector2(0.05, length - 0.14), Vector2(0.03, length - 0.06), Vector2(0, length), Vector2(-0.03, length - 0.06), Vector2(-0.05, length - 0.14)])
	Gfx.puffy(n, pts, 0.035, blade, Vector3(0, 0.13, 0))


static func _umbrella_canopy(canopy: Node3D) -> void:
	# Eight panels, alternating colours, slightly scalloped.
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var rings := 6
		for r in rings:
			var t0 := float(r) / rings
			var t1 := float(r + 1) / rings
			for k in 6:
				var b0 := lerpf(a0, a1, k / 6.0)
				var b1 := lerpf(a0, a1, (k + 1) / 6.0)
				var quad := [_canopy_pt(t0, b0, a0, a1), _canopy_pt(t1, b0, a0, a1), _canopy_pt(t0, b1, a0, a1), _canopy_pt(t0, b1, a0, a1), _canopy_pt(t1, b0, a0, a1), _canopy_pt(t1, b1, a0, a1)]
				for v in quad:
					st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := M("#ff5a5a" if i % 2 == 0 else "#ffffff", 0.55)
		var md: StandardMaterial3D = m.duplicate()
		md.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = md
		canopy.add_child(mi)


static func _canopy_pt(t: float, b: float, a0: float, a1: float) -> Vector3:
	var mid := (a0 + a1) / 2.0
	var r := t * 0.58 * (1.0 - 0.06 * pow(absf(b - mid) / ((a1 - a0) / 2.0), 2.0) * t)
	var y := 0.13 * (1.0 - t * t) - 0.04 * t
	return Vector3(cos(b) * r, y, sin(b) * r)


# ------------------------------------------------------------------ back (origin: middle of the back; +z points out of the back)

static func _wing(parent: Node3D, outline: Array, mat: Material, side: int, pos: Vector3, tilt := 15.0, thick := 0.04) -> MeshInstance3D:
	var pts := Gfx.smooth_pts(outline, 6)
	if side < 0:
		pts = _mirror(pts)
	var w := Gfx.puffy(parent, pts, thick, mat, pos, Vector3(0, tilt * side, 0))
	w.name = "WingL" if side < 0 else "WingR"
	return w


static func _back(n: Node3D, id: String) -> void:
	match id:
		"backpack":
			var blue := M("#3f8cff", 0.75)
			Gfx.rbox(n, Vector3(0.5, 0.56, 0.26), blue, Vector3(0, 0, -0.08), Vector3.ZERO, 0.75)
			Gfx.rbox(n, Vector3(0.36, 0.24, 0.12), M("#2f6fe0", 0.75), Vector3(0, -0.1, -0.22), Vector3.ZERO, 0.8)
			Gfx.rbox(n, Vector3(0.52, 0.12, 0.28), M("#ffd23f", 0.7), Vector3(0, 0.22, -0.08), Vector3.ZERO, 0.8)
			Gfx.puffy(n, Gfx.star_pts(0.05), 0.02, M("#ffffff", 0.5), Vector3(0, -0.08, -0.285), Vector3(0, 180, 0))
			for s in [-1, 1]:
				Gfx.tube(n, [Vector3(0.17 * s, 0.24, 0.0), Vector3(0.2 * s, 0.3, 0.12), Vector3(0.21 * s, 0.26, 0.22)], 0.035, M("#2f6fe0", 0.7))
		"bee":
			var m := Shaders.material(GLASS_WING, {"a": Color("#e6f7ff"), "b": Color("#4fa8ff"), "alpha": 0.75})
			for s in [-1, 1]:
				var w := _wing(n, [Vector2(0.03, 0.03), Vector2(0.2, 0.3), Vector2(0.38, 0.3), Vector2(0.36, 0.1), Vector2(0.1, -0.02)], m, s, Vector3(0, 0.12, -0.04), 20, 0.02)
				w.name = "FlapL" if s < 0 else "FlapR"
				var w2 := _wing(n, [Vector2(0.03, -0.01), Vector2(0.2, -0.05), Vector2(0.24, -0.18), Vector2(0.08, -0.12)], m, s, Vector3(0, 0.1, -0.05), 20, 0.02)
				w2.name = "FlapL" if s < 0 else "FlapR"
		"turtle":
			var shell := Gfx.node(n, Vector3(0, 0.0, -0.06))
			Gfx.sphere(shell, 0.42, Shaders.material(SHELL, {}), Vector3(0, 0, 0), Vector3(1.0, 1.05, 0.55), Vector3.ZERO, 40)
			Gfx.torus(shell, 0.38, 0.44, M("#e8c46a", 0.7), Vector3(0, 0, 0.0), Vector3(90, 0, 0), Vector3(1, 0.6, 1.05))
		"cape":
			var red := M("#e63946", 0.75)
			var pts := Gfx.smooth_pts([Vector2(-0.26, 0.26), Vector2(0.26, 0.26), Vector2(0.44, -0.5), Vector2(0.28, -0.6), Vector2(0.12, -0.55), Vector2(0, -0.62), Vector2(-0.12, -0.55), Vector2(-0.28, -0.6), Vector2(-0.44, -0.5)], 5)
			var c := Gfx.puffy(n, pts, 0.035, red, Vector3(0, 0.0, -0.15), Vector3(12, 0, 0), Vector3(0.95, 0.82, 1))
			c.name = "Cape"
			Gfx.puffy(c, Gfx.star_pts(0.11), 0.03, GOLD(), Vector3(0, -0.1, -0.03), Vector3(0, 180, 0))
			for s in [-1, 1]:
				Gfx.sphere(n, 0.045, GOLD(), Vector3(0.2 * s, 0.18, -0.15))
		"butterfly":
			var m := Shaders.material(GRADIENT_WING, {"a": Color("#ff7ad9"), "b": Color("#7a5cff")})
			for s in [-1, 1]:
				_wing(n, [Vector2(0.04, 0.04), Vector2(0.28, 0.42), Vector2(0.56, 0.4), Vector2(0.52, 0.08), Vector2(0.14, -0.02)], m, s, Vector3(0, 0.05, -0.05))
				var low := _wing(n, [Vector2(0.04, -0.02), Vector2(0.34, -0.1), Vector2(0.38, -0.36), Vector2(0.14, -0.3)], m, s, Vector3(0, 0.05, -0.06))
				low.name = "WingL" if s < 0 else "WingR"
				Gfx.sphere(n, 0.05, M("#ffffff", 0.4), Vector3(0.36 * s, 0.25, -0.1), Vector3(1, 1, 0.4))
		"fairy":
			var m := Shaders.material(GLASS_WING, {"a": Color("#8ff5e0"), "b": Color("#9b6bff"), "alpha": 0.78})
			for s in [-1, 1]:
				_wing(n, [Vector2(0.03, 0.05), Vector2(0.14, 0.45), Vector2(0.3, 0.62), Vector2(0.36, 0.45), Vector2(0.18, 0.06)], m, s, Vector3(0, 0.08, -0.05), 22, 0.02)
				_wing(n, [Vector2(0.03, -0.01), Vector2(0.3, -0.06), Vector2(0.4, -0.25), Vector2(0.15, -0.2)], m, s, Vector3(0, 0.06, -0.06), 22, 0.02)
			for i in 6:
				Gfx.puffy(n, Gfx.star_pts(0.02), 0.008, G("#ffffff", 3.0), Vector3(cos(i * 1.9) * 0.4, 0.2 + sin(i * 1.3) * 0.25, -0.1))
		"angel":
			var m := Shaders.material(GRADIENT_WING, {"a": Color("#ffffff"), "b": Color("#a9c8ff")})
			var m2 := M("#ffffff", 0.6)
			for sd in [-1, 1]:
				var outline := [Vector2(0.04, 0.06), Vector2(0.3, 0.42), Vector2(0.62, 0.58), Vector2(0.74, 0.52), Vector2(0.66, 0.36), Vector2(0.7, 0.24), Vector2(0.58, 0.16), Vector2(0.6, 0.04), Vector2(0.46, -0.02), Vector2(0.44, -0.14), Vector2(0.3, -0.12), Vector2(0.24, -0.22), Vector2(0.12, -0.08)]
				var w := _wing(n, outline, m, sd, Vector3(0, 0.08, -0.04), 25, 0.05)
				var inner := [Vector2(0.06, 0.06), Vector2(0.3, 0.32), Vector2(0.5, 0.36), Vector2(0.46, 0.2), Vector2(0.3, 0.1), Vector2(0.14, -0.02)]
				var pts := Gfx.smooth_pts(inner, 5)
				if sd < 0:
					pts = _mirror(pts)
				Gfx.puffy(w, pts, 0.03, m2, Vector3(0, 0.02, 0.03))
		"jetpack":
			var steel := STEEL()
			for s in [-1, 1]:
				Gfx.lathe(n, [Vector2(0.0, -0.28), Vector2(0.1, -0.27), Vector2(0.12, -0.2), Vector2(0.12, 0.15), Vector2(0.08, 0.27), Vector2(0.0, 0.3)], steel, Vector3(0.15 * s, 0.0, -0.12), Vector3.ZERO, Vector3.ONE, 24, 3)
				Gfx.lathe(n, [Vector2(0.05, 0.0), Vector2(0.08, -0.08), Vector2(0.085, -0.1)], M("#3a3f52", 0.4, 0.6), Vector3(0.15 * s, -0.27, -0.12), Vector3.ZERO, Vector3.ONE, 20, 1)
				Gfx.torus(n, 0.115, 0.13, M("#e63946", 0.5), Vector3(0.15 * s, 0.08, -0.12))
				var flame := Gfx.node(n, Vector3(0.15 * s, -0.38, -0.12))
				flame.name = "Flame%d" % s
				Gfx.lathe(flame, [Vector2(0.07, 0.0), Vector2(0.06, -0.12), Vector2(0.0, -0.28)], G("#ff9a2e", 3.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 16, 2)
				Gfx.lathe(flame, [Vector2(0.04, 0.0), Vector2(0.035, -0.08), Vector2(0.0, -0.17)], G("#fff2a8", 3.5), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, 12, 2)
			Gfx.rbox(n, Vector3(0.22, 0.32, 0.1), M("#e63946", 0.5), Vector3(0, 0.02, -0.08), Vector3.ZERO, 0.7)
			Gfx.sphere(n, 0.025, G("#5be37d", 2.5), Vector3(0, 0.1, -0.135))
		"dragonwings":
			var m := Shaders.material(GRADIENT_WING, {"a": Color("#57d98a"), "b": Color("#1f7a52")})
			for s in [-1, 1]:
				var w := _wing(n, [Vector2(0.05, 0.1), Vector2(0.28, 0.48), Vector2(0.72, 0.62), Vector2(0.62, 0.34), Vector2(0.72, 0.14), Vector2(0.5, 0.08), Vector2(0.56, -0.14), Vector2(0.28, -0.08)], m, s, Vector3(0, 0.05, -0.05), 25)
				for k in 3:
					var t := (k + 1) / 4.0
					Gfx.tube(w, [Vector3(0.05 * s, 0.1, 0.02), Vector3(lerpf(0.4, 0.62, t) * s, lerpf(0.55, -0.1, t), 0.02)], [0.018, 0.006], M("#1f7a52", 0.5), 6, 1)
		"phoenix":
			var m := Shaders.material(GRADIENT_WING, {"a": Color("#ffc23d"), "b": Color("#ff3d1f"), "glow": 0.45})
			for sd in [-1, 1]:
				var outline := [Vector2(0.04, 0.08), Vector2(0.3, 0.5), Vector2(0.55, 0.72), Vector2(0.62, 0.6), Vector2(0.82, 0.62), Vector2(0.74, 0.42), Vector2(0.9, 0.34), Vector2(0.66, 0.2), Vector2(0.78, 0.04), Vector2(0.5, 0.04), Vector2(0.54, -0.16), Vector2(0.3, -0.06), Vector2(0.2, -0.2), Vector2(0.12, -0.04)]
				var w := _wing(n, outline, m, sd, Vector3(0, 0.06, -0.04), 25, 0.05)
				for k in 4:
					var tip: Vector2 = [Vector2(0.55, 0.72), Vector2(0.82, 0.62), Vector2(0.9, 0.34), Vector2(0.78, 0.04)][k]
					Gfx.puffy(w, _flame_pts(0.14), 0.02, G("#ffd23f", 2.4), Vector3(tip.x * sd, tip.y - 0.04, 0.03), Vector3(0, 0, -40 * sd - k * 25 * sd))


# ------------------------------------------------------------------ pets (origin: on the ground, facing +z)

static func _pet(n: Node3D, id: String) -> void:
	var p := Gfx.node(n)
	p.name = "Pet"
	match id:
		"chick":
			var y := M("#ffd84a", 0.7)
			Gfx.sphere(p, 0.19, y, Vector3(0, 0.19, 0), Vector3(1, 1.02, 1))
			Gfx.lathe(p, [Vector2(0.03, 0.0), Vector2(0.0, 0.07)], M("#ff8a1f", 0.4), Vector3(0, 0.22, 0.18), Vector3(80, 0, 0), Vector3(1, 1, 0.7), 12, 1)
			_kawaii(p, 0.075, 0.27, 0.15, 0.03)
			for s in [-1, 1]:
				Gfx.sphere(p, 0.06, y, Vector3(0.18 * s, 0.17, -0.01), Vector3(0.45, 0.9, 1.3), Vector3(0, 0, 20 * s))
				Gfx.sphere(p, 0.035, M("#ff8a1f", 0.5), Vector3(0.07 * s, 0.01, 0.06), Vector3(1, 0.4, 1.4))
			Gfx.tube(p, [Vector3(0, 0.37, 0.0), Vector3(0.02, 0.43, 0.02), Vector3(-0.01, 0.46, 0.05)], [0.02, 0.015, 0.006], y)
		"bunny":
			var w := M("#fbf8f5", 0.8)
			Gfx.sphere(p, 0.19, w, Vector3(0, 0.19, 0), Vector3(1, 0.95, 1.05))
			for s in [-1, 1]:
				var ear := Gfx.node(p, Vector3(0.07 * s, 0.33, -0.02), Vector3(-10, 0, -14 * s))
				Gfx.capsule(ear, 0.05, 0.28, w, Vector3(0, 0.12, 0)).scale = Vector3(1, 1, 0.6)
				Gfx.capsule(ear, 0.026, 0.19, M("#ffb3c7", 0.7), Vector3(0, 0.13, 0.025)).scale = Vector3(1, 1, 0.4)
				Gfx.sphere(p, 0.05, w, Vector3(0.09 * s, 0.03, 0.12), Vector3(1, 0.6, 1.3))
			_kawaii(p, 0.075, 0.22, 0.16, 0.03)
			Gfx.sphere(p, 0.022, M("#ff7aa2", 0.4), Vector3(0, 0.17, 0.19), Vector3(1.2, 0.8, 1))
			var tail := Gfx.sphere(p, 0.07, w, Vector3(0, 0.12, -0.19))
			tail.name = "Tail"
		"cat":
			_cat(p, Color("#ff9f43"))
		"dog":
			var b := M("#d39b62", 0.75)
			var light := M("#f6dfc0", 0.8)
			Gfx.sphere(p, 0.17, b, Vector3(0, 0.15, -0.06), Vector3(1, 0.9, 1.2))
			Gfx.sphere(p, 0.17, b, Vector3(0, 0.35, 0.06))
			Gfx.sphere(p, 0.08, light, Vector3(0, 0.3, 0.19), Vector3(1.2, 0.85, 0.8))
			Gfx.sphere(p, 0.03, M("#2a1d18", 0.25), Vector3(0, 0.34, 0.255), Vector3(1.3, 1, 1))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.08, M("#8a5a33", 0.85), Vector3(0.15 * s, 0.36, 0.03), Vector3(0.45, 1.25, 0.8), Vector3(0, 0, 18 * s))
				Gfx.sphere(p, 0.05, b, Vector3(0.08 * s, 0.03, 0.06), Vector3(1, 0.6, 1.3))
			_kawaii(p, 0.08, 0.4, 0.2, 0.028)
			Gfx.sphere(p, 0.03, M("#ff7aa2", 0.5), Vector3(0, 0.255, 0.2), Vector3(1, 0.6, 0.6))
			var tail := Gfx.node(p, Vector3(0, 0.2, -0.24))
			tail.name = "Tail"
			Gfx.tube(tail, [Vector3(0, 0, 0), Vector3(0, 0.08, -0.05), Vector3(0, 0.15, -0.03)], [0.03, 0.025, 0.012], b)
		"fish":
			Gfx.lathe(p, [Vector2(0.0, 0.0), Vector2(0.14, 0.01), Vector2(0.22, 0.12), Vector2(0.23, 0.24), Vector2(0.16, 0.36), Vector2(0.15, 0.38)], Gfx.glass("#bfefff", 0.3), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 32, 3)
			Gfx.lathe(p, [Vector2(0.0, 0.01), Vector2(0.14, 0.02), Vector2(0.21, 0.12), Vector2(0.215, 0.26), Vector2(0.0, 0.26)], Gfx.mat(Color(0.3, 0.75, 1.0, 0.2), 0.1), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 32, 2)
			Gfx.lathe(p, [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.03), Vector2(0.0, 0.035)], M("#f2d38f", 0.9), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 24, 1)
			var fish := Gfx.node(p, Vector3(0.0, 0.15, 0.0))
			fish.name = "Tail"
			_fish(fish, Color("#ff8a2a"), 0.65)
			Gfx.puffy(p, _leaf_pts(0.1), 0.01, M("#3fb35b", 0.6), Vector3(0.08, 0.08, -0.06), Vector3(0, 30, 10))
		"owl":
			var br := M("#9b7a66", 0.8)
			Gfx.sphere(p, 0.21, br, Vector3(0, 0.23, 0), Vector3(1, 1.15, 0.95))
			Gfx.sphere(p, 0.15, M("#e8ddd4", 0.85), Vector3(0, 0.17, 0.08), Vector3(1, 1.1, 0.7))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.085, M("#fff8ee", 0.6), Vector3(0.085 * s, 0.32, 0.14), Vector3(1, 1, 0.5))
				Gfx.lathe(p, [Vector2(0.06, 0.0), Vector2(0.03, 0.08), Vector2(0.0, 0.12)], br, Vector3(0.13 * s, 0.44, 0.0), Vector3(0, 0, -25 * s), Vector3(1, 1, 0.6), 8, 1)
				Gfx.sphere(p, 0.07, br, Vector3(0.2 * s, 0.22, -0.02), Vector3(0.4, 1.1, 0.9))
				Gfx.sphere(p, 0.03, M("#ffb300", 0.5), Vector3(0.06 * s, 0.01, 0.08), Vector3(1, 0.5, 1.2))
			_kawaii(p, 0.085, 0.32, 0.19, 0.035, false)
			Gfx.lathe(p, [Vector2(0.025, 0.0), Vector2(0.0, 0.06)], M("#ffb300", 0.4), Vector3(0, 0.27, 0.2), Vector3(110, 0, 0), Vector3.ONE, 10, 1)
		"penguin":
			var black := M("#2a3247", 0.6)
			var white := M("#ffffff", 0.7)
			Gfx.lathe(p, [Vector2(0.0, 0.0), Vector2(0.16, 0.02), Vector2(0.2, 0.15), Vector2(0.18, 0.3), Vector2(0.12, 0.42), Vector2(0.0, 0.46)], black, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.92), 32, 3)
			Gfx.sphere(p, 0.14, white, Vector3(0, 0.15, 0.115), Vector3(1.0, 1.15, 0.55))
			Gfx.sphere(p, 0.1, white, Vector3(0, 0.33, 0.1), Vector3(1.2, 0.85, 0.55))
			_kawaii(p, 0.055, 0.34, 0.16, 0.026)
			Gfx.lathe(p, [Vector2(0.03, 0.0), Vector2(0.0, 0.06)], M("#ffa21f", 0.4), Vector3(0, 0.305, 0.17), Vector3(90, 0, 0), Vector3(1.3, 1, 0.7), 10, 1)
			for s in [-1, 1]:
				Gfx.sphere(p, 0.07, black, Vector3(0.19 * s, 0.2, 0.0), Vector3(0.3, 1.1, 0.7), Vector3(0, 0, 18 * s))
				Gfx.sphere(p, 0.045, M("#ffa21f", 0.5), Vector3(0.07 * s, 0.01, 0.07), Vector3(1, 0.4, 1.5))
			Gfx.torus(p, 0.155, 0.2, M("#ff4d6d", 0.8), Vector3(0, 0.255, 0.0), Vector3(8, 0, 0), Vector3(1, 1.3, 0.95))
		"fox":
			var o := M("#ff8a3d", 0.7)
			var w := M("#fff6ea", 0.8)
			Gfx.sphere(p, 0.16, o, Vector3(0, 0.15, -0.05), Vector3(1, 0.9, 1.25))
			Gfx.sphere(p, 0.16, o, Vector3(0, 0.36, 0.06), Vector3(1.05, 0.95, 1))
			Gfx.sphere(p, 0.1, w, Vector3(0, 0.3, 0.17), Vector3(1.1, 0.75, 0.75))
			Gfx.sphere(p, 0.025, M("#2a1d18", 0.25), Vector3(0, 0.33, 0.25))
			for s in [-1, 1]:
				var ear := Gfx.node(p, Vector3(0.1 * s, 0.5, 0.04), Vector3(0, 0, -18 * s))
				Gfx.lathe(ear, [Vector2(0.07, 0.0), Vector2(0.04, 0.08), Vector2(0.0, 0.14)], o, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.5), 10, 2)
				Gfx.lathe(ear, [Vector2(0.04, 0.0), Vector2(0.02, 0.06), Vector2(0.0, 0.09)], M("#3a2a2a", 0.7), Vector3(0, 0.02, 0.02), Vector3.ZERO, Vector3(1, 1, 0.3), 10, 2)
				Gfx.sphere(p, 0.05, M("#3a2a2a", 0.8), Vector3(0.08 * s, 0.03, 0.05), Vector3(1, 0.6, 1.3))
			_kawaii(p, 0.075, 0.4, 0.19, 0.027)
			var tail := Gfx.node(p, Vector3(0, 0.15, -0.22))
			tail.name = "Tail"
			Gfx.tube(tail, [Vector3(0, 0, 0), Vector3(0.06, 0.1, -0.12), Vector3(0.1, 0.24, -0.12), Vector3(0.08, 0.34, -0.08)], [0.05, 0.09, 0.08, 0.02], o)
			Gfx.sphere(tail, 0.05, w, Vector3(0.085, 0.31, -0.09))
		"panda":
			var w := M("#ffffff", 0.85)
			var bk := M("#2b2b36", 0.8)
			Gfx.sphere(p, 0.2, w, Vector3(0, 0.19, -0.03), Vector3(1, 0.95, 1.05))
			Gfx.sphere(p, 0.17, w, Vector3(0, 0.42, 0.06))
			for s in [-1, 1]:
				Gfx.sphere(p, 0.06, bk, Vector3(0.13 * s, 0.56, 0.03), Vector3(1, 1, 0.6))
				Gfx.sphere(p, 0.055, bk, Vector3(0.065 * s, 0.43, 0.18), Vector3(0.85, 1.1, 0.4), Vector3(0, 0, -25 * s))
				Gfx.sphere(p, 0.07, bk, Vector3(0.17 * s, 0.22, 0.06), Vector3(0.7, 1.1, 0.8))
				Gfx.sphere(p, 0.07, bk, Vector3(0.1 * s, 0.04, 0.08), Vector3(1, 0.6, 1.2))
			_kawaii(p, 0.065, 0.43, 0.215, 0.026, true, true)
			Gfx.sphere(p, 0.025, bk, Vector3(0, 0.38, 0.225), Vector3(1.3, 0.9, 1))
			Gfx.sphere(p, 0.03, M("#ff9ab5", 0.6), Vector3(0, 0.335, 0.225), Vector3(1.2, 0.6, 0.6))
		"robot":
			var white := M("#eef2f7", 0.35)
			Gfx.rbox(p, Vector3(0.3, 0.26, 0.26), white, Vector3(0, 0.17, 0), Vector3.ZERO, 0.7)
			Gfx.rbox(p, Vector3(0.36, 0.26, 0.28), white, Vector3(0, 0.44, 0), Vector3.ZERO, 0.75)
			Gfx.rbox(p, Vector3(0.28, 0.17, 0.02), Gfx.mat("#141a2c", 0.1, 0.3), Vector3(0, 0.44, 0.14), Vector3.ZERO, 0.8)
			for s in [-1, 1]:
				Gfx.capsule(p, 0.022, 0.07, G("#5cf2ff", 3.0), Vector3(0.06 * s, 0.45, 0.155), Vector3.ZERO)
				Gfx.sphere(p, 0.05, M("#4cc9f0", 0.4), Vector3(0.2 * s, 0.44, 0), Vector3(0.5, 1, 1))
				Gfx.sphere(p, 0.06, white, Vector3(0.19 * s, 0.17, 0.0), Vector3(0.6, 1.2, 0.8))
			Gfx.cyl(p, 0.012, 0.012, 0.12, STEEL(), Vector3(0, 0.62, 0), Vector3.ZERO, 8)
			Gfx.sphere(p, 0.035, G("#ff4d6d", 3.0), Vector3(0, 0.69, 0))
			Gfx.puffy(p, Gfx.heart_pts(0.05), 0.02, G("#ff4d8d", 2.0), Vector3(0, 0.2, 0.135))
		"unicornpet":
			var w := M("#ffffff", 0.65)
			Gfx.sphere(p, 0.17, w, Vector3(0, 0.26, -0.02), Vector3(1, 0.85, 1.3))
			for x in [-0.08, 0.08]:
				for z in [-0.13, 0.11]:
					Gfx.capsule(p, 0.038, 0.2, w, Vector3(x, 0.1, z))
					Gfx.sphere(p, 0.04, M("#c7a8ff", 0.4), Vector3(x, 0.02, z), Vector3(1, 0.6, 1))
			Gfx.sphere(p, 0.13, w, Vector3(0, 0.46, 0.17), Vector3(0.95, 1, 1.05))
			Gfx.sphere(p, 0.075, M("#ffe4f2", 0.6), Vector3(0, 0.41, 0.26), Vector3(1, 0.8, 0.8))
			var horn := []
			var radii := []
			for i in 7:
				var t := i / 6.0
				horn.append(Vector3(0, 0.56 + t * 0.15, 0.2 + t * 0.06))
				radii.append(lerpf(0.032, 0.004, t))
			Gfx.tube(p, horn, radii, Shaders.material(PEARL, {}))
			for i in 5:
				Gfx.sphere(p, 0.05, M(["#ff9ad5", "#a3d8ff", "#c7a8ff", "#a8ffcf", "#ffe08a"][i], 0.6), Vector3(0, 0.55 - i * 0.07, 0.09 - i * 0.055))
			_kawaii(p, 0.06, 0.48, 0.27, 0.026)
			var tail := Gfx.node(p, Vector3(0, 0.3, -0.22))
			tail.name = "Tail"
			Gfx.tube(tail, [Vector3(0, 0, 0), Vector3(0, -0.08, -0.08), Vector3(0, -0.2, -0.08)], [0.05, 0.045, 0.02], M("#c7a8ff", 0.6))
		"dragon":
			var g := M("#4bc27a", 0.5)
			Gfx.sphere(p, 0.19, g, Vector3(0, 0.2, -0.02), Vector3(1, 1, 1.1))
			Gfx.sphere(p, 0.13, M("#d6f5b8", 0.6), Vector3(0, 0.17, 0.1), Vector3(1, 1.1, 0.6))
			Gfx.sphere(p, 0.16, g, Vector3(0, 0.43, 0.08))
			Gfx.sphere(p, 0.09, g, Vector3(0, 0.38, 0.2), Vector3(1.1, 0.8, 0.9))
			for s in [-1, 1]:
				Gfx.lathe(p, [Vector2(0.03, 0.0), Vector2(0.0, 0.1)], M("#fff4e0", 0.4), Vector3(0.07 * s, 0.56, 0.04), Vector3(-15, 0, -18 * s), Vector3.ONE, 10, 1)
				_wing(p, [Vector2(0.05, 0.0), Vector2(0.2, 0.22), Vector2(0.34, 0.16), Vector2(0.3, 0.0), Vector2(0.15, -0.05)], M("#2f9a5c", 0.5), s, Vector3(0, 0.3, -0.08), 30, 0.025)
				Gfx.sphere(p, 0.012, M("#1d4030", 0.3), Vector3(0.035 * s, 0.4, 0.28))
				Gfx.sphere(p, 0.05, g, Vector3(0.09 * s, 0.03, 0.06), Vector3(1, 0.6, 1.3))
			for i in 4:
				Gfx.lathe(p, [Vector2(0.025, 0.0), Vector2(0.0, 0.05)], M("#ffd23f", 0.4), Vector3(0, 0.56 - i * 0.12, -0.02 - i * 0.07), Vector3(-20 - i * 20, 0, 0), Vector3.ONE, 8, 1)
			_kawaii(p, 0.07, 0.47, 0.2, 0.028)
			var tail := Gfx.node(p, Vector3(0, 0.15, -0.18))
			tail.name = "Tail"
			Gfx.tube(tail, [Vector3(0, 0, 0), Vector3(0, -0.05, -0.14), Vector3(0.08, -0.03, -0.26)], [0.07, 0.04, 0.012], g)


## The balls a pet is made of: [node transform] list, for placing its face on them.
static func _spheres(p: Node3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for c in p.get_children():
		if c is MeshInstance3D and c.mesh is SphereMesh:
			out.append(c.transform.scaled_local(Vector3.ONE * (c.mesh as SphereMesh).radius))
	return out


## Where a line going straight back at (x, y) meets the pet, facing out of its surface (z if it misses).
static func _front(balls: Array[Transform3D], x: float, y: float, z: float) -> Transform3D:
	var best := Vector3(x, y, z)
	var normal := Vector3(signf(x) * 0.3, 0, 1).normalized()
	var hit := false
	for t in balls:
		var inv := t.affine_inverse()
		var o := inv * Vector3(x, y, 1.0)
		var d := inv.basis * Vector3(0, 0, -1)
		var a := d.dot(d)
		var b := o.dot(d)
		var disc := b * b - a * (o.dot(o) - 1.0)
		if disc < 0.0:
			continue
		var k := (-b - sqrt(disc)) / a
		if not hit or 1.0 - k > best.z:
			hit = true
			best.z = 1.0 - k
			normal = (inv.basis.transposed() * (o + d * k)).normalized()
	return Transform3D(Basis.looking_at(normal, Vector3.UP, true), best)


## Big shiny pet eyes and rosy cheeks, like the avatar's.
static func _kawaii(p: Node3D, dx: float, y: float, z: float, r: float, blush := true, patches := false) -> void:
	var ink := Gfx.mat("#24182c", 0.1, 0.0, 0.0)
	var shine := Gfx.unshaded("#ffffff")
	var body := _spheres(p)
	r *= 1.12
	for s in [-1, 1]:
		var e := Gfx.node(p)
		e.transform = _front(body, dx * s, y, z)
		Gfx.sphere(e, 1.0, ink, Vector3.ZERO, Vector3(r * 0.85, r * 1.1, r * 0.5), Vector3.ZERO, 16)
		Gfx.sphere(e, 1.0, shine, Vector3(r * 0.3, r * 0.4, r * 0.42), Vector3(r * 0.32, r * 0.34, r * 0.14), Vector3.ZERO, 12)
		Gfx.sphere(e, 1.0, shine, Vector3(-r * 0.28, -r * 0.35, r * 0.42), Vector3(r * 0.15, r * 0.15, r * 0.08), Vector3.ZERO, 8)
		if blush:
			var b := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(r * 2.6, r * 1.5)
			b.mesh = q
			b.material_override = Avatar3D._blush_mat()
			var on := _front(body, (dx + r * 1.3) * s, y - r * 1.6, z - r * 0.4)
			b.transform = on.translated_local(Vector3(0, 0, 0.006))
			p.add_child(b)


static func _cat(p: Node3D, color: Color) -> void:
	var o := M(color, 0.75)
	var w := M("#fff6ea", 0.8)
	Gfx.sphere(p, 0.16, o, Vector3(0, 0.15, -0.05), Vector3(1, 0.9, 1.2))
	Gfx.sphere(p, 0.17, o, Vector3(0, 0.37, 0.06), Vector3(1.08, 0.95, 1))
	Gfx.sphere(p, 0.08, w, Vector3(0, 0.31, 0.18), Vector3(1.3, 0.8, 0.7))
	for s in [-1, 1]:
		var ear := Gfx.node(p, Vector3(0.1 * s, 0.5, 0.05), Vector3(0, 0, -16 * s))
		Gfx.lathe(ear, [Vector2(0.065, 0.0), Vector2(0.04, 0.06), Vector2(0.0, 0.11)], o, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.55), 10, 2)
		Gfx.lathe(ear, [Vector2(0.035, 0.0), Vector2(0.02, 0.04), Vector2(0.0, 0.07)], M("#ffb3c7", 0.7), Vector3(0, 0.01, 0.02), Vector3.ZERO, Vector3(1, 1, 0.3), 10, 2)
		for k in 2:
			Gfx.tube(p, [Vector3(0.05 * s, 0.31 + k * 0.025, 0.24), Vector3(0.16 * s, 0.32 + k * 0.04, 0.22)], 0.004, Gfx.unshaded("#ffffff"), 4, 1)
		Gfx.sphere(p, 0.045, w, Vector3(0.08 * s, 0.03, 0.06), Vector3(1, 0.6, 1.3))
	# Stripes on the head.
	for k in 3:
		Gfx.capsule(p, 0.012, 0.07, M(color.darkened(0.25), 0.8), Vector3(-0.03 + k * 0.03, 0.52, 0.1), Vector3(-30, 0, 0))
	Gfx.sphere(p, 0.022, M("#ff7aa2", 0.4), Vector3(0, 0.335, 0.235), Vector3(1.2, 0.8, 1))
	_kawaii(p, 0.08, 0.4, 0.19, 0.03)
	var tail := Gfx.node(p, Vector3(0, 0.15, -0.22))
	tail.name = "Tail"
	Gfx.tube(tail, [Vector3(0, 0, 0), Vector3(0.05, 0.15, -0.08), Vector3(0.12, 0.3, -0.04), Vector3(0.1, 0.38, 0.0)], [0.035, 0.032, 0.028, 0.02], o)


## Pet the house's cat uses too.
static func cat(color := Color("#ff9f43")) -> Node3D:
	var n := Node3D.new()
	_cat(n, color)
	return n


static func _fish(f: Node3D, color: Color, s: float) -> void:
	var o := M(color, 0.35)
	Gfx.sphere(f, 0.1 * s, o, Vector3.ZERO, Vector3(1.4, 1.0, 0.7))
	Gfx.puffy(f, Gfx.smooth_pts([Vector2(0, 0), Vector2(-0.1, 0.07), Vector2(-0.12, 0.0), Vector2(-0.1, -0.07)], 3), 0.02, o, Vector3(-0.12 * s, 0, 0), Vector3.ZERO, Vector3.ONE * s * 1.3)
	Gfx.sphere(f, 0.022 * s, Gfx.mat("#24182c", 0.1), Vector3(0.08 * s, 0.025 * s, 0.05 * s))
	Gfx.sphere(f, 0.008 * s, Gfx.unshaded("#ffffff"), Vector3(0.088 * s, 0.033 * s, 0.065 * s))


# ------------------------------------------------------------------ shapes

static func _leaf_pts(l: float) -> PackedVector2Array:
	return Gfx.smooth_pts([Vector2(0, 0), Vector2(l * 0.4, l * 0.22), Vector2(l, 0), Vector2(l * 0.4, -l * 0.22)], 4)


static func _flame_pts(l: float) -> PackedVector2Array:
	return Gfx.smooth_pts([Vector2(0, -l * 0.15), Vector2(l * 0.35, l * 0.1), Vector2(l * 0.15, l * 0.6), Vector2(0, l), Vector2(-l * 0.1, l * 0.55), Vector2(-l * 0.3, l * 0.1)], 4)


static func _bow_pts() -> PackedVector2Array:
	return Gfx.smooth_pts([Vector2(0, 0), Vector2(0.12, 0.08), Vector2(0.14, -0.06), Vector2(0, 0), Vector2(-0.14, -0.06), Vector2(-0.12, 0.08)], 3)


static func _mirror(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(pts.size() - 1, -1, -1):
		out.append(Vector2(-pts[i].x, pts[i].y))
	return out


static func _gold_edge(outline: PackedVector2Array, z: float, tilt: float) -> Array:
	var out := []
	var b := Basis.from_euler(Vector3(deg_to_rad(tilt), 0, 0))
	for i in range(0, outline.size(), 2):
		var p := outline[i]
		if p.y > 0.05:
			out.append(b * Vector3(p.x, p.y, 0.0) + Vector3(0, 0, z + 0.03))
	return out


# ------------------------------------------------------------------ shaders

const STRIPES := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
uniform float count = 5.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float s = step(0.5, fract(lp.y * count * 2.4 + atan(lp.z, lp.x) * 0.3));
	ALBEDO = mix(a, b, s);
	ROUGHNESS = 0.45;
}
"""

const KNIT := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 color : source_color;
uniform float ribs = 36.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.z, lp.x) * ribs / 6.2831;
	float v = abs(fract(a) - 0.5) * 2.0;
	float row = abs(fract(lp.y * 28.0 + abs(fract(a) - 0.5)) - 0.5);
	ALBEDO = color * (0.82 + 0.18 * v) * (0.9 + 0.1 * row);
	ROUGHNESS = 0.95;
}
"""

const STARRY := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 color : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void fragment() {
	vec3 c = floor(lp * 18.0);
	float st = step(0.94, h(c)) * smoothstep(0.35, 0.0, length(fract(lp * 18.0) - 0.5));
	ALBEDO = mix(color, vec3(1.0, 0.86, 0.3), st);
	EMISSION = vec3(1.0, 0.8, 0.3) * st * 1.5;
	ROUGHNESS = 0.6;
}
"""

const PEARL := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	vec3 base = vec3(1.0, 0.96, 0.82);
	vec3 irid = 0.5 + 0.5 * cos(6.2831 * (f * 0.9 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(base, irid, 0.35 * f);
	ROUGHNESS = 0.2;
	SPECULAR = 0.8;
	EMISSION = irid * f * 0.25;
}
"""

const SWIRL := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float r = length(lp.xy);
	float t = atan(lp.y, lp.x);
	float s = step(0.5, fract(r * 14.0 - t / 6.2831 * 2.0));
	ALBEDO = mix(a, b, s);
	ROUGHNESS = 0.15;
	SPECULAR = 0.7;
}
"""

const WAFFLE := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.z, lp.x) * 1.6;
	vec2 g = vec2(a + lp.y * 9.0, a - lp.y * 9.0);
	float line = min(abs(fract(g.x) - 0.5), abs(fract(g.y) - 0.5));
	ALBEDO = mix(vec3(0.72, 0.45, 0.2), vec3(0.93, 0.68, 0.38), smoothstep(0.03, 0.09, line));
	ROUGHNESS = 0.85;
}
"""

const SHELL := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xy * 3.2;
	vec2 hx = vec2(p.x * 1.1547, p.y + p.x * 0.57735);
	vec2 c = floor(hx);
	vec2 f = fract(hx);
	float d = min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y));
	ALBEDO = mix(vec3(0.33, 0.55, 0.25), vec3(0.55, 0.78, 0.38), smoothstep(0.03, 0.12, d));
	ROUGHNESS = 0.6;
}
"""

const GRADIENT_WING := """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
uniform float alpha = 1.0;
uniform float glow = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float t = smoothstep(0.0, 0.6, length(lp.xy));
	vec3 c = mix(a, b, t);
	ALBEDO = c;
	ROUGHNESS = 0.4;
	EMISSION = c * glow;
}
"""

## Same, see-through (fairy wings).
const GLASS_WING := """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled, depth_draw_always;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
uniform float alpha = 0.6;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float t = smoothstep(0.0, 0.5, length(lp.xy));
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	vec3 c = mix(a, b, t);
	c = mix(c, b * 0.7, f);
	ALBEDO = c;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	EMISSION = c * 0.12;
	ALPHA = mix(alpha, 1.0, f);
}
"""

## Cap in four coloured quarters.
const QUARTERS := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float q = floor((atan(lp.z, lp.x) + 3.14159) / 1.5708);
	vec3 cols[4] = vec3[](a, b, vec3(0.073, 0.584, 0.871), vec3(0.105, 0.768, 0.205));
	ALBEDO = cols[int(q) % 4];
	ROUGHNESS = 0.5;
}
"""
