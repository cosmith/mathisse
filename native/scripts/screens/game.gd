extends Screen
## The game: calculations rise from the bottom of the world; type the answer to pop them.
## Same rules as the web version (src/screens/BubbleGame.tsx there): FSRS grades from the
## answer time, adaptive speed, relearning of misses, 1 coin per right answer plus combo
## bonuses (see combo_bonus), 1 brick every 5 right answers, 3 bricks per fact mastered (no
## more bricks once every island is built), 90 seconds of active play per game.

## No OK key: an answer is checked as soon as it is typed (a right answer pops its bubble,
## a wrong one shakes), so OK never did anything useful.
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
const NOUNS := {"sea": "bulles", "space": "astéroïdes", "sky": "ballons", "volcano": "boules de feu", "arctic": "cristaux"}
const PLAY_ICON := {"sea": "replay", "space": "replay", "sky": "replay", "volcano": "replay", "arctic": "replay"}

var world: GameWorld
var mascot: Avatar3D
var ops: Array = []
var wtheme := "sea"
var p: Dictionary
var tune: Dictionary
var skill := 0.3
var session := Scheduler.Session.new()
var plog: PlayLog
var bubbles: Array = [] # Dictionaries, see _spawn
var last_spawn := -99999.0
var last_resolve := 0.0
var key_n := 1
var paused := false
var pause_start := 0.0
var done := false
var typed := ""
var shaking := false
var active_ms := 0.0
var flushed_ms := 0.0
var time_up := false
var resumed := false # this game finishes one the child left midway
var unlocked_at_start: Array = []
var stats := {"points": 0, "coins": 0, "bonus": 0, "bricks": 0, "combo": 0, "best": 0, "missed": [], "mastered": []}
var clock := 0.0 # ms, game clock (performance.now() of the web version)

var _field: Control
var _answer: Label
var _answer_box: PanelContainer
var _time_fill: ProgressPair
var _time_left: Label
var _coins: Label
var _combo: Label
var _overlay: Control
var _keypad: GridContainer
var _layout_done := false


func music() -> String:
	return "game_" + wtheme


func make_stage() -> Node3D:
	wtheme = Store.theme()
	world = GameWorld.make(wtheme)
	mascot = Avatar3D.new(Store.current().avatar)
	mascot.scale = Vector3.ONE
	world.add_child(mascot)
	return world


