class_name Scheduler
## Picks the next fact to ask (same rules as the web version, src/scheduler.ts there).

const NEW_PER_SESSION := 6
const NEW_PER_SESSION_ADULT := 20


class Session:
	var served := 0
	var new_introduced := 0
	var introduced := {}
	var relearn: Array = [] # {id, readyAt, learn}
	var recent: Array = []


## Answers on screen must not be prefixes of each other (typing "2" must not pop "24").
static func _compatible(answer: int, on_screen: Array) -> bool:
	var a := str(answer)
	for o in on_screen:
		var b := str(o)
		if a.begins_with(b) or b.begins_with(a):
			return false
	return true


static func _rand(arr: Array, n := -1):
	var m := arr.size() if n < 0 else mini(n, arr.size())
	return arr[randi() % m]


## Returns {fact, learn} or {} when nothing fits.
static func pick_next(p: Dictionary, ops: Array, st: Session, exclude: Dictionary, on_screen: Array, now: float) -> Dictionary:
	var ok := func(f: Dictionary) -> bool: return not exclude.has(f.id) and _compatible(f.answer, on_screen)
	var not_recent := func(f: Dictionary) -> bool: return not st.recent.has(f.id)

	# 1. Facts failed (or just introduced) earlier in this session come back quickly.
	for r in st.relearn:
		if r.readyAt <= st.served and ok.call(Facts.by_id(r.id)):
			st.relearn.erase(r)
			return {"fact": Facts.by_id(r.id), "learn": r.learn}

	var pending := {}
	for r in st.relearn:
		pending[r.id] = true
	var pool: Array = []
	for op in ops:
		for n in Progress.unlocked_tables(p, op):
			pool.append_array(Facts.of_table(op, n))

	# 2. Due reviews (FSRS), weakest first.
	var due := Progress.due_facts(p, ops, now).filter(func(f): return ok.call(f) and not_recent.call(f) and not pending.has(f.id))
	# 3. New facts from unlocked tables, in order.
	var fresh := pool.filter(func(f): return not p.cards.has(f.id) and not st.introduced.has(f.id) and ok.call(f))
	var adult := Store.is_adult(p)
	var can_new := st.new_introduced < (NEW_PER_SESSION_ADULT if adult else NEW_PER_SESSION) and fresh.size() > 0

	if due.size() and (not can_new or randf() < 0.65):
		return {"fact": _rand(due, 3), "learn": false}
	if can_new:
		var f: Dictionary = _rand(fresh, fresh.size() if adult else 2)
		st.new_introduced += 1
		st.introduced[f.id] = true
		return {"fact": f, "learn": not adult}

	# 4. Nothing due: practise the least solid known facts.
	var seen := pool.filter(func(f): return p.cards.has(f.id) and ok.call(f) and not_recent.call(f) and not pending.has(f.id))
	seen.sort_custom(func(a, b): return Fsrs.retrievability(p.cards[a.id], now) < Fsrs.retrievability(p.cards[b.id], now))
	if seen.size():
		return {"fact": _rand(seen, 6), "learn": false}

	var any := pool.filter(func(f): return ok.call(f))
	if any.is_empty():
		return {}
	var f2: Dictionary = _rand(any)
	return {"fact": f2, "learn": not adult and not p.cards.has(f2.id)}
