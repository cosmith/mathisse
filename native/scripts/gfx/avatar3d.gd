class_name Avatar3D
extends Node3D
## The child's character in 3D: a round, soft creature in the child's colour, with what they
## bought in the shop. Alive: breathes, blinks, looks around, cheers and jumps.

const HEAD := Vector3(0, 1.03, 0)
const FACE := Vector3(0, 0.68, 0.42)
const HAND := Vector3(0.55, 0.4, 0.14)
const BACK := Vector3(0, 0.55, -0.4)
const PET := Vector3(-0.78, 0, 0.25)

var avatar: Dictionary = {}
var idle := true
var _body_root: Node3D
var _body: MeshInstance3D
var _eyes: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _arm_r: Node3D
var _arm_l: Node3D
var _anchors := {}
var _pet: Node3D
var _t := 0.0
var _blink := 2.0
var _look := Vector2.ZERO
var _look_target := Vector2.ZERO
var _look_timer := 1.0
var _cheer := 0.0
var _jump := 0.0


func _init(av: Dictionary = {}) -> void:
	_t = randf() * 10.0
	if not av.is_empty():
		set_avatar(av)


func set_avatar(av: Dictionary) -> void:
	avatar = av.duplicate(true)
	for c in get_children():
		c.queue_free()
	_eyes.clear()
	_pupils.clear()
	_anchors.clear()
	_build()


func _build() -> void:
	var color := Color(str(avatar.get("color", "#ff8fab")))
	var skin := Gfx.mat(color, 0.42, 0.0, 0.35)
	var dark := Gfx.mat(color.darkened(0.12), 0.5, 0.0, 0.3)
	_body_root = Gfx.node(self)
	_body_root.name = "Body"
	# Shadow blob under the feet (works on any ground, also over the UI backgrounds).
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	sh.mesh = q
	sh.rotation_degrees.x = -90
	sh.position.y = 0.005
	sh.material_override = _shadow_mat()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)
	sh.name = "Shadow"
	# Feet.
	for s in [-1, 1]:
		Gfx.sphere(_body_root, 0.14, dark, Vector3(0.2 * s, 0.07, 0.06), Vector3(1.0, 0.55, 1.25))
	# Body.
	var body_pivot := Gfx.node(_body_root, Vector3(0, 0.08, 0))
	body_pivot.name = "Squash"
	_body = MeshInstance3D.new()
	_body.mesh = Gfx.egg_mesh()
	_body.material_override = skin
	_body.position = Vector3(0, 0.5, 0)
	_body.scale = Vector3(1.0, 1.0, 0.93)
	body_pivot.add_child(_body)
	# Belly and a soft highlight.
	Gfx.sphere(body_pivot, 0.27, Gfx.mat(color.lightened(0.35), 0.5, 0.0, 0.2), Vector3(0, 0.27, 0.3), Vector3(1.0, 0.72, 0.42))
	# Arms.
	_arm_l = Gfx.node(body_pivot, Vector3(-0.47, 0.36, 0.05))
	_arm_r = Gfx.node(body_pivot, Vector3(0.47, 0.36, 0.05))
	Gfx.sphere(_arm_l, 0.11, skin, Vector3(-0.03, -0.04, 0), Vector3(0.7, 1.15, 0.75), Vector3(0, 0, -28))
	Gfx.sphere(_arm_r, 0.11, skin, Vector3(0.03, -0.04, 0), Vector3(0.7, 1.15, 0.75), Vector3(0, 0, 28))
	# Face.
	var face := Gfx.node(body_pivot, FACE - Vector3(0, 0.08, 0))
	face.name = "Face"
	var white := Gfx.mat("#ffffff", 0.2, 0.0, 0.0)
	var ink := Gfx.mat("#1d2233", 0.15, 0.0, 0.0)
	var shine := Gfx.unshaded("#ffffff")
	for s in [-1, 1]:
		var eye := Gfx.node(face, Vector3(0.14 * s, 0.0, -0.02), Vector3(0, 14 * s, 0))
		Gfx.sphere(eye, 0.105, white, Vector3.ZERO, Vector3(0.88, 1.0, 0.5))
		var pupil := Gfx.node(eye, Vector3(0, -0.005, 0.04))
		Gfx.sphere(pupil, 0.06, ink, Vector3.ZERO, Vector3(0.95, 1.05, 0.55))
		Gfx.sphere(pupil, 0.022, shine, Vector3(0.022, 0.025, 0.03))
		Gfx.sphere(pupil, 0.01, shine, Vector3(-0.02, -0.022, 0.03))
		_eyes.append(eye)
		_pupils.append(pupil)
		# Blush.
		Gfx.sphere(face, 0.065, Gfx.mat(Color(1.0, 0.36, 0.55, 0.45), 0.6, 0.0, 0.0), Vector3(0.25 * s, -0.13, -0.06), Vector3(1.0, 0.55, 0.3), Vector3(0, 28 * s, 0))
	# Smile.
	var smile := []
	for i in 7:
		var a := lerpf(-0.75, 0.75, i / 6.0)
		smile.append(Vector3(sin(a) * 0.09, -0.15 - cos(a) * 0.035 + 0.035, 0.01 - absf(sin(a)) * 0.02))
	Gfx.tube(face, smile, 0.016, ink, 8, 3)
	# Anchors for the items.
	_anchors.head = Gfx.node(body_pivot, HEAD - Vector3(0, 0.08, 0))
	_anchors.face = face
	_anchors.hand = Gfx.node(_arm_r, Vector3(0.08, -0.1, 0.08))
	_anchors.back = Gfx.node(body_pivot, BACK - Vector3(0, 0.08, 0), Vector3(0, 180, 0))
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


