class_name Portrait
extends Node
## Renders 3D pictures (avatars, shop items) into textures, one at a time, with a cache.
## Used where a live 3D view would be too costly: profile cards, the shop grid, lists.

static var _inst: Portrait
static var _cache := {}

var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D
var _queue: Array = []
var _busy := false


static func instance() -> Portrait:
	if _inst == null or not is_instance_valid(_inst):
		_inst = Portrait.new()
		_inst.name = "Portrait"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_inst)
	return _inst


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(256, 256)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#cfe6ff")
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	we.environment = e
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.5
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -140, 0)
	fill.light_energy = 0.6
	fill.light_color = Color("#bcd7ff")
	_vp.add_child(fill)
	_cam = Camera3D.new()
	_cam.fov = 30
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)


## kind: "avatar" (data: avatar dict), "item" (data: {slot, id, color}).
## cb receives a Texture2D.
static func request(kind: String, data: Dictionary, size: int, cb: Callable) -> void:
	var key := "%s|%s|%d" % [kind, JSON.stringify(data), size]
	if _cache.has(key):
		cb.call(_cache[key])
		return
	instance()._queue.append({"key": key, "kind": kind, "data": data, "size": size, "cb": cb})
	instance()._pump.call_deferred()


func _pump() -> void:
	if _busy or _queue.is_empty() or not is_inside_tree():
		return
	_busy = true
	var job: Dictionary = _queue.pop_front()
	if _cache.has(job.key):
		_deliver(job, _cache[job.key])
		_busy = false
		_pump.call_deferred()
		return
	for c in _holder.get_children():
		c.free()
	_vp.size = Vector2i(job.size, job.size)
	var target := Vector3(0, 0.62, 0)
	var dist := 3.4
	if job.kind == "bubble":
		var b := Bubble3D.new(job.data.theme, 195)
		b.set_fact("", 0, false)
		b.set_radius(1.0)
		b.set_process(false)
		_holder.add_child(b)
		target = Vector3.ZERO
		dist = 4.2 if job.data.theme != "sky" else 5.2
		if job.data.theme == "sky":
			target = Vector3(0, -0.4, 0)
	elif job.kind == "avatar":
		var a := Avatar3D.new(job.data)
		a.set_process(false)
		_holder.add_child(a)
		a.rotation_degrees.y = -12
		if job.data.get("pet") != null:
			target = Vector3(-0.25, 0.6, 0)
			dist = 4.0
		if job.data.get("back") in ["angel", "dragonwings", "phoenix"]:
			dist += 0.4
	else:
		var d: Dictionary = job.data
		if d.slot in ["head", "face", "back"]:
			var av := {"color": d.get("color", "#ff8fab"), "head": null, "face": null}
			av[d.slot] = d.id
			var a2 := Avatar3D.new(av)
			a2.set_process(false)
			_holder.add_child(a2)
			if d.slot == "back":
				a2.rotation_degrees.y = 160
				target = Vector3(0, 0.65, 0)
				dist = 3.6
			elif d.slot == "head":
				target = Vector3(0, 1.0, 0)
				dist = 2.6
				a2.rotation_degrees.y = -15
			else:
				target = Vector3(0, 0.62, 0)
				dist = 1.7
				a2.rotation_degrees.y = -12
		else:
			var it := ItemArt.build(d.slot, d.id)
			_holder.add_child(it)
			var aabb := _aabb(it)
			target = aabb.get_center()
			dist = maxf(aabb.size.length() * 2.1, 0.9)
			it.rotation_degrees.y = -25 if d.slot == "pet" else 0
			if d.slot == "hand":
				it.rotation_degrees = Vector3(0, -20, -25)
				aabb = _aabb(it)
				target = aabb.get_center()
	_cam.position = target + Vector3(0, 0.15, dist)
	_cam.look_at(target)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	var tex := ImageTexture.create_from_image(img)
	_cache[job.key] = tex
	_deliver(job, tex)
	_busy = false
	_pump.call_deferred()


func _deliver(job: Dictionary, tex: Texture2D) -> void:
	if job.cb.is_valid():
		job.cb.call(tex)


func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
