class_name Dev
## Development helpers, used only with command-line options (after "--"):
##   --seed=adult|kid|resume      replace the data with a sample player (never used on a phone)
##   --tour=a;b;c          visit screens one after the other and save a screenshot of each
##                         (each step: screen[:json args][@seconds][!action], see run_tour)
##   --shotdir=/tmp/shots  where the tour screenshots go
##   --timing              print how long each screen takes to build

static var timing := false


## A player that looks like a real one: some progress in every table, coins, a few items.
static func seed(kind: String) -> void:
	var adult := kind == "adult"
	var p := Store.new_profile("Corentin" if adult else "Sarah", "#f4a261" if adult else "#ff8fab", 18 if adult else 7)
	p.ops = {"add": true, "mul": true, "div": true}
	p.coins = 249 if adult else 1840
	p.bricks = 7
	p.house = 4
	p.owned = ["flower", "cap", "glasses", "lollipop", "backpack", "chick"]
	if not adult:
		p.avatar.head = "cap"
		p.avatar.hand = "lollipop"
		p.avatar.pet = "chick"
	var now := Clock.now_ms()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for op in ["add", "mul", "div"]:
		var depth: int = {"add": 34, "mul": 18, "div": 9}[op]
		var i := 0
		for f in Facts.all_of(op):
			if i >= depth:
				break
			var s := rng.randf_range(0.5, 30.0)
			p.cards[f.id] = {"s": s, "d": 5.0, "reps": rng.randi_range(1, 6), "lapses": 0, "last": now - 86400000.0, "due": now + (rng.randf_range(-1, 3) * 86400000.0)}
			i += 1
	Store.data.profiles = [p, Store.new_profile("Augustin", "#6ec6ff", 6), Store.new_profile("Léa", "#c77dff", 9)]
	Store.current_id = p.id
	if kind == "resume":
		# A game left midway, all games of the day used: it can still be finished.
		p.daily = {"day": Clock.day_key(), "ms": 138000, "games": 2, "left": 42000}
	if kind == "limit" or kind == "long" or kind == "many" or kind == "poor":
		p.age = 7
		p.name = "Marie-Charlotte" if kind != "poor" else "Sarah"
		p.ops = {"add": true, "mul": false, "div": false}
		if kind == "limit":
			p.daily = {"day": Clock.day_key(), "ms": 180000, "games": 2}
		if kind == "poor":
			p.coins = 0
			p.bricks = 0
			p.house = 0
		if kind == "many":
			var names := ["Augustin", "Léa", "Jean-Baptiste", "Zoé", "Maxime", "Inès", "Gabrielle"]
			for i in names.size():
				Store.data.profiles.append(Store.new_profile(names[i], Store.COLORS[i % 8], 6 + i))
		if kind == "long":
			p.avatar.head = "wizard"
			p.avatar.hand = "lollipop"
			p.avatar.pet = "chick"


