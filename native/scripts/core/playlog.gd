class_name PlayLog
## Play log kept on the device so progress can be exported and the game tuned (same keys and
## format as the web version's src/log.ts). One summary per game in a small index, and the
## answers of each game in a key of its own.

const INDEX := "mathisse:log:index"
const CHUNK := "mathisse:log:s:"
const MAX_SESSIONS := 600

var summary: Dictionary
var _answers: Array = []
var _wrongs: Array = []
var _dirty_since := -1.0


func _init(p: Dictionary, ops: Array, theme: String, skill0: float) -> void:
	var now := Clock.now_ms()
	summary = {
		"id": "%s-%s" % [_base36(int(now)), str(randi()).md5_text().substr(0, 4)],
		"p": p.id, "start": now, "end": now, "activeMs": 0, "ops": ops, "theme": theme,
		"age": p.get("age"), "skill0": skill0, "skill1": skill0, "served": 0, "pops": 0,
		"misses": 0, "wrongs": 0, "reason": "quit",
	}


static func _base36(n: int) -> String:
	const D := "0123456789abcdefghijklmnopqrstuvwxyz"
	var s := ""
	while n > 0:
		s = D[n % 36] + s
		n /= 36
	return s if s != "" else "0"


func answer(e: Dictionary) -> void:
	_answers.append(e)
	if e.out == "pop":
		summary.pops += 1
	else:
		summary.misses += 1
	_later()


func wrong(e: Dictionary) -> void:
	_wrongs.append(e)
	summary.wrongs += 1
	_later()


func end(fields: Dictionary) -> void:
	summary.merge(fields, true)
	summary.end = Clock.now_ms()
	flush()


func _later() -> void:
	if _dirty_since < 0:
		_dirty_since = Clock.now_ms()


## Called every frame by the game: writes at most every 5 seconds.
func tick() -> void:
	if _dirty_since >= 0 and Clock.now_ms() - _dirty_since > 5000:
		flush()


static func load_index() -> Array:
	var idx = KV.get_json(INDEX, [])
	return idx if idx is Array else []


static func _trim(idx: Array, keep: int) -> void:
	while idx.size() > keep:
		var old: Dictionary = idx.pop_front()
		KV.remove(CHUNK + str(old.id))


func flush() -> void:
	_dirty_since = -1
	if _answers.is_empty() and _wrongs.is_empty():
		return
	var idx := load_index().filter(func(s): return s.id != summary.id)
	var s := summary.duplicate()
	s.end = Clock.now_ms()
	idx.append(s)
	_trim(idx, MAX_SESSIONS)
	KV.set_json(CHUNK + str(summary.id), {"a": _answers, "w": _wrongs})
	KV.set_json(INDEX, idx)


static func stats() -> Dictionary:
	var idx := load_index()
	var answers := 0
	for s in idx:
		answers += int(s.get("pops", 0)) + int(s.get("misses", 0))
	return {"sessions": idx.size(), "answers": answers, "since": idx[0].start if idx.size() else null}


static func _profile_summary(p: Dictionary) -> Dictionary:
	var out := {}
	for op in Facts.OPS:
		var st := Progress.op_stats(p, op)
		var tables := {}
		for n in Facts.TABLE_ORDER:
			tables[str(n)] = Progress.table_stats(p, op, n).counts
		out[op] = {"enabled": p.ops.get(op, false), "known": st.known, "mastered": st.mastered,
			"unlockedTables": Progress.unlocked_tables(p, op), "tables": tables}
	return out


## Everything needed to look at how the children play and learn (same format as the web export).
static func build_export(data: Dictionary) -> Dictionary:
	var sessions := load_index()
	var answers: Array = []
	var wrongs: Array = []
	for s in sessions:
		var c = KV.get_json(CHUNK + str(s.id), {"a": [], "w": []})
		for a in c.get("a", []):
			var e: Dictionary = {"s": s.id, "p": s.p}
			e.merge(a)
			answers.append(e)
		for w in c.get("w", []):
			var e2: Dictionary = {"s": s.id, "p": s.p}
			e2.merge(w)
			wrongs.append(e2)
	var tuning := {}
	for a in Store.AGES:
		tuning[str(a)] = Difficulty.tuning(a)
	var profiles: Array = []
	for p in data.profiles:
		profiles.append({"id": p.id, "name": p.name, "age": p.get("age"), "skill": p.get("skill"), "ops": p.ops,
			"coins": p.coins, "bricks": p.bricks, "house": p.house, "totalCorrect": p.totalCorrect,
			"createdAt": p.get("createdAt"), "daily": p.get("daily"), "summary": _profile_summary(p), "cards": p.cards})
	return {
		"app": "mathisse", "format": 2, "dataRev": data.get("rev", 1),
		"exportedAt": Time.get_datetime_string_from_system(true) + "Z",
		"build": "android-native " + str(ProjectSettings.get_setting("application/config/version", "")),
		"device": {"os": OS.get_name(), "model": OS.get_model_name(), "screen": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y]},
		"config": {"gamesPerDay": Daily.GAMES_PER_DAY, "gameMs": Daily.GAME_MS, "game": Difficulty.GAME,
			"skillStep": Difficulty.SKILL_STEP, "defaultSkill": Difficulty.DEFAULT_SKILL, "tuningByAge": tuning,
			"newPerSession": Scheduler.NEW_PER_SESSION, "unlockRatio": Progress.UNLOCK_RATIO, "tableOrder": Facts.TABLE_ORDER,
			"fsrs": {"w": Fsrs.W, "retention": Fsrs.RETENTION}},
		"profiles": profiles, "sessions": sessions, "answers": answers, "wrongs": wrongs,
	}