func build() -> void:
	p = Store.current()
	ops = args.get("ops", Store.enabled_ops(p))
	tune = Difficulty.tuning(int(p.get("age", 8)))
	skill = Difficulty.start_skill(p.get("skill"))
	plog = PlayLog.new(p, ops, wtheme, skill)
	# A game left midway today goes on with the time it had left, without counting a new one.
	var left := Daily.unfinished_ms(p)
	if left > 0:
		resumed = true
		active_ms = maxf(0.0, Daily.GAME_MS - left)
		flushed_ms = active_ms
	for o in ops:
		unlocked_at_start.append(Progress.unlocked_tables(p, o).size())
	var sm := safe_margins()
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Top bar.
	var top := UI.hbox(14)
	var pause := CandyButton.make("", Color(1, 1, 1, 0.95), "pause", 34)
	pause.text_color = UI.INK
	pause.padding = Vector2(16, 10)
	pause.depth = 6
	pause.pressed.connect(func(): _set_pause(true))
	top.add_child(pause)
	_time_fill = ProgressPair.new()
	_time_fill.custom_minimum_size = Vector2(100, 26)
	_time_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_fill.track = Color(1, 1, 1, 0.55)
	_time_fill.known_color = Color("#ffd23f")
	top.add_child(_time_fill)
	_time_left = UI.label("", 30, Color.WHITE, 700, true)
	top.add_child(_time_left)
	var cur := UI.currency(p, false)
	_coins = cur.find_child("Value", true, false)
	top.add_child(cur)
	root.add_child(UI.margin(top, 20 + int(sm.left), 16 + int(sm.top), 20 + int(sm.right), 0))
	# Play field (the 3D world shows through).
	_field = Control.new()
	_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_field)
	_combo = UI.label("", 40, Color("#ffe14d"), 700, true)
	_combo.position = Vector2(20, 10)
	_field.add_child(_combo)
	# Bottom: answer and keypad on a glass panel.
	var bottom := PanelContainer.new()
	var bs := UI.card_style(true, 48)
	bs.bg_color = Color(1, 1, 1, 0.78)
	bs.corner_radius_bottom_left = 0
	bs.corner_radius_bottom_right = 0
	bs.content_margin_top = 18
	bs.content_margin_bottom = 18 + sm.bottom
	bs.content_margin_left = 22
	bs.content_margin_right = 22
	bottom.add_theme_stylebox_override("panel", bs)
	var bv := UI.vbox(14)
	_answer_box = PanelContainer.new()
	var ab := UI.pill_style(Color(1, 1, 1, 0.97))
	ab.set_corner_radius_all(36)
	ab.content_margin_top = 4
	ab.content_margin_bottom = 4
	_answer_box.add_theme_stylebox_override("panel", ab)
	_answer = UI.label("?", 72, Color(UI.INK, 0.25), 700)
	_answer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_answer_box.add_child(_answer)
	bv.add_child(_answer_box)
	_keypad = GridContainer.new()
	_keypad.columns = 3
	_keypad.add_theme_constant_override("h_separation", 14)
	_keypad.add_theme_constant_override("v_separation", 14)
	for k in KEYS:
		_keypad.add_child(_key(k))
	bv.add_child(_keypad)
	# Last row: a wide 0 under 1-2, and erase under 3.
	var last := UI.hbox(14)
	var zero := _key("0")
	zero.size_flags_stretch_ratio = 2.0
	last.add_child(zero)
	last.add_child(_key("del"))
	bv.add_child(last)
	bottom.add_child(bv)
	root.add_child(bottom)
	_field.resized.connect(_layout)
	_layout.call_deferred()


func _key(k: String) -> CandyButton:
	var del := k == "del"
	var b := CandyButton.make("" if del else k, Color("#ff8a5b") if del else UI.BLUE, "backspace" if del else "", 52)
	b.radius = 30
	b.padding = Vector2(10, 8)
	b.silent = true
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 96
	b.button_down.connect(_press.bind(k))
	return b


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var r := _field.get_global_rect()
	if r.size.y <= 0:
		return
	world.layout(r.position.y / vp.y, r.end.y / vp.y, vp.x / vp.y)
	# Behind the gameplay plane (z = 0): the bubbles always pass in front of the mascot.
	var mz := -1.5
	mascot.position = Vector3(-world.field_half_w * (GameWorld.CAM_Z - mz) / GameWorld.CAM_Z * 0.58, 0.9, mz)
	mascot.rotation_degrees.y = 25
	_layout_done = true


func _field_size() -> Vector2:
	return _field.size


# ------------------------------------------------------------------ game logic

func _now_ms() -> float:
	return Clock.now_ms()


func _limit() -> int:
	return Difficulty.GAME.sessionSize + (Difficulty.GAME.extraForRelearn if session.relearn.size() else 0)


func _nudge(d: float) -> void:
	skill = clampf(skill + d, 0.0, 1.0)


func _up() -> Array:
	return bubbles.filter(func(b): return b.state == "up")


func _record(b: Dictionary, g: int) -> void:
	var before := Fsrs.level(p.cards.get(b.fact.id))
	var card := Fsrs.review(p.cards.get(b.fact.id), g, _now_ms())
	p.cards[b.fact.id] = card
	if before < 3 and Fsrs.level(card) == 3:
		var gift := not Items.all_built(p)
		if gift:
			p.bricks += 3
			stats.bricks += 3
		stats.mastered.append(b.fact)
		var f: Dictionary = b.fact
		get_tree().create_timer(0.4).timeout.connect(func():
			Sfx.play("fanfare")
			toast("%s = %d maîtrisé !%s" % [f.text, f.answer, " +3 briques" if gift else ""], UI.GREEN))


