class_name Daily
## Each child plays a few short games a day. A game lasts GAME_MS of active play.

const GAMES_PER_DAY := 2
const GAME_MS := 90000.0


static func _todays(p: Dictionary):
	var d = p.get("daily")
	if d is Dictionary and d.get("day") == Clock.day_key():
		return d
	return null


static func played_today(p: Dictionary) -> float:
	var d = _todays(p)
	return float(d.get("ms", 0)) if d else 0.0


static func games_today(p: Dictionary) -> int:
	var d = _todays(p)
	return int(d.get("games", 0)) if d else 0


## -1 means as many as you like (adults).
static func games_left(p: Dictionary) -> int:
	if Store.is_adult(p):
		return -1
	return maxi(0, GAMES_PER_DAY - games_today(p))


static func can_play_today(p: Dictionary) -> bool:
	return games_left(p) != 0


static func add_played(p: Dictionary, ms: float, game: bool) -> void:
	var day := Clock.day_key()
	var same = _todays(p)
	p.daily = {
		"day": day,
		"ms": roundi((float(same.ms) if same else 0.0) + ms),
		"games": (int(same.get("games", 0)) if same else 0) + (1 if game else 0),
	}


static func games_label(n: int) -> String:
	if n < 0:
		return "autant de parties que tu veux"
	return "1 partie" if n == 1 else "%d parties" % n


static func duration_label(ms: float) -> String:
	var total := roundi(ms / 1000.0)
	var mn := total / 60
	var sec := total % 60
	if mn == 0:
		return "%d secondes" % sec
	var m := "1 minute" if mn == 1 else "%d minutes" % mn
	return "%s %d" % [m, sec] if sec else m
