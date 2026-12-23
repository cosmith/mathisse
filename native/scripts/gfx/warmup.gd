class_name Warmup
## The graphics card needs a program (shader) for each kind of surface. Making them the first
## time a screen shows them froze the game for seconds on a phone. Two things avoid that:
## - `bake()` lists every kind of surface of the game in files, before the app is built: Godot
##   then puts the programs, ready to use, in the app (see "Shader Baker" in README.md);
## - `run()` draws every 3D scene once behind the logo when the app starts, so that the phone
##   has loaded them all before the first screen opens.

const DIR := "res://baked_shaders/"

## Everything met during the warm-up stays in memory: Godot forgets the program of a material
## when nothing uses it any more, and would have to load it again.
static var _keep: Array = []
static var ready := false


## The 3D scenes of the game: functions that each make one and return its root.
static func scenes(main: Main) -> Array[Callable]:
	var out: Array[Callable] = []
	for name in ["home", "path", "house", "shop"]:
		out.append(func(): return _screen(main, name))
	for theme in ["sea", "space", "sky", "volcano", "arctic"]:
		out.append(func(): return _world(theme))
	return out


## A made-up player who has a bit of everything: tables learned and locked, a full house.
static func _player() -> Dictionary:
	var p := Store.new_profile("", "#ff8fab", 7)
	p.house = Items.HOUSE_STAGES.size() - 1
	p.owned = []
	for n in Facts.TABLE_ORDER.slice(0, 3):
		for f in Facts.of_table("add", n):
			p.cards[f.id] = {"s": 60.0, "d": 5.0, "reps": 6, "lapses": 0, "last": Clock.now_ms(), "due": Clock.now_ms()}
	return p


static func _screen(main: Main, name: String) -> Node3D:
	Store.stand_in = _player()
	var s: Screen = Main.SCREENS[name].new()
	s.main = main
	var root := s.make_stage()
	Store.stand_in = {}
	root.set_meta("screen", s)
	if name == "home":
		Shaders.puff(root, 0.5, Color.WHITE)
		Shaders.puff(root, 0.5, Color.WHITE, Vector3.ZERO, true)
	elif name == "shop":
		# Every item, in a row on the podium.
		for i in Items.ITEMS.size():
			var it: Dictionary = Items.ITEMS[i]
			var n := ItemArt.build(it.slot, it.id)
			n.scale = Vector3.ONE * 0.3
			n.position = Vector3((i % 8 - 3.5) * 0.3, 0.2 + (i / 8) * 0.3, 0.8)
			root.add_child(n)
	return root


static func _world(theme: String) -> Node3D:
	var w := GameWorld.make(theme)
	w.layout(0.15, 0.6, 0.5)
	for i in 2:
		var b := Bubble3D.new(theme, 200)
		b.set_fact("2 × 3", 6, i == 1)
		b.set_radius(0.8)
		b.position = w.field_point(0.3 + 0.4 * i, 0.5)
		w.add_child(b)
	# The effects need the scene to be on screen (see run).
	w.set_meta("effects", func():
		Fx.pop(w, w.field_point(0.5, 0.3), theme, 0.8)
		Fx.fizzle(w, w.field_point(0.5, 0.7), 0.8)
		Fx.confetti(w, w.field_point(0.5, 0.1)))
	return w


static func _show(main: Main, root: Node3D) -> void:
	main.stage_root.add_child(root)
	if root.has_meta("effects"):
		(root.get_meta("effects") as Callable).call()
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		# Everything is drawn, even what the camera does not see.
		g.extra_cull_margin = 16384.0
		g.layers = 1