func _log_answer(b: Dictionary, now: float, since: float, g, l0: int) -> void:
	plog.answer({
		"t": _now_ms(), "f": b.fact.id, "out": "pop" if b.state == "pop" else "miss", "learn": b.learn,
		"first": b.firstTest, "g": g, "rt": roundi(since), "age": roundi(now - b.spawn), "rise": roundi(b.duration),
		"err": b.err, "up": _up().size() + 1, "sk": roundf(b.sk * 1000.0) / 1000.0, "l0": l0,
		"l1": Fsrs.level(p.cards.get(b.fact.id)),
	})


func _pop(b: Dictionary, now: float) -> void:
	b.state = "pop"
	var since: float = now - maxf(b.spawn, last_resolve)
	last_resolve = now
	var l0 := Fsrs.level(p.cards.get(b.fact.id))
	var grade = null
	if b.learn:
		session.relearn.append({"id": b.fact.id, "readyAt": session.served + 3, "learn": false})
	else:
		var gt := Difficulty.grade_time(since, now - b.spawn)
		var g := 1 if b.err else (4 if gt < Difficulty.GAME.gradeFastMs else (3 if gt < Difficulty.GAME.gradeGoodMs else 2))
		if b.firstTest and g == 4:
			g = 3
		grade = g
		_record(b, g)
		if g == 1:
			session.relearn.append({"id": b.fact.id, "readyAt": session.served + 4, "learn": false})
		_nudge(Difficulty.SKILL_STEP.fast if g == 4 else (Difficulty.SKILL_STEP.good if g == 3 else Difficulty.SKILL_STEP.slow))
	_log_answer(b, now, since, grade, l0)
	stats.points += 1
	stats.coins += 1
	stats.combo += 1
	stats.best = maxi(stats.best, stats.combo)
	p.coins += 1
	p.totalCorrect += 1
	if stats.points % 5 == 0 and not Items.all_built(p):
		p.bricks += 1
		stats.bricks += 1
	var extra := combo_bonus(stats.combo)
	if extra > 0:
		p.coins += extra
		stats.coins += extra
		stats.bonus += extra
		var c: int = stats.combo
		get_tree().create_timer(0.15).timeout.connect(func():
			Sfx.play("star")
			for k in mini(extra, 5):
				get_tree().create_timer(k * 0.07).timeout.connect(func(): _fly_glyph(_combo.get_global_rect().get_center() + Vector2(randf_range(-40, 40), 0)))
			toast("%d d'affilée ! +%d pièces" % [c, extra], UI.ORANGE))
	p.skill = skill
	Store.save()
	# Effects.
	var node: Bubble3D = b.node
	Sfx.burst(wtheme)
	Fx.pop(world, node.position, wtheme, node.radius, b.hue)
	_fly_coin(node.position)
	mascot.cheer()
	node.queue_free()
	b.node = null
	_remove_later(b, 0.05)
	_update_combo()


## Extra coins for right answers in a row (a wrong key or a bubble that gets away resets the
## combo): +2 at 3 in a row, +5 at 5, then +5 every 3 more (8, 11, 14...). With the kids'
## real games (Dec. 2026) this about doubles the coins of a game.
static func combo_bonus(combo: int) -> int:
	if combo == 3:
		return 2
	if combo >= 5 and (combo - 5) % 3 == 0:
		return 5
	return 0


