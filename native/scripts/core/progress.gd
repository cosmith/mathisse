class_name Progress
## How far a child is in each table, and which tables are open.

const UNLOCK_RATIO := 0.8


static func table_stats(p: Dictionary, op: String, n: int) -> Dictionary:
	var counts := {0: 0, 1: 0, 2: 0, 3: 0}
	for f in Facts.of_table(op, n):
		counts[Fsrs.level(p.cards.get(f.id))] += 1
	return {"counts": counts, "known": counts[2] + counts[3], "mastered": counts[3], "total": 10}


## Tables unlock in TABLE_ORDER; the next one opens when 80% of the current one is known.
static func unlocked_tables(p: Dictionary, op: String) -> Array[int]:
	if Store.is_adult(p):
		return Facts.TABLE_ORDER.duplicate()
	var out: Array[int] = []
	for n in Facts.TABLE_ORDER:
		out.append(n)
		if table_stats(p, op, n).known / 10.0 < UNLOCK_RATIO:
			break
	return out


static func op_stats(p: Dictionary, op: String) -> Dictionary:
	var mastered := 0
	var known := 0
	var all := Facts.all_of(op)
	for f in all:
		var l := Fsrs.level(p.cards.get(f.id))
		if l == 3:
			mastered += 1
		if l >= 2:
			known += 1
	return {"mastered": mastered, "known": known, "total": all.size()}


static func due_facts(p: Dictionary, ops: Array, now: float) -> Array:
	var out: Array = []
	for op in ops:
		for f in Facts.all_of(op):
			var c = p.cards.get(f.id)
			if c is Dictionary and float(c.due) <= now:
				out.append(f)
	out.sort_custom(func(a, b): return Fsrs.retrievability(p.cards[a.id], now) < Fsrs.retrievability(p.cards[b.id], now))
	return out
