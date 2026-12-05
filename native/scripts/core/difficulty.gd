class_name Difficulty
## Game speed adapts to the child (same numbers as the web version, see src/difficulty.ts there).
## The age sets the range; a skill level between 0 and 1 moves within it.

const DEFAULT_SKILL := 0.3
const EXTRA_AT := [0.6, 0.85]
const SKILL_STEP := {"fast": 0.03, "good": 0.015, "slow": -0.01, "wrong": -0.04, "miss": -0.1}
const GAME := {"sessionSize": 60, "extraForRelearn": 6, "spawnGapMs": 2200, "gradeFastMs": 4000, "gradeGoodMs": 9000}


static func tuning(age: int) -> Dictionary:
	if age >= 18:
		return {"slowMs": 9000, "fastMs": 5000, "minBubbles": 2, "maxBubbles": 4, "gapMs": 900}
	if age <= 5:
		return {"slowMs": 21000, "fastMs": 14000, "minBubbles": 1, "maxBubbles": 2}
	if age <= 8:
		return {"slowMs": 18000, "fastMs": 11500, "minBubbles": 1, "maxBubbles": 2}
	if age <= 10:
		return {"slowMs": 16500, "fastMs": 10500, "minBubbles": 1, "maxBubbles": 3}
	return {"slowMs": 15000, "fastMs": 9000, "minBubbles": 1, "maxBubbles": 3}


## Next game starts a little below where the last one ended (warm-up).
static func start_skill(saved) -> float:
	var s: float = DEFAULT_SKILL if saved == null else float(saved)
	return clampf(s - 0.1, 0.0, 1.0)


static func rise_duration(t: Dictionary, skill: float, learn: bool) -> float:
	var ms: float = t.slowMs + (t.fastMs - t.slowMs) * skill
	return ms * 1.3 if learn else ms


static func bubbles_on_screen(t: Dictionary, skill: float, served: int) -> int:
	if served < 2:
		return 1
	var span: int = t.maxBubbles - t.minBubbles
	var extra := 0
	for i in span:
		if skill >= EXTRA_AT[mini(i, EXTRA_AT.size() - 1)]:
			extra += 1
	return t.minBubbles + extra


static func grade_time(since_previous: float, since_spawn: float) -> float:
	return (since_previous + since_spawn) / 2.0