func _miss(b: Dictionary, now: float) -> void:
	b.state = "miss"
	var since: float = now - maxf(b.spawn, last_resolve)
	last_resolve = now
	stats.combo = 0
	var l0 := Fsrs.level(p.cards.get(b.fact.id))
	if b.learn:
		session.relearn.append({"id": b.fact.id, "readyAt": session.served + 2, "learn": true})
	else:
		_record(b, 1)
		session.relearn.append({"id": b.fact.id, "readyAt": session.served + 3, "learn": false})
		if not stats.missed.any(func(f): return f.id == b.fact.id):
			stats.missed.append(b.fact)
	_log_answer(b, now, since, null if b.learn else 1, l0)
	_nudge(Difficulty.SKILL_STEP.miss)
	p.skill = skill
	Store.save()
	Sfx.play("miss")
	var node: Bubble3D = b.node
	if node:
		Fx.fizzle(world, node.position, node.radius)
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(node.queue_free)
	b.node = null
	_remove_later(b, 2.2)
	_update_combo()


func _remove_later(b: Dictionary, sec: float) -> void:
	get_tree().create_timer(sec).timeout.connect(func(): bubbles.erase(b))


func _spawn(t: float) -> void:
	var up := _up()
	var exclude := {}
	var on_screen: Array = []
	for b in up:
		exclude[b.fact.id] = true
		on_screen.append(b.fact.answer)
	var pick := Scheduler.pick_next(p, ops, session, exclude, on_screen, _now_ms())
	last_spawn = t
	if pick.is_empty():
		return
	session.served += 1
	if session.served == 1:
		if resumed:
			toast("On reprend ta partie ! Encore %s" % Daily.short_time(Daily.GAME_MS - active_ms), UI.BLUE)
		else:
			Daily.add_played(p, 0, true)
		_keep_unfinished()
		Store.save()
	session.recent = ([pick.fact.id] + session.recent).slice(0, 3)
	var fs := _field_size()
	var k := 720.0 / 390.0
	var size := maxf(92.0 * k, minf(minf(fs.x * 0.29, 150.0 * k), fs.y * 0.3))
	var low: Array = []
	for b in up:
		if b.py > fs.y * 0.45:
			low.append(b.spitter)
	var free: Array = [0, 1, 2].filter(func(i): return not low.has(i))
	if free.is_empty():
		free = [0, 1, 2]
	var spitter: int = free.pick_random()
	var target_x := clampf(GameWorld.SPITTERS[spitter] + (randf() - 0.5) * 0.18, 0.12, 0.88)
	var hue: int = Bubble3D.HUES.pick_random()
	var node := Bubble3D.new(wtheme, hue)
	node.set_fact(pick.fact.text, pick.fact.answer, pick.learn)
	world.add_child(node)
	node.scale = Vector3.ONE * 0.01
	var b := {
		"key": key_n, "fact": pick.fact, "learn": pick.learn,
		"firstTest": not pick.learn and not p.cards.has(pick.fact.id), "spitter": spitter, "targetX": target_x,
		"spawn": t, "duration": Difficulty.rise_duration(tune, skill, pick.learn), "size": size, "hue": hue,
		"state": "up", "err": false, "px": -999.0, "py": -999.0, "grow": 0.0, "sk": skill, "node": node,
	}
	key_n += 1
	bubbles.append(b)
	world.spit(spitter)
	Sfx.play("whoosh", randf_range(0.9, 1.1), -4.0)