## Prepares everything under what is on screen. `progress` gets 0..1.
static func run(main: Main, progress := Callable()) -> void:
	if ready:
		return
	var tree := main.get_tree()
	var t0 := Time.get_ticks_msec()
	# First all the scenes at once, not drawn (on no layer): the phone starts working on all of
	# their surfaces in the background, on all of its cores.
	var roots: Array[Node3D] = []
	var makers := scenes(main)
	var steps := makers.size() * 2.0
	for make in makers:
		var t1 := Time.get_ticks_msec()
		var root: Node3D = make.call()
		var t2 := Time.get_ticks_msec()
		for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			g.layers = 0
		main.stage_root.add_child(root)
		roots.append(root)
		if progress.is_valid():
			progress.call(roots.size() / steps)
		await tree.process_frame
		await RenderingServer.frame_post_draw
		if Dev.timing:
			print("WARM built %d in %dms, given to the renderer in %dms" % [roots.size() - 1, t2 - t1, Time.get_ticks_msec() - t2])
	for root in roots:
		main.stage_root.remove_child(root)
	if Dev.timing:
		print("WARM prepared %dms %s" % [Time.get_ticks_msec() - t0, Dev.pipelines()])
	# Then each one is really drawn, with its own light, for two frames.
	for i in roots.size():
		var root := roots[i]
		_show(main, root)
		await tree.process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		for m in _materials(root):
			if m not in _keep:
				_keep.append(m)
		if root.has_meta("screen"):
			(root.get_meta("screen") as Node).queue_free()
		root.queue_free()
		if progress.is_valid():
			progress.call((roots.size() + i + 1) / steps)
		if Dev.timing:
			print("WARM %d %dms %s" % [i, Time.get_ticks_msec() - t0, Dev.pipelines()])
	await tree.process_frame
	ready = true


static func _materials(root: Node) -> Array:
	var seen := {}
	for n in root.find_children("*", "", true, false):
		if n is WorldEnvironment:
			var sky: Sky = n.environment.sky
			if sky:
				seen[sky.sky_material] = true
		if not n is GeometryInstance3D:
			continue
		seen[n.material_override] = true
		seen[n.material_overlay] = true
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = n.mesh
			for i in n.get_surface_override_material_count():
				seen[n.get_surface_override_material(i)] = true
		elif n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh if n.multimesh else null
		elif n is CPUParticles3D:
			mesh = n.mesh
		if mesh:
			for i in mesh.get_surface_count():
				seen[mesh.surface_get_material(i)] = true
	return seen.keys().filter(func(m): return m != null)


## Development: writes one material file for each program the game uses, and a scene with the
## kinds of 3D text, to res://baked_shaders/. Run just before exporting the app.
static func bake(main: Main) -> void:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	var tree := main.get_tree()
	var mats := {}
	var texts := {}
	for make in scenes(main):
		var root: Node3D = make.call()
		_show(main, root)
		await tree.process_frame
		await tree.process_frame
		for m in _materials(root):
			mats[_kind(m)] = m
		for l: Label3D in root.find_children("*", "Label3D", true, false):
			texts["%s|%s|%s|%s|%s" % [l.no_depth_test, l.double_sided, l.shaded, l.billboard, l.texture_filter]] = l.duplicate()
		root.queue_free()
		await tree.process_frame
	for m in [Shaders.material(Shaders.HOLO), Portrait.sky_material()]:
		mats[_kind(m)] = m
	var i := 0
	for m in mats.values():
		var out: Material
		if m is ShaderMaterial:
			# Only the code matters, not the colours and textures.
			out = ShaderMaterial.new()
			out.shader = Shader.new()
			out.shader.code = m.shader.code
		else:
			out = m.duplicate()
		var err := ResourceSaver.save(out, DIR + "m%03d.tres" % i)
		if err != OK:
			push_error("bake: %s" % error_string(err))
		i += 1
	var holder := Node3D.new()
	for l: Label3D in texts.values():
		l.font = null
		l.text = "1"
		holder.add_child(l)
		l.owner = holder
	var scene := PackedScene.new()
	scene.pack(holder)
	ResourceSaver.save(scene, DIR + "texts.tscn")
	holder.free()
	print("BAKED %d materials, %d kinds of text" % [i, texts.size()])
	# Godot sometimes hangs when it quits with a software graphics card, as on the build machine.
	OS.kill(OS.get_process_id())


## Two materials with the same key use the same program.
static func _kind(m: Material) -> String:
	if m is ShaderMaterial:
		return str(m.shader.code.hash())
	var parts := [m.get_class()]
	for p in m.get_property_list():
		if not p.usage & PROPERTY_USAGE_STORAGE or p.name in ["render_priority", "resource_name"]:
			continue
		match p.type:
			TYPE_BOOL, TYPE_INT:
				parts.append(m.get(p.name))
			TYPE_OBJECT:
				parts.append(m.get(p.name) != null)
	return str(parts)
