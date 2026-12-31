extends SceneTree

const Light = preload("res://scripts/seasonal_light.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_check(Light.term(1) == "입춘" and Light.term(42) == "하지" and Light.term(98) == "동지", "representative dates")
	_check(Light.term(113) == "입춘" and Light.term(2).is_empty(), "calendar repeats and ordinary days")
	_check(Light.sun_times(42) == Vector2i(310,1190) and Light.sun_times(98) == Vector2i(460,1030), "solstice anchors")
	_check(Light.daylight_minutes(42) == 880 and Light.daylight_minutes(98) == 570, "long and short day")
	_check(Light.darkness(42,360) == 0.0 and Light.darkness(98,360) == 1.0, "summer bright and winter dark at 06:00")
	_check(Light.darkness(42,1140) == 0.0 and Light.darkness(98,1140) == 1.0, "19:00 seasonal contrast")
	_check(Light.darkness(98,0) == Light.darkness(98,1439), "midnight stable")
	_check(Light.format_time(310) == "05:10", "time display")
	for day in range(1,113):
		_check(Light.sun_times(day) == Light.sun_times(day+112), "year cycle")
		_check(Light.darkness(day,720) == 0.0, "noon daylight")
		_check(absi(Light.daylight_minutes(day+1)-Light.daylight_minutes(day)) <= 36, "smooth seasonal transition")
		_check(absf(Light.darkness(day,Light.sun_times(day).x)-Light.darkness(day,Light.sun_times(day).x+1)) < 0.05, "smooth dawn")
	for f in failures:
		printerr("FAIL: ",f)
	if failures.is_empty():
		print("SEASONAL LIGHT PASS: 112-day cycle, 8 solar-term labels, summer/winter day lengths, continuous dawn/dusk.")
	quit(0 if failures.is_empty() else 1)

func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