func _process(delta: float) -> void:
	if not _layout_done:
		return
	var dt := minf(250.0, delta * 1000.0)
	plog.tick()
	if paused:
		return
	clock += dt
	var t := clock
	var fs := _field_size()
	var up_count := _up().size()
	if not done:
		active_ms += dt
		if active_ms - flushed_ms > 5000:
			_flush_played()
		if not time_up and active_ms >= Daily.GAME_MS:
			time_up = true
			_keep_unfinished()
			if session.served > 0:
				toast("Dernières bulles !" if wtheme == "sea" else "Derniers calculs !", UI.ORANGE)
	if not done and not time_up and session.served < _limit() and up_count < Difficulty.bubbles_on_screen(tune, skill, session.served) and t - last_spawn > float(tune.get("gapMs", Difficulty.GAME.spawnGapMs)):
		_spawn(t)
	var spit_y := fs.y - minf(fs.x * 0.2, 110.0 * 720.0 / 390.0) * 0.55
	for b in bubbles.duplicate():
		if b.state != "up":
			continue
		var pr: float = (t - b.spawn) / b.duration
		if pr >= 1.0:
			_miss(b, t)
			continue
		var grow := minf(1.0, pr * 8.0)
		var drift := minf(1.0, pr / 0.3)
		var start_x: float = GameWorld.SPITTERS[b.spitter] * fs.x - b.size / 2.0
		var end_x: float = b.targetX * fs.x - b.size / 2.0
		var sway := sin((t - b.spawn) / 700.0 + b.key) * 10.0 * drift
		b.px = clampf(start_x + (end_x - start_x) * drift + sway, 2.0, fs.x - b.size - 2.0)
		b.py = spit_y - b.size / 2.0 - pr * (spit_y + b.size * 0.25)
		b.grow = grow
		var node: Bubble3D = b.node
		if node:
			var c := world.field_point((b.px + b.size / 2.0) / fs.x, (b.py + b.size / 2.0) / fs.y)
			node.position = c
			var r: float = b.size / 2.0 / fs.y * world.field_top
			node.set_radius(r * 0.92)
			var g := grow * (2.0 - grow)
			node.scale = Vector3.ONE * maxf(0.01, g)
	# Time bar.
	_time_fill.known = minf(1.0, active_ms / Daily.GAME_MS)
	_time_fill.known_color = Color("#ff7a45") if _time_fill.known > 0.8 else Color("#ffd23f")
	var left := Daily.GAME_MS - active_ms
	if left <= 10000:
		var sec := maxi(0, ceili(left / 1000.0))
		_time_left.text = "0:%02d" % sec if sec > 0 else "fini"
	else:
		_time_left.text = ""
	if _coins:
		_coins.text = str(p.coins)
	if not done and (session.served >= _limit() or time_up) and bubbles.is_empty():
		done = true
		_flush_played()
		plog.end({"reason": "timeup" if time_up else "done", "activeMs": roundi(active_ms), "skill1": skill, "served": session.served})
		get_tree().create_timer(0.5).timeout.connect(_show_summary)


func _flush_played() -> void:
	var d := active_ms - flushed_ms
	if d > 0:
		flushed_ms = active_ms
		Daily.add_played(p, d, false)
	_keep_unfinished()
	Store.save()


## Keep today's record of how much of this game is left, so that leaving it midway (back,
## another app, closing the app) lets the child finish it later instead of losing it.
## A game is only worth resuming once it has started (it was counted) and before time is up.
func _keep_unfinished() -> void:
	if not (session.served > 0 or resumed):
		return
	var left := Daily.GAME_MS - active_ms
	Daily.set_unfinished(p, left if not done and not time_up and left > 3000.0 else 0.0)


func _exit_tree() -> void:
	super()
	_flush_played()
	if not done and plog:
		plog.end({"reason": "quit", "activeMs": roundi(active_ms), "skill1": skill, "served": session.served})


