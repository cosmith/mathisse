class_name Avatar3D
extends Node3D
## The child's character in 3D: a round, soft little creature in the child's colour (big shiny
## eyes, rosy cheeks, round ears, stubby arms and feet), wearing what was bought in the shop.
## Alive: breathes, bounces, blinks, looks around, wiggles its ears, smiles with its eyes when
## it cheers, jumps and spins.

const HEAD := Vector3(0, 1.0, 0)
const HAND := Vector3(0.55, 0.4, 0.14)
const BACK := Vector3(0, 0.5, -0.42)
const PET := Vector3(-0.92, 0, 0.3)
## Eyes: where they sit on the body (degrees around the centre of the body).
const EYE_YAW := 21.0
const EYE_PITCH := 6.0
## Body: a sphere of radius R, a little wider at the bottom (see Gfx.egg_mesh), centred at C
## (in the space of the "Squash" node, which stands 0.08 above the ground).
const R := 0.5
const C := Vector3(0, 0.5, 0)
const DEPTH_K := 0.93

const BODY_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 base : source_color = vec3(1.0, 0.56, 0.67);
uniform vec3 belly : source_color = vec3(1.0, 0.85, 0.88);
uniform vec3 shade : source_color = vec3(0.8, 0.35, 0.5);
uniform float belly_amount = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// Lighter on top, a little warmer and darker underneath, and a soft lighter belly.
	float g = smoothstep(-0.55, 0.45, lp.y);
	vec3 c = mix(shade, base, 0.45 + 0.55 * g);
	float b = smoothstep(0.27, 0.12, length(vec2(lp.x * 1.1, (lp.y + 0.2) * 1.0))) * smoothstep(0.1, 0.35, lp.z);
	c = mix(c, belly, b * 0.45 * belly_amount);
	ALBEDO = c;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	// Soft rim, as if lit from behind: reads like a plush / vinyl toy on every background.
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = mix(base, vec3(1.0), 0.35) * fr * 0.35;
	BACKLIGHT = base * 0.25;
}
"""

const BLUSH_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.42, 0.55, 0.65);
void fragment() {
	float d = length((UV - 0.5) * 2.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * smoothstep(1.0, 0.25, d);
}
"""

var avatar: Dictionary = {}
var idle := true
var _body_root: Node3D
var _squash: Node3D
var _face: Node3D
var _eyes: Array[Node3D] = []
var _eyes_open: Array[Node3D] = []
var _eyes_happy: Array[Node3D] = []
var _mouth_smile: Node3D
var _mouth_open: Node3D
var _ears: Array[Node3D] = []
var _arm_r: Node3D
var _arm_l: Node3D
var _anchors := {}
var _pet: Node3D
var _shadow: Node3D
var _t := 0.0
var _blink := 2.0
var _look := Vector2.ZERO
var _look_target := Vector2.ZERO
var _look_timer := 1.0
var _cheer := 0.0
var _jump := 0.0
var _wiggle := 0.0
var _wiggle_timer := 3.0
var _tilt := 0.0
var _tilt_target := 0.0


func _init(av: Dictionary = {}) -> void:
	_t = randf() * 10.0
	_blink = randf_range(0.5, 3.0)
	if not av.is_empty():
		set_avatar(av)


func set_avatar(av: Dictionary) -> void:
	avatar = av.duplicate(true)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_eyes.clear()
	_eyes_open.clear()
	_eyes_happy.clear()
	_ears.clear()
	_anchors.clear()
	_pet = null
	_build()


## A point on the surface of the body, from angles around its centre (degrees), plus the
## basis of the surface there (+Z out of the body), in the space of the "Squash" node.
static func surface(yaw: float, pitch: float, out := 0.0) -> Transform3D:
	var d := Vector3(sin(deg_to_rad(yaw)) * cos(deg_to_rad(pitch)), sin(deg_to_rad(pitch)), cos(deg_to_rad(yaw)) * cos(deg_to_rad(pitch)))
	var s := d * R
	var y := s.y
	var k := 1.0 + 0.16 * (0.5 - y) - 0.06 * pow(maxf(0.0, -y) * 2.0, 3.0)
	var p := Vector3(s.x * k, y, s.z * k * DEPTH_K)
	var n := Vector3(d.x / k, d.y + 0.08 * (d.x * d.x + d.z * d.z), d.z / (k * DEPTH_K)).normalized()
	p += n * out
	var b := Basis.looking_at(n, Vector3.UP, true)
	return Transform3D(b, C + p)


