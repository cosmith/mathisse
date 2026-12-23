class_name Portrait
extends Node
## Renders 3D pictures (avatars, shop items) into textures, one at a time, with a cache.
## Used where a live 3D view would be too costly: profile cards, the shop grid, lists.

static var _inst: Portrait
static var _cache := {}
## Shop items are drawn ahead of time (assets/thumbs, made with --bake-thumbs): opening the
## shop renders nothing. Other pictures (players) are kept on disk once drawn.
const BAKED_DIR := "res://assets/thumbs/"
const DISK_DIR := "user://portraits/"
## Change when the look of avatars or items changes, so pictures on disk are redrawn.
const ART_VERSION := 6
static var use_baked := true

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
	# A soft sky for reflections (metal, glass), though the background stays transparent.
	var sky := Sky.new()
	sky.sky_material = sky_material()
	# Computed in full every time a picture is taken (a sky that is still being computed
	# leaves seams in the lighting of the first pictures).
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Linear, like the rest of the game (see Env).
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_hdr_threshold = 1.0
	e.glow_bloom = 0.0
	we.environment = e
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 1.0
	sun.light_color = Color("#fff4e6")
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -140, 0)
	fill.light_energy = 0.3
	fill.light_color = Color("#bcd7ff")
	_vp.add_child(fill)
	_cam = Camera3D.new()
	_cam.fov = 28
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)


static func sky_material() -> ProceduralSkyMaterial:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#8cc8ff")
	sm.sky_horizon_color = Color("#eaf6ff")
	sm.ground_bottom_color = Color("#6d7f99")
	sm.ground_horizon_color = Color("#d6e6f5")
	return sm


## kind: "avatar" (data: avatar dict), "item" (data: {slot, id}), "bubble" (data: {theme}).
## cb receives a Texture2D. Pass a method of the node that shows the picture (for instance
## texture_rect.set_texture): if that node is gone by then, the job is simply skipped.
static func request(kind: String, data: Dictionary, size: int, cb: Callable) -> void:
	var key := "%s|%s|%d" % [kind, JSON.stringify(data), size]
	if _cache.has(key):
		cb.call(_cache[key])
		return
	if kind == "item" and use_baked:
		var baked := BAKED_DIR + "%s.png" % str(data.get("id", ""))
		if ResourceLoader.exists(baked):
			var t: Texture2D = load(baked)
			_cache[key] = t
			cb.call(t)
			return
	var file := _disk_path(key)
	if FileAccess.file_exists(file):
		var img := Image.load_from_file(file)
		if img and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_cache[key] = tex
			cb.call(tex)
			return
	instance()._queue.append({"key": key, "kind": kind, "data": data, "size": size, "cb": cb})
	instance()._pump.call_deferred()


static func _disk_path(key: String) -> String:
	return DISK_DIR + ("%d|%s" % [ART_VERSION, key]).md5_text() + ".png"


func _pump() -> void:
	if _busy or not is_inside_tree():
		return
	# Jobs for pictures that are no longer on screen are dropped.
	while not _queue.is_empty() and not (_queue[0].cb as Callable).is_valid():
		_queue.pop_front()
	if _queue.is_empty():
		return
	_busy = true
	var job: Dictionary = _queue.pop_front()
	if _cache.has(job.key):
		_deliver(job, _cache[job.key])
		_busy = false
		_pump.call_deferred()
		return
	var tex: Texture2D = null
	for attempt in 3:
		_stage(job)
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 2 + attempt:
			await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if img and not _blank(img):
			tex = ImageTexture.create_from_image(img)
			if job.get("save_to", "") != "":
				img.save_png(job.save_to)
			elif use_baked:
				DirAccess.make_dir_recursive_absolute(DISK_DIR)
				img.save_png(_disk_path(job.key))
			break
	if tex:
		_cache[job.key] = tex
		_deliver(job, tex)
	_busy = false
	_pump.call_deferred()


## Draws every shop item into dir/<id>.png (development: --bake-thumbs=<dir>), then quits.
static func bake_all(dir: String) -> void:
	use_baked = false
	DirAccess.make_dir_recursive_absolute(dir)
	var p := instance()
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	var left := [0]
	for it in Items.ITEMS:
		left[0] += 1
		var path := dir.path_join("%s.png" % it.id)
		p._queue.append({"key": "bake|" + it.id, "kind": "item", "data": {"slot": it.slot, "id": it.id}, "size": 256, "save_to": path, "cb": func(_t): left[0] -= 1})
	p._pump.call_deferred()
	while left[0] > 0:
		await tree.process_frame
	print("BAKED ", Items.ITEMS.size(), " thumbnails in ", dir)
	tree.quit()


## True when nothing was drawn (fully transparent, or one flat colour).
func _blank(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	var first := img.get_pixel(w / 2, h / 2)
	var seen_alpha := false
	var differs := false
	for y in range(h / 8, h, h / 8):
		for x in range(w / 8, w, w / 8):
			var c := img.get_pixel(x, y)
			if c.a > 0.05:
				seen_alpha = true
			if not c.is_equal_approx(first):
				differs = true
	return not seen_alpha or not differs


func _stage(job: Dictionary) -> void:
	for c in _holder.get_children():
		_holder.remove_child(c)
		c.free()
	_vp.size = Vector2i(job.size, job.size)
	var target := Vector3(0, 0.62, 0)
	var dist := 3.4
	var tilt := 0.15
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
		var ad: Dictionary = job.data.duplicate()
		var yaw := float(ad.get("_yaw", -14.0))
		ad.erase("_yaw")
		var a := Avatar3D.new(ad)
		a.set_process(false)
		_holder.add_child(a)
		a.rotation_degrees.y = yaw
		var box := _aabb(a)
		target = box.get_center() + Vector3(0, 0.02, 0)
		dist = maxf(box.size.y, box.size.x * 0.95) * 2.15 + 0.3
	else:
		var d: Dictionary = job.data
		var it := ItemArt.build(d.slot, d.id, Color(str(d.get("color", "#ff8fab"))))
		it.set_process(false)
		_holder.add_child(it)
		match d.slot:
			"head":
				it.rotation_degrees = Vector3(12, -28, 0)
			"face":
				it.rotation_degrees = Vector3(4, -24, 0)
			"hand":
				it.rotation_degrees = Vector3(0, -25, -22)
			"back":
				it.rotation_degrees = Vector3(8, 155, 0)
			"pet":
				it.rotation_degrees = Vector3(0, -28, 0)
		var box := _aabb(it)
		target = box.get_center()
		var span := maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.9)
		dist = span / (2.0 * tan(deg_to_rad(_cam.fov * 0.5))) * 1.22 + box.size.z * 0.5
		tilt = 0.08
	_cam.position = target + Vector3(0, dist * tilt, dist)
	_cam.look_at(target)


func _deliver(job: Dictionary, tex: Texture2D) -> void:
	if job.cb.is_valid():
		job.cb.call(tex)


func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.name == "Shadow":
			continue
		var b := mi.global_transform * mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