func _notification(what: int) -> void:
	# Godot sends these while it walks the scene tree, and refuses add_child() during that
	# walk: showing the pause card right here failed, and the game stayed paused with no
	# card to continue. So the work is deferred to just after.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Write the time left right away: the system may close the app while it is away.
		if p and not done:
			_flush_played()
			Store.save_now()
		_set_pause.call_deferred(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_ensure_pause_card.call_deferred()


## Back in the app: a paused game must show its card, or nothing lets the child continue.
func _ensure_pause_card() -> void:
	if paused and not done and not is_instance_valid(_overlay):
		_show_pause()


func _set_pause(v: bool) -> void:
	if v == paused or done:
		return
	paused = v
	if v:
		pause_start = clock
		_show_pause()
	elif is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	world.process_mode = Node.PROCESS_MODE_DISABLED if v else Node.PROCESS_MODE_INHERIT


func _show_pause() -> void:
	if is_instance_valid(_overlay):
		return
	var c := UI.card()
	var v := UI.vbox(20)
	var t := UI.label("Pause", 56, UI.INK, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var go_on := CandyButton.make("Continuer", UI.GREEN, "play_arrow", 40)
	go_on.pressed.connect(func(): _set_pause(false))
	v.add_child(go_on)
	var quit := CandyButton.ghost("Quitter la partie", "close", 28)
	quit.pressed.connect(func(): main.go("home"))
	v.add_child(quit)
	c.add_child(v)
	_overlay = UI.overlay(c)
	add_child(_overlay)
	UI.pop_in(c)


# ------------------------------------------------------------------ input

func _wrong_input() -> void:
	Sfx.play("wrong")
	Native.buzz(60)
	world.wrong()
	plog.wrong({"t": _now_ms(), "typed": typed, "on": _up().map(func(b): return b.fact.id)})
	stats.combo = 0
	_update_combo()
	_nudge(Difficulty.SKILL_STEP.wrong)
	var up := _up()
	if up.size() == 1 and not up[0].learn:
		up[0].err = true
	shaking = true
	_answer.label_settings.font_color = UI.RED
	var x0 := _answer_box.position.x
	var tw := create_tween()
	for i in 6:
		tw.tween_property(_answer_box, "position:x", x0 + (12.0 if i % 2 == 0 else -12.0), 0.04)
	tw.tween_property(_answer_box, "position:x", x0, 0.04)
	await get_tree().create_timer(0.35).timeout
	shaking = false
	typed = ""
	_show_typed()


func _evaluate(submit: bool) -> void:
	if typed == "":
		return
	var up := _up()
	if up.is_empty():
		if submit:
			typed = ""
			_show_typed()
		return
	var n := int(typed)
	for b in up:
		if b.fact.answer == n:
			_pop(b, clock)
			typed = ""
			_show_typed()
			return
	if submit or not up.any(func(b): return str(b.fact.answer).begins_with(typed)):
		_wrong_input()


func _press(k: String) -> void:
	if paused or done or shaking:
		return
	if k == "del":
		typed = typed.substr(0, maxi(0, typed.length() - 1))
		_show_typed()
		Sfx.tap()
		return
	if k == "ok":
		_evaluate(true)
		return
	if typed.length() >= 3:
		return
	Sfx.tap()
	typed += k
	_show_typed()
	_evaluate(false)


func _show_typed() -> void:
	_answer.text = typed if typed != "" else "?"
	_answer.label_settings.font_color = UI.INK if typed != "" else Color(UI.INK, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc >= KEY_0 and kc <= KEY_9:
			_press(str(kc - KEY_0))
		elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
			_press(str(kc - KEY_KP_0))
		elif kc == KEY_BACKSPACE:
			_press("del")
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
			_press("ok")
		elif kc == KEY_ESCAPE:
			_set_pause(not paused)


func on_back() -> void:
	# Children swipe by accident: the back gesture does nothing during a game, except
	# closing the pause.
	if paused:
		_set_pause(false)
	elif done:
		main.go("home")


func _update_combo() -> void:
	if stats.combo >= 2:
		_combo.text = "Combo ×%d" % stats.combo
		_combo.pivot_offset = _combo.size / 2
		_combo.scale = Vector2(1.3, 1.3)
		create_tween().tween_property(_combo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	else:
		_combo.text = ""


func _fly_coin(world_pos: Vector3) -> void:
	_fly_glyph(world.camera.unproject_position(world_pos))


func _fly_glyph(from: Vector2) -> void:
	if not is_inside_tree():
		return
	var g := Glyph.new()
	g.kind = "coin"
	g.size = Vector2(56, 56)
	g.position = from - g.size / 2
	add_child(g)
	var target := Vector2(get_viewport().get_visible_rect().size.x - 90, 40 + safe_margins().top)
	if _coins:
		target = _coins.get_global_rect().get_center() - Vector2(50, 0)
	var tw := g.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(g, "position", target - g.size / 2, 0.55)
	tw.tween_property(g, "scale", Vector2(0.6, 0.6), 0.55)
	tw.chain().tween_callback(func():
		g.queue_free()
		Sfx.play("coin", randf_range(0.95, 1.1), -8.0))


# ------------------------------------------------------------------ end of the game

func _show_summary() -> void:
	Sfx.play("fanfare")
	Fx.confetti(world, Vector3(0, world.field_top * 0.8, 1), world.field_half_w * 2.0)
	mascot.jump()
	var newly := false
	for i in ops.size():
		if Progress.unlocked_tables(p, ops[i]).size() > unlocked_at_start[i]:
			newly = true
	var day_over := not Daily.can_play_today(p)
	# The keypad steps aside: the results card is alone on screen.
	var bottom := _keypad.get_parent().get_parent() as Control
	bottom.create_tween().tween_property(bottom, "modulate:a", 0.0, 0.25)
	var c := UI.card()
	c.custom_minimum_size.x = 600
	var v := UI.vbox(16)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(200, 200)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Portrait.request("avatar", p.avatar, 256, pic.set_texture)
	v.add_child(UI.center(pic))
	var t := UI.label("Bravo %s !" % p.name, 50, UI.INK, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if day_over:
		var dv := UI.vbox(4)
		var b1 := UI.label("C'est fini pour aujourd'hui !", 30, UI.PURPLE, 700)
		b1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(b1)
		var b2 := UI.para("Tu as joué tes %s. Reviens demain pour continuer ton chemin." % Daily.games_label(Daily.games_today(p)), 24)
		b2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(b2)
		v.add_child(dv)
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_stat(str(stats.points), NOUNS.get(wtheme, "bulles"), ""))
	row.add_child(_stat("+%d" % stats.coins, "pièces", "coin"))
	if stats.bricks > 0 or not Items.all_built(p):
		row.add_child(_stat("+%d" % stats.bricks, "briques", "brick"))
	v.add_child(row)
	if stats.bonus > 0:
		var bl := UI.label("dont +%d pièces de combos" % stats.bonus, 26, UI.ORANGE.darkened(0.15), 700)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(bl)
	if newly:
		var u := UI.label("Nouvelle table débloquée sur ton chemin !", 28, UI.GREEN, 700)
		u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(u)
	if stats.mastered.size():
		var names: Array = stats.mastered.slice(0, 6).map(func(f): return "%s = %d" % [f.text, f.answer])
		var more_m: int = stats.mastered.size() - names.size()
		var m := UI.para("Maîtrisés : " + ", ".join(names) + (" et %d autre%s" % [more_m, "s" if more_m > 1 else ""] if more_m > 0 else ""), 24, UI.GREEN.darkened(0.2))
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(m)
	if stats.missed.size():
		v.add_child(UI.para("À revoir (ils reviendront bientôt) :", 24))
		var chips := HFlowContainer.new()
		chips.alignment = FlowContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override("h_separation", 8)
		chips.add_theme_constant_override("v_separation", 8)
		# At most 8 chips, so the card always fits on the screen.
		for f in stats.missed.slice(0, 8):
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", UI.pill_style(Color("#fff1e6")))
			pc.add_child(UI.label("%s = %d" % [f.text, f.answer], 26, Color("#c2410c"), 700))
			chips.add_child(pc)
		if stats.missed.size() > 8:
			var more := PanelContainer.new()
			more.add_theme_stylebox_override("panel", UI.pill_style(Color("#f2f4f8")))
			more.add_child(UI.label("+%d" % (stats.missed.size() - 8), 26, Color(UI.INK, 0.6), 700))
			chips.add_child(more)
		v.add_child(chips)
	if day_over:
		var bye := CandyButton.make("À demain !", UI.PURPLE, "waving_hand", 40)
		bye.pressed.connect(func(): main.go("home"))
		v.add_child(bye)
	else:
		var again := CandyButton.make("Rejouer", UI.GREEN, "replay", 42)
		again.pressed.connect(func(): main.go("game", {"ops": ops}))
		v.add_child(again)
		var hint := UI.label("Encore %s aujourd'hui" % Daily.games_label(Daily.games_left(p)), 24, Color(UI.INK, 0.6), 600)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint)
		var back := CandyButton.ghost("Retour", "arrow_back", 28)
		back.pressed.connect(func(): main.go("home"))
		v.add_child(back)
	c.add_child(v)
	_overlay = UI.overlay(c, 0.4)
	add_child(_overlay)
	UI.pop_in(c)


func _stat(big: String, small: String, glyph: String) -> Control:
	var pc := PanelContainer.new()
	var st := UI.pill_style(Color("#f2f7ff"))
	st.set_corner_radius_all(28)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", st)
	var v := UI.vbox(0)
	var h := UI.hbox(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(UI.label(big, 44, UI.INK, 700))
	if glyph != "":
		var g := Glyph.new()
		g.kind = glyph
		g.custom_minimum_size = Vector2(38, 38)
		h.add_child(g)
	v.add_child(h)
	var s := UI.label(small, 22, Color(UI.INK, 0.6), 600)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	pc.add_child(v)
	return pc


func dev_action(key: String, val: String) -> void:
	if key == "stuck":
		# A finger on a key when the app goes to the background, then back: can we continue?
		await get_tree().create_timer(1.0).timeout
		var vp := get_viewport()
		var xf := vp.get_screen_transform() * vp.get_canvas_transform()
		var k: Control = _keypad.get_child(0)
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.button_mask = MOUSE_BUTTON_MASK_LEFT
		down.position = xf * k.get_global_rect().get_center()
		Input.parse_input_event(down)
		await get_tree().create_timer(0.2).timeout
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		await get_tree().create_timer(0.3).timeout
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		await get_tree().create_timer(0.8).timeout
		var go_on: Control = null
		for b in _overlay.find_children("*", "CandyButton", true, false):
			if b.label_text == "Continuer":
				go_on = b
		var at: Vector2 = xf * go_on.get_global_rect().get_center()
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			e.position = at
			Input.parse_input_event(e)
			await get_tree().create_timer(0.1).timeout
		await get_tree().create_timer(0.3).timeout
		var was := typed
		var k_at: Vector2 = xf * k.get_global_rect().get_center()
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			e.position = k_at
			Input.parse_input_event(e)
			await get_tree().create_timer(0.1).timeout
		print("DRAG stuck test: paused=", paused, " overlay=", is_instance_valid(_overlay), " key works=", typed != was, " typed=", typed)
	elif key == "pause":
		await get_tree().create_timer(1.5).timeout
		_set_pause(true)
	elif key == "wrong":
		await get_tree().create_timer(2.0).timeout
		typed = "99"
		_show_typed()
		_wrong_input()
	elif key == "typed":
		await get_tree().create_timer(2.0).timeout
		typed = val
		_show_typed()
	elif key == "summary":
		await get_tree().create_timer(1.0).timeout
		done = true
		for b in bubbles:
			if b.node: b.node.queue_free()
		bubbles.clear()
		stats.points = 23
		stats.coins = 37
		stats.bonus = 14
		stats.bricks = 4
		var all: Array = Facts.all_of(ops[0])
		stats.mastered = [all[3], all[4]]
		stats.missed = all.slice(10, 10 + int(val if val != "" else "6"))
		_show_summary()