## Visits the screens of the tour and saves a screenshot of each one.
## Step syntax: name[:{json args}][@wait seconds][!action]
## Actions: "choose" (home: open the world chooser), "tab=hand" (shop tab), "item=wand" (shop
## select), "stop=3" (path: open the 4th stop), "summary" (game: show the end screen),
## "pause" (game), "meshes=/tmp/m.json" (writes the 3D meshes, see tools/check_overlaps.py),
## "scroll=600" (scroll the first ScrollContainer by that much).
static func run_tour(main: Main, steps: Array, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var tree := main.get_tree()
	var n := 0
	for raw in steps:
		var step: String = raw
		var action := ""
		var wait := 2.5
		var args := {}
		if "!" in step:
			action = step.get_slice("!", 1)
			step = step.get_slice("!", 0)
		if "@" in step:
			wait = float(step.get_slice("@", 1))
			step = step.get_slice("@", 0)
		if ":" in step:
			args = JSON.parse_string(step.substr(step.find(":") + 1))
			step = step.get_slice(":", 0)
		main._busy = false
		if step == "gallery":
			_gallery(main, args)
			await tree.create_timer(wait).timeout
			await RenderingServer.frame_post_draw
			n += 1
			var gname := "%02d_gallery_%s_%s%s.png" % [n, args.get("slot", ""), args.get("kind", "item"), str(int(args.get("yaw", 0))) if args.has("yaw") else ""]
			main.get_viewport().get_texture().get_image().save_png(dir.path_join(gname))
			print("SHOT ", gname)
			continue
		if step == "warm":
			var tw := Time.get_ticks_msec()
			await Warmup.run(main)
			print("WARMUP %dms" % (Time.get_ticks_msec() - tw))
			continue
		if step != ".":
			var t0 := Time.get_ticks_usec()
			main.go(step, args, true)
			if timing:
				await _freeze(tree, step, t0)
			await tree.create_timer(0.3).timeout
		if action != "":
			_act(main.screen, action)
		await tree.create_timer(wait).timeout
		await RenderingServer.frame_post_draw
		n += 1
		var name := "%02d_%s%s.png" % [n, step.replace(".", "same"), ("_" + action.replace("=", "-").replace("/", "_")) if action != "" else ""]
		main.get_viewport().get_texture().get_image().save_png(dir.path_join(name))
		print("SHOT ", name)
		if timing:
			print("  draw calls %d, triangles %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	tree.quit()


## Prints how long the picture stood still while a screen opened: the time until its first
## frame, then the slowest of the next ones.
static func _freeze(tree: SceneTree, step: String, t0: int) -> void:
	await RenderingServer.frame_post_draw
	var t1 := Time.get_ticks_usec()
	var slow := 0
	var last := t1
	for i in 12:
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		slow = maxi(slow, t - last)
		last = t
	print("FREEZE %s first=%dms slowest next=%dms %s" % [step, (t1 - t0) / 1000, slow / 1000, pipelines()])


static var _pipes := [0, 0, 0, 0, 0]

## How many programs the graphics card had to be given since the last call. On a phone each one
## takes time: a screen that opens after the warm-up should need none.
static func pipelines() -> String:
	var now := []
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		now.append(int(Performance.get_monitor(m)))
	var s := "pipelines: canvas %d, mesh %d, surface %d, draw %d, special %d" % range(5).map(func(i): return now[i] - _pipes[i])
	_pipes = now
	return s


## All the items of a slot (or the avatar wearing each of them) on one screen.
static func _gallery(main: Main, args: Dictionary) -> void:
	main.fade.modulate.a = 0.0
	Portrait.use_baked = false
	if main.screen:
		main.screen.queue_free()
		main.screen = null
	for c in main.ui_root.get_children():
		c.queue_free()
	for c in main.stage_root.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("#e9eef7")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.ui_root.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = int(args.get("cols", 4))
	grid.position = Vector2(8, 8)
	bg.add_child(grid)
	var kind: String = args.get("kind", "item")
	var size: int = int(args.get("size", 170))
	for it in Items.of_slot(args.get("slot", "head")):
		var v := VBoxContainer.new()
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(size, size)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		v.add_child(pic)
		v.add_child(UI.label(it.id, 18))
		grid.add_child(v)
		if kind == "wear":
			var av := {"color": args.get("color", "#ff8fab"), "head": null, "face": null}
			av[it.slot] = it.id
			if args.has("yaw"):
				av["_yaw"] = float(args.yaw)
			Portrait.request("avatar", av, size, pic.set_texture)
		else:
			Portrait.request("item", {"slot": it.slot, "id": it.id}, size, pic.set_texture)


## Writes every visible mesh of the 3D stage (world positions) to a file, for
## tools/check_overlaps.py, which looks for things going through each other.
static func dump_meshes(main: Main, path: String) -> void:
	var out := []
	for n in main.stage_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var pts := PackedVector3Array()
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				for p in v:
					pts.append(mi.global_transform * p)
			else:
				for i in idx:
					pts.append(mi.global_transform * v[i])
		var flat := PackedFloat32Array()
		for p in pts:
			flat.append_array(PackedFloat32Array([p.x, p.y, p.z]))
		var mat := mi.material_override
		var flat_fx := mi.mesh is QuadMesh
		out.append({"path": str(main.stage_root.get_path_to(mi)), "mat": mat.get_instance_id() if mat else 0, "fx": flat_fx, "tris": Marshalls.raw_to_base64(flat.to_byte_array())})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("MESHES ", out.size(), " -> ", path)


static func _act(s: Screen, action: String) -> void:
	var key := action.get_slice("=", 0)
	var val := action.get_slice("=", 1)
	if key == "meshes":
		dump_meshes(s.main, val)
		return
	if key == "drag":
		_drag(s, float(val))
		return
	if s.has_method("dev_action"):
		s.dev_action(key, val)
		return
	match key:
		"scroll":
			var sc := _find(s, "ScrollContainer") as ScrollContainer
			if sc:
				sc.scroll_vertical = int(val)


static func _find(n: Node, cls: String) -> Node:
	for c in n.get_children():
		if c.is_class(cls):
			return c
		var r := _find(c, cls)
		if r:
			return r
	return null


## Simulates a finger dragging up by dy (UI units) in the middle of the first list of the
## screen, like on a phone, and prints how far the list scrolled.
static func _drag(s: Screen, dy: float) -> void:
	var sc := _find(s, "ScrollContainer") as ScrollContainer
	if sc == null:
		print("DRAG no list")
		return
	Input.emulate_touch_from_mouse = true
	var tree := s.get_tree()
	var vp := s.get_viewport()
	var to_screen := vp.get_screen_transform() * vp.get_canvas_transform()
	var start := sc.get_global_rect().get_center() + Vector2(0, dy / 2)
	var before := sc.scroll_vertical
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = to_screen * start
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await tree.process_frame
	var pos := start
	for i in 12:
		var mm := InputEventMouseMotion.new()
		var np := start - Vector2(0, dy * (i + 1) / 12.0)
		mm.position = to_screen * np
		mm.global_position = mm.position
		mm.relative = (to_screen * np) - (to_screen * pos)
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mm)
		pos = np
		await tree.process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to_screen * pos
	up.global_position = up.position
	Input.parse_input_event(up)
	await tree.process_frame
	var vb := sc.get_v_scroll_bar()
	print("DRAG from ", before, " to ", sc.scroll_vertical, " (max ", vb.max_value - vb.page, ") at ", start, " over ", vp.gui_get_hovered_control() if vp.has_method("gui_get_hovered_control") else "")
