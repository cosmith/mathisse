class_name Facts
## The facts to learn: every "n op k" for the tables 1..10, in the order they unlock.
## Same ids as the web version ("mul:7:8"), so saved progress moves between the two.

const OPS: Array[String] = ["add", "mul", "div"]

const OP_INFO := {
	"add": {"label": "Addition", "symbol": "+", "hard": false},
	"mul": {"label": "Multiplication", "symbol": "×", "hard": false},
	"div": {"label": "Division", "symbol": "÷", "hard": true},
}

## Order in which tables unlock: easiest first.
const TABLE_ORDER: Array[int] = [1, 2, 10, 5, 3, 4, 9, 6, 7, 8]

static var _all: Dictionary = {}   # op -> Array[Dictionary]
static var _by_id: Dictionary = {} # id -> Dictionary


static func _make(op: String, n: int, k: int) -> Dictionary:
	match op:
		"add":
			return {"id": "add:%d:%d" % [n, k], "op": op, "table": n, "k": k, "text": "%d + %d" % [n, k], "answer": n + k}
		"mul":
			return {"id": "mul:%d:%d" % [n, k], "op": op, "table": n, "k": k, "text": "%d × %d" % [n, k], "answer": n * k}
		_:
			return {"id": "div:%d:%d" % [n, k], "op": op, "table": n, "k": k, "text": "%d ÷ %d" % [n * k, n], "answer": k}


static func _ensure() -> void:
	if not _all.is_empty():
		return
	for op in OPS:
		var list: Array = []
		for n in TABLE_ORDER:
			for k in range(1, 11):
				var f := _make(op, n, k)
				list.append(f)
				_by_id[f.id] = f
		_all[op] = list


static func all_of(op: String) -> Array:
	_ensure()
	return _all[op]


static func by_id(id: String) -> Dictionary:
	_ensure()
	return _by_id.get(id, {})


static func of_table(op: String, n: int) -> Array:
	_ensure()
	return _all[op].filter(func(f): return f.table == n)


static func table_label(op: String, n: int) -> String:
	return "%s %d" % [OP_INFO[op].symbol, n]
