extends SceneTree

const Scenery = preload("res://scripts/seasonal_scenery.gd")
const FarmState = preload("res://scripts/game_state.gd")
const FarmScene = preload("res://scenes/main.tscn")

class DrawProbe extends Node2D:
	var scenery := Scenery.new()
	var passes := 0
	func _draw() -> void:
		var visible := Rect2(0, -108, 1460, 886)
		scenery.draw_ground(self, visible)
		scenery.draw_air(self, visible)
		scenery.draw_cottage(self, Rect2(296, 132, 152, 72))
		passes += 1

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var view := DrawProbe.new()
	root.add_child(view)
	var scenery := view.scenery

	scenery.sync(1, 360, "Clear", 0.0, false)
	var opening_frost := scenery.frost
	_check(opening_frost > 0.5 and scenery.thaw > 0.0, "spring begins with frost and pockets of thawing snow")
	scenery.sync(1, 720, "Clear", 4.0, false)
	_check(scenery.frost == 0.0 and scenery.thaw > 0.0, "sun clears the rime from the grass")
	scenery.sync(13, 360, "Clear", 0.0, false)
	_check(scenery.dew > 0.5 and scenery.bloom > 0.9 and scenery.frost == 0.0, "spring warms into dew and blossoms")
	scenery.sync(13, 360, "Rain", 0.0, false)
	_check(scenery.dew == 0.0 and scenery.bloom > 0.9, "rain suppresses dew while flowers stay rooted")

	scenery.sync(35, 1240, "Clear", 0.0, false)
	_check(scenery.fireflies == 0.0, "early summer evenings stay quiet")
	scenery.sync(54, 720, "Clear", 0.0, false)
	_check(scenery.fireflies == 0.0, "bright summer afternoons have no glow")
	scenery.sync(54, 1240, "Clear", 0.0, false)
	_check(scenery.fireflies > 0.8, "clear late-summer evenings bring fireflies to the pond")
	scenery.sync(54, 1240, "Rain", 0.0, false)
	_check(scenery.fireflies == 0.0, "fireflies shelter during storms")

	var base := Color("#ffca87")
	scenery.sync(68, 720, "Clear", 0.0, false)
	_check(scenery.tree_tint(base, Vector2(745, 142), false).g < base.g, "deciduous crowns redden in autumn")
	_check(scenery.tree_tint(base, Vector2(582, 123), true) == base, "evergreen crown keeps its color")
	scenery.sync(78, 360, "Clear", 0.0, false)
	_check(scenery.frost == 0.0, "field stays free of frost before day 79")
	scenery.sync(79, 360, FarmState.weather_for_day(79), 0.0, false)
	_check(scenery.frost > 0.75 and scenery.snow_cover == 0.0, "day 79 dawn brings the first autumn frost")
	scenery.sync(79, 720, FarmState.weather_for_day(79), 0.0, false)
	_check(scenery.frost == 0.0, "autumn frost melts by noon")

	scenery.sync(98, 360, "Snow", 0.0, false)
	var breakfast_hearth := scenery.hearth
	_check(scenery.snow_cover == 1.0 and breakfast_hearth > 0.8, "winter settles in with snowbanks and a morning fire")
	scenery.sync(98, 720, "Clear", 0.0, false)
	_check(scenery.snow_cover == 1.0 and scenery.hearth < breakfast_hearth, "snow remains between flakes and the stove quiets")
	scenery.sync(113, 360, "Clear", 0.0, true)
	_check(scenery.frost == opening_frost and scenery.snow_cover == 0.0 and scenery.thaw > 0.0, "early spring returns in year two with reduced motion")
	scenery.sync(191, 360, FarmState.weather_for_day(191), 0.0, true)
	_check(scenery.frost > 0.75, "the first autumn frost repeats each year")

	for sample: Vector2i in [Vector2i(1, 360), Vector2i(13, 360), Vector2i(31, 720), Vector2i(54, 1240), Vector2i(79, 360), Vector2i(98, 360), Vector2i(113, 360)]:
		var previous_passes := view.passes
		scenery.sync(sample.x, sample.y, FarmState.weather_for_day(sample.x), 3.4, false)
		view.queue_redraw()
		await process_frame
		await process_frame
		_check(view.passes > previous_passes, "normal draw completes for day %d" % sample.x)
		scenery.sync(sample.x, sample.y, FarmState.weather_for_day(sample.x), 27.8, true)
		view.queue_redraw()
		await process_frame
		await process_frame
		_check(view.passes > previous_passes + 1, "gentle draw completes for day %d" % sample.x)
	view.queue_free()
	await process_frame
	await _check_farm_entry_point()
	if failures == 0:
		print("SEASONAL SCENERY PASS: thaw, dew, blossoms, summer evenings, first frost, snow, hearth, and gentle drawing")
	quit(int(failures > 0))


func _check_farm_entry_point() -> void:
	var world = FarmScene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world.state.day = 98
	world.state.minute_of_day = 360
	var before: Dictionary = world.state.snapshot()
	world.queue_redraw()
	await process_frame
	await process_frame
	_check(world.seasonal_scenery.snow_cover > 0.9, "farm draws with the live calendar and snow weather")
	_check(world.state.snapshot() == before, "seasonal painting leaves farm state alone")
	world.state.day = 113
	world.queue_redraw()
	await process_frame
	await process_frame
	_check(world.seasonal_scenery.frost > 0.5 and world.seasonal_scenery.snow_cover == 0.0, "normal farm draw follows winter into spring")
	world.queue_free()
	await process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)
