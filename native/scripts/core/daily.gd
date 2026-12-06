class_name Daily
## Each child plays a few short games a day. A game lasts GAME_MS of active play.
## Today's record (p.daily) also holds "extra", games a parent added for today, and "left",
## the active time still to play in a game the child left midway (resumed next time).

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


## Games a parent added for today.
static func extra_today(p: Dictionary) -> int:
	var d = _todays(p)
	return int(d.get("extra", 0)) if d else 0


## Games allowed today: the usual ones plus the ones a parent added.
static func games_allowed(p: Dictionary) -> int:
	return GAMES_PER_DAY + extra_today(p)


## -1 means as many as you like (adults).
static func games_left(p: Dictionary) -> int:
	if Store.is_adult(p):
		return -1
	return maxi(0, games_allowed(p) - games_today(p))


## Active time left in a game the child left midway today (0 if none). That game was already
## counted, so it can be finished even when no game is left.
static func unfinished_ms(p: Dictionary) -> float:
	var d = _todays(p)
	return float(d.get("left", 0)) if d else 0.0


static func can_play_today(p: Dictionary) -> bool:
	return games_left(p) != 0 or unfinished_ms(p) > 0


## Today's record, started afresh on a new day.
static func _today_record(p: Dictionary) -> Dictionary:
	var same = _todays(p)
	if same:
		return same
	p.daily = {"day": Clock.day_key(), "ms": 0, "games": 0}
	return p.daily


static func add_played(p: Dictionary, ms: float, game: bool) -> void:
	var d := _today_record(p)
	d.ms = roundi(float(d.get("ms", 0)) + ms)
	d.games = int(d.get("games", 0)) + (1 if game else 0)


## One more game for today (parents' area).
static func add_extra(p: Dictionary) -> void:
	var d := _today_record(p)
	d.extra = int(d.get("extra", 0)) + 1


## Remember how much of the current game is left (0: nothing to resume).
static func set_unfinished(p: Dictionary, left_ms: float) -> void:
	var d := _today_record(p)
	if left_ms > 0:
		d.left = roundi(left_ms)
	else:
		d.erase("left")


static func games_label(n: int) -> String:
	if n < 0:
		return "autant de parties que tu veux"
	return "1 partie" if n == 1 else "%d parties" % n


## "45 s" or "1:05", for time left in a game.
static func short_time(ms: float) -> String:
	var total := ceili(ms / 1000.0)
	if total < 60:
		return "%d s" % total
	return "%d:%02d" % [total / 60, total % 60]


static func duration_label(ms: float) -> String:
	var total := roundi(ms / 1000.0)
	var mn := total / 60
	var sec := total % 60
	if mn == 0:
		return "%d secondes" % sec
	var m := "1 minute" if mn == 1 else "%d minutes" % mn
	return "%s %d" % [m, sec] if sec else m