static var _shadow: ShaderMaterial
static func _shadow_mat() -> ShaderMaterial:
	if _shadow:
		return _shadow
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.02, 0.04, 0.12);
	ALPHA = 0.32 * smoothstep(1.0, 0.2, d);
}
"""
	_shadow = ShaderMaterial.new()
	_shadow.shader = sh
	return _shadow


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
	var squash := get_node_or_null("Body/Squash") as Node3D
	if squash == null:
		return
	# Breathing.
	var breathe := sin(_t * 2.2) * 0.018
	var sy := 1.0 + breathe
	var sxz := 1.0 - breathe * 0.6
	var y := 0.0
	# Cheer: a squash then a hop.
	if _cheer > 0.0:
		_cheer = maxf(0.0, _cheer - delta * 2.2)
		var k := 1.0 - _cheer
		y += sin(k * PI) * 0.22
		sy += sin(k * PI * 2.0) * 0.12 * _cheer
		sxz -= sin(k * PI * 2.0) * 0.08 * _cheer
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 2.2 * sin(k * PI), 0.4)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -2.2 * sin(k * PI), 0.4)
	else:
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.15 * sin(_t * 1.7), 0.1)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -0.15 * sin(_t * 1.7 + 1.0), 0.1)
	if _jump > 0.0:
		_jump = maxf(0.0, _jump - delta * 1.4)
		var k2 := 1.0 - _jump
		y += sin(k2 * PI) * 0.6
		_body_root.rotation.y = k2 * TAU
	elif _cheer <= 0.0:
		_body_root.rotation.y = lerpf(_body_root.rotation.y, 0.0, 0.1)
	squash.scale = Vector3(sxz, sy, sxz)
	_body_root.position.y = y
	var shadow := get_node_or_null("Shadow") as Node3D
	if shadow:
		var s := 1.0 - clampf(y, 0.0, 1.0) * 0.6
		shadow.scale = Vector3(s, s, s)
	# Blink.
	_blink -= delta
	var lid := 1.0
	if _blink < 0.12:
		lid = 0.1 if _blink > 0.0 else 1.0
		if _blink <= 0.0:
			_blink = randf_range(1.8, 4.5)
	for e in _eyes:
		e.scale.y = lerpf(e.scale.y, lid, 0.6)
	# Look around.
	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = randf_range(1.2, 3.5)
		_look_target = Vector2(randf_range(-0.8, 0.8), randf_range(-0.4, 0.5)) if randf() < 0.7 else Vector2.ZERO
	_look = _look.lerp(_look_target, minf(1.0, delta * 8.0))
	for p in _pupils:
		p.position = Vector3(_look.x * 0.03, -0.005 + _look.y * 0.025, 0.04)
	# Wings, cape, jetpack flames.
	var back: Node3D = _anchors.get("back")
	if back and back.get_child_count():
		var it := back.get_child(0)
		for w in it.get_children():
			if w.name == "WingL":
				w.rotation.y = deg_to_rad(15) + sin(_t * 3.0) * 0.25
			elif w.name == "WingR":
				w.rotation.y = deg_to_rad(-15) - sin(_t * 3.0) * 0.25
			elif w.name == "Cape":
				w.rotation.x = deg_to_rad(12) + sin(_t * 2.0) * 0.08
			elif str(w.name).begins_with("Flame"):
				w.scale = Vector3.ONE * (0.8 + randf() * 0.4)
	if _pet:
		var pn := _pet.get_node_or_null("Pet") as Node3D
		if pn:
			pn.position.y = absf(sin(_t * 3.1)) * 0.06
			pn.rotation.y = 0.5 + sin(_t * 0.7) * 0.4
