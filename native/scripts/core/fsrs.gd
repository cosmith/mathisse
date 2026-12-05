class_name Fsrs
## Small FSRS-4.5 implementation (Free Spaced Repetition Scheduler), identical to the web version.
## Each fact has a memory state: stability s (days until recall drops to 90%) and difficulty d (1..10).
## Grades: 1 = Again (wrong / missed), 2 = Hard (slow), 3 = Good, 4 = Easy (fast).

const W := [0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755]
const DECAY := -0.5
const FACTOR := 19.0 / 81.0
const RETENTION := 0.9
const DAY := 86400000.0
const RELEARN_DELAY := 600000.0

const LEVEL_INFO := {
	0: {"label": "Pas encore vu", "color": Color("#d9dde6")},
	1: {"label": "En apprentissage", "color": Color("#ffb347")},
	2: {"label": "Connu", "color": Color("#6ec6ff")},
	3: {"label": "Maîtrisé", "color": Color("#5fd38d")},
}


static func _clamp_d(d: float) -> float:
	return clampf(d, 1.0, 10.0)


static func _init_d(g: int) -> float:
	return _clamp_d(W[4] - (g - 3) * W[5])


static func retrievability(c: Dictionary, now: float) -> float:
	var t := maxf(0.0, (now - float(c.last)) / DAY)
	return pow(1.0 + FACTOR * t / float(c.s), DECAY)


static func _interval_days(s: float) -> float:
	return s / FACTOR * (pow(RETENTION, 1.0 / DECAY) - 1.0)


static func review(c, g: int, now: float) -> Dictionary:
	if c == null or (c is Dictionary and c.is_empty()):
		var s0: float = W[g - 1]
		return {
			"s": s0, "d": _init_d(g), "reps": 1, "lapses": 1 if g == 1 else 0, "last": now,
			"due": now + RELEARN_DELAY if g == 1 else now + _interval_days(s0) * DAY,
		}
	var r := retrievability(c, now)
	var cd := float(c.d)
	var cs := float(c.s)
	var d := _clamp_d(W[7] * _init_d(4) + (1.0 - W[7]) * (cd - W[6] * (g - 3)))
	var s: float
	if g == 1:
		s = W[11] * pow(cd, -W[12]) * (pow(cs + 1.0, W[13]) - 1.0) * exp(W[14] * (1.0 - r))
		s = minf(s, cs)
	else:
		var hard: float = W[15] if g == 2 else 1.0
		var easy: float = W[16] if g == 4 else 1.0
		s = cs * (1.0 + exp(W[8]) * (11.0 - cd) * pow(cs, -W[9]) * (exp(W[10] * (1.0 - r)) - 1.0) * hard * easy)
	s = maxf(0.1, s)
	return {
		"s": s, "d": d, "reps": int(c.reps) + 1, "lapses": int(c.lapses) + (1 if g == 1 else 0), "last": now,
		"due": now + RELEARN_DELAY if g == 1 else now + _interval_days(s) * DAY,
	}


## 0 = never seen, 1 = learning, 2 = known, 3 = mastered
static func level(c) -> int:
	if c == null or not (c is Dictionary) or c.is_empty():
		return 0
	if float(c.s) < 1.5:
		return 1
	if float(c.s) < 10.0 or int(c.reps) < 2:
		return 2
	return 3
