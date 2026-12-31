extends RefCounted
## Stylized Gangwon-inspired daylight cycle: no real-world astronomy or save fields.
const DAYS_PER_YEAR := 112
const SUMMER_SOLSTICE_DAY := 42 # Summer day 14.
const SPECIAL_DAYS := {
	1: "입춘", 14: "춘분", 42: "하지", 52: "대서",
	61: "처서", 70: "추분", 85: "입동", 98: "동지",
}

static func year_day(day: int) -> int:
	return posmod(day - 1, DAYS_PER_YEAR) + 1

static func term(day: int) -> String:
	return SPECIAL_DAYS.get(year_day(day), "")

static func sun_times(day: int) -> Vector2i:
	var wave := cos(TAU * float(year_day(day) - SUMMER_SOLSTICE_DAY) / float(DAYS_PER_YEAR))
	return Vector2i(roundi(385.0 - 75.0 * wave), roundi(1110.0 + 80.0 * wave))

static func daylight_minutes(day: int) -> int:
	var times := sun_times(day)
	return times.y - times.x

static func darkness(day: int, minute: int) -> float:
	var t := float(posmod(minute, 1440))
	var times := sun_times(day)
	# Continuous dawn and dusk; the world is readable even at night.
	var morning := 1.0 - smoothstep(float(times.x - 60), float(times.x + 30), t)
	var evening := smoothstep(float(times.y - 30), float(times.y + 60), t)
	return maxf(morning, evening)

static func twilight(day: int, minute: int) -> float:
	var t := float(posmod(minute, 1440))
	var times := sun_times(day)
	var distance := minf(absf(t - float(times.x)), absf(t - float(times.y)))
	return clampf(1.0 - distance / 75.0, 0.0, 1.0)

static func format_time(minute: int) -> String:
	return "%02d:%02d" % [minute / 60, minute % 60]
