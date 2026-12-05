class_name Clock
## Wall-clock helpers (epoch milliseconds, local day keys), like Date.now() and dayKey() on the web.

static func now_ms() -> float:
	return floorf(Time.get_unix_time_from_system() * 1000.0)


## "2026-12-05" in local time.
static func day_key() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


## Local date of an epoch-ms timestamp, "05/12/2026".
static func date_fr(ms: float) -> String:
	var bias := Time.get_time_zone_from_system().get("bias", 0) as int
	var d := Time.get_datetime_dict_from_unix_time(int(ms / 1000.0) + bias * 60)
	return "%02d/%02d/%04d" % [d.day, d.month, d.year]