static func body_material(color: Color) -> ShaderMaterial:
	var key := "body|" + color.to_html()
	if Gfx._mats.has(key):
		return Gfx._mats[key]
	var m := Shaders.material(BODY_SHADER, {
		"base": color,
		"belly": color.lerp(Color("#fff6ec"), 0.55),
		"shade": Color.from_hsv(fposmod(color.h - 0.02, 1.0), minf(1.0, color.s * 1.15 + 0.05), color.v * 0.72),
	})
	Gfx._mats[key] = m
	return m


func _build() -> void:
	var color := Color(str(avatar.get("color", "#ff8fab")))
	var skin := body_material(color)
	var limb := Gfx.mat(color.lerp(Color.from_hsv(color.h, color.s, color.v * 0.8), 0.6), 0.55, 0.0, 0.3)
	var inner := Gfx.mat(color.lerp(Color("#ffc4d6"), 0.55), 0.6, 0.0, 0.1)
	_body_root = Gfx.node(self)
	_body_root.name = "Body"
	# Soft shadow blob under the feet (works on any ground, also over the UI backgrounds).
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.15)
	sh.mesh = q
	sh.rotation_degrees.x = -90
	sh.position.y = 0.006
	sh.material_override = _shadow_mat()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sh.name = "Shadow"
	add_child(sh)
	_shadow = sh
	# Feet: two little beans peeking out in front.
	for s in [-1, 1]:
		Gfx.sphere(_body_root, 0.13, limb, Vector3(0.19 * s, 0.065, 0.12), Vector3(1.0, 0.52, 1.3), Vector3(0, 12 * s, 0), 24)
	# Body.
	_squash = Gfx.node(_body_root, Vector3(0, 0.08, 0))
	_squash.name = "Squash"
	var body := MeshInstance3D.new()
	body.mesh = Gfx.egg_mesh()
	body.material_override = skin
	body.position = C
	body.scale = Vector3(1.0, 1.0, DEPTH_K)
	_squash.add_child(body)
	# Round ears on top (hidden under hats).
	var wear_head = avatar.get("head")
	var has_hat: bool = wear_head != null and str(wear_head) != ""
	for s in [-1, 1]:
		var ear := Gfx.node(_squash)
		ear.position = surface(46.0 * s, 50.0, -0.045).origin
		ear.rotation_degrees = Vector3(-12, 18 * s, -24 * s)
		Gfx.sphere(ear, 0.125, skin, Vector3(0, 0.03, 0), Vector3(1.0, 1.0, 0.6), Vector3.ZERO, 24)
		Gfx.sphere(ear, 0.075, inner, Vector3(0, 0.035, 0.055), Vector3(1.0, 1.0, 0.35), Vector3.ZERO, 20)
		ear.visible = not has_hat
		_ears.append(ear)
	# Stubby arms.
	_arm_l = Gfx.node(_squash, Vector3(-0.5, 0.33, 0.06))
	_arm_r = Gfx.node(_squash, Vector3(0.5, 0.33, 0.06))
	Gfx.sphere(_arm_l, 0.1, skin, Vector3(-0.02, -0.03, 0), Vector3(0.75, 1.1, 0.8), Vector3(0, 0, -30), 24)
	Gfx.sphere(_arm_r, 0.1, skin, Vector3(0.02, -0.03, 0), Vector3(0.75, 1.1, 0.8), Vector3(0, 0, 30), 24)
	# Face: everything on a pivot at the centre of the body, so looking around slides the
	# features over the surface.
	_face = Gfx.node(_squash, C)
	_face.name = "Face"
	var face_space := Gfx.node(_face, -C)
	var ink := Gfx.mat("#2b1d33", 0.12, 0.0, 0.0)
	ink.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var shine := Gfx.unshaded("#ffffff")
	for s in [-1, 1]:
		var eye := Gfx.node(face_space)
		eye.transform = surface(EYE_YAW * s, EYE_PITCH, -0.012)
		var open := Gfx.node(eye)
		Gfx.sphere(open, 1.0, ink, Vector3.ZERO, Vector3(0.082, 0.108, 0.04), Vector3.ZERO, 24)
		Gfx.sphere(open, 1.0, shine, Vector3(0.024, 0.036, 0.034), Vector3(0.03, 0.033, 0.012), Vector3.ZERO, 16)
		Gfx.sphere(open, 1.0, shine, Vector3(-0.022, -0.03, 0.034), Vector3(0.014, 0.014, 0.008), Vector3.ZERO, 12)
		# Happy eyes: two little arches "^ ^".
		var happy := Gfx.node(eye)
		var arch := []
		for i in 7:
			var a := lerpf(-1.25, 1.25, i / 6.0)
			arch.append(Vector3(sin(a) * 0.062, cos(a) * 0.05 - 0.02, 0.03 - absf(sin(a)) * 0.01))
		Gfx.tube(happy, arch, 0.016, ink, 8, 3)
		happy.visible = false
		_eyes.append(eye)
		_eyes_open.append(open)
		_eyes_happy.append(happy)
		# Rosy cheeks.
		var blush := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = Vector2(0.17, 0.1)
		blush.mesh = bq
		blush.material_override = _blush_mat()
		blush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blush.transform = surface(36.0 * s, -6.0, 0.006)
		face_space.add_child(blush)
	# Mouth: a small smile, or wide open when cheering.
	_mouth_smile = Gfx.node(face_space)
	var smile := []
	for i in 7:
		var a := lerpf(-1.0, 1.0, i / 6.0)
		var tr2 := surface(sin(a) * 7.0, -7.5 - cos(a) * 4.5 + 4.5, 0.01)
		smile.append(tr2.origin)
	Gfx.tube(_mouth_smile, smile, 0.021, ink, 8, 3)
	_mouth_open = Gfx.node(face_space)
	_mouth_open.transform = surface(0.0, -10.5, -0.012)
	var mouth_pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		mouth_pts.append(Vector2(cos(a) * 0.06, sin(a) * 0.055 + 0.012))
	Gfx.slab(_mouth_open, mouth_pts, 0.02, Gfx.mat("#5a1a33", 0.5, 0.0, 0.0), Vector3(0, 0, 0.012))
	var tongue := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		tongue.append(Vector2(cos(a) * 0.035, sin(a) * 0.022 - 0.022))
	Gfx.slab(_mouth_open, tongue, 0.02, Gfx.mat("#ff7a9a", 0.5, 0.0, 0.0), Vector3(0, 0, 0.016))
	_mouth_open.visible = false
	# Anchors for the items.
	_anchors.head = Gfx.node(_squash, HEAD - Vector3(0, 0.08, 0))
	var fa := Gfx.node(face_space)
	fa.transform = surface(0.0, EYE_PITCH, 0.0)
	fa.basis = Basis()
	_anchors.face = fa
	_anchors.hand = Gfx.node(_arm_r, Vector3(0.08, -0.08, 0.08))
	# Back items are modelled facing -z (away from the body), so no turn here.
	_anchors.back = Gfx.node(_squash, BACK - Vector3(0, 0.08, 0))
	_anchors.pet = Gfx.node(self, PET)
	for slot in ["back", "head", "face", "hand", "pet"]:
		var id = avatar.get(slot)
		if id != null and str(id) != "":
			var it := ItemArt.build(slot, str(id), color)
			_anchors[slot].add_child(it)
			if slot == "pet":
				_pet = it
	_set_shadows(self)


func _set_shadows(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and c.name != "Shadow":
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_set_shadows(c)


static var _shadow_m: ShaderMaterial
static func _shadow_mat() -> ShaderMaterial:
	if _shadow_m:
		return _shadow_m
	_shadow_m = Shaders.material("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.02, 0.04, 0.12);
	ALPHA = 0.3 * smoothstep(1.0, 0.15, d);
}
""")
	return _shadow_m


static var _blush_m: ShaderMaterial
static func _blush_mat() -> ShaderMaterial:
	if _blush_m == null:
		_blush_m = Shaders.material(BLUSH_SHADER)
	return _blush_m


## Happy bounce (right answer, purchase...).
func cheer() -> void:
	_cheer = 1.0


func jump() -> void:
	_jump = 1.0


func look_at_point(p: Vector2) -> void:
	_look_target = p.clamp(Vector2(-1, -1), Vector2(1, 1))
	_look_timer = 2.5


func _process(delta: float) -> void:
	_t += delta
	if _squash == null:
		return
	# Breathing, and a light bounce on the feet.
	var breathe := sin(_t * 2.4) * 0.022
	var sy := 1.0 + breathe
	var sxz := 1.0 - breathe * 0.7
	var y := 0.0
	var happy := false
	# Cheer: squash, hop, arms up, eyes smiling.
	if _cheer > 0.0:
		_cheer = maxf(0.0, _cheer - delta * 1.8)
		var k := 1.0 - _cheer
		happy = true
		y += maxf(0.0, sin(k * PI * 2.0)) * 0.2
		sy += sin(k * PI * 4.0) * 0.1 * _cheer
		sxz -= sin(k * PI * 4.0) * 0.07 * _cheer
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 2.0 + sin(_t * 18.0) * 0.25, 0.35)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -2.0 - sin(_t * 18.0) * 0.25, 0.35)
	else:
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.12 + 0.12 * sin(_t * 1.9), 0.12)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -0.12 - 0.12 * sin(_t * 1.9 + 1.0), 0.12)
	# What the hand holds stays upright (leaning a little outwards) when the arm goes up,
	# instead of turning with the arm into the body.
	var hand: Node3D = _anchors.get("hand")
	if hand:
		hand.rotation.z = -_arm_r.rotation.z * 1.1
	if _jump > 0.0:
		_jump = maxf(0.0, _jump - delta * 1.5)
		var k2 := 1.0 - _jump
		happy = true
		y += sin(k2 * PI) * 0.6
		sy += (0.12 * sin(k2 * PI * 2.0)) * _jump
		_body_root.rotation.y = ease(k2, -2.0) * TAU
	elif _cheer <= 0.0:
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, 0.0, 0.12)
	_squash.scale = Vector3(sxz, sy, sxz)
	_body_root.position.y = y
	# A little head tilt now and then.
	if randf() < delta * 0.25:
		_tilt_target = randf_range(-0.12, 0.12) if randf() < 0.6 else 0.0
	_tilt = lerpf(_tilt, _tilt_target, minf(1.0, delta * 4.0))
	_squash.rotation.z = _tilt * 0.5 + sin(_t * 1.3) * 0.02
	if _shadow:
		var s := 1.0 - clampf(y, 0.0, 1.0) * 0.55
		_shadow.scale = Vector3(s, s, s)
	# Eyes: blink, smile when happy.
	_blink -= delta
	var lid := 1.0
	if _blink < 0.13:
		lid = 0.08 if _blink > 0.0 else 1.0
		if _blink <= 0.0:
			_blink = randf_range(1.6, 4.2) if randf() < 0.85 else 0.25
	for i in _eyes.size():
		_eyes_open[i].visible = not happy
		_eyes_happy[i].visible = happy
		_eyes_open[i].scale.y = lerpf(_eyes_open[i].scale.y, lid, 0.65)
	_mouth_smile.visible = not happy
	_mouth_open.visible = happy
	# Look around: the face slides over the body.
	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = randf_range(1.2, 3.5)
		_look_target = Vector2(randf_range(-0.8, 0.8), randf_range(-0.4, 0.5)) if randf() < 0.65 else Vector2.ZERO
	_look = _look.lerp(_look_target, minf(1.0, delta * 6.0))
	_face.rotation = Vector3(-_look.y * 0.12, _look.x * 0.22, 0)
	# Ears wiggle now and then.
	_wiggle_timer -= delta
	if _wiggle_timer <= 0.0:
		_wiggle_timer = randf_range(2.5, 6.0)
		_wiggle = 1.0
	_wiggle = maxf(0.0, _wiggle - delta * 2.5)
	for i in _ears.size():
		var side := -1.0 if i == 0 else 1.0
		_ears[i].scale = Vector3.ONE * (1.0 + sin(_wiggle * PI * 3.0) * 0.08 * _wiggle)
		_ears[i].rotation.z = side * sin(_wiggle * PI * 4.0) * 0.18 * _wiggle
	# Wings, cape, jetpack flames, propellers...
	var back: Node3D = _anchors.get("back")
	if back and back.get_child_count():
		var it := back.get_child(0)
		for w in it.get_children():
			var nm := str(w.name)
			# Wing tips swept backwards (-z), flapping.
			if nm == "WingL":
				w.rotation.y = deg_to_rad(-15) - sin(_t * 3.0) * 0.25
			elif nm == "WingR":
				w.rotation.y = deg_to_rad(15) + sin(_t * 3.0) * 0.25
			elif nm == "FlapL":
				w.rotation.y = deg_to_rad(-20) - sin(_t * 22.0) * 0.35
			elif nm == "FlapR":
				w.rotation.y = deg_to_rad(20) + sin(_t * 22.0) * 0.35
			elif nm == "Cape":
				w.rotation.x = deg_to_rad(12) + sin(_t * 2.0) * 0.08
			elif nm.begins_with("Flame"):
				w.scale = Vector3.ONE * (0.8 + randf() * 0.4)
	var head: Node3D = _anchors.get("head")
	if head and head.get_child_count():
		var prop := head.get_child(0).find_child("Spin", true, false) as Node3D
		if prop:
			prop.rotation.y += delta * 9.0
		var halo := head.get_child(0).find_child("Float", true, false) as Node3D
		if halo:
			halo.position.y = 0.16 + sin(_t * 2.2) * 0.03
	if _pet:
		var pn := _pet.get_node_or_null("Pet") as Node3D
		if pn:
			pn.position.y = absf(sin(_t * 3.1)) * 0.06
			pn.rotation.y = 0.5 + sin(_t * 0.7) * 0.4
			var tail := pn.find_child("Tail", true, false) as Node3D
			if tail:
				tail.rotation.y = sin(_t * 8.0) * 0.5
