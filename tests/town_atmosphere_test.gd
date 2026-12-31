extends SceneTree
const District=preload("res://scripts/district.gd")

const Air = preload("res://scripts/town_atmosphere.gd")
const Light = preload("res://scripts/seasonal_light.gd")
const Farm = preload("res://scripts/game_state.gd")

class Probe extends Node2D:
	var passes := 0
	func _draw() -> void:
		# Exercise actual draw calls, including ash, hearth, stall, dusk and wet weather.
		for id in ["village","coast","creek","reservoir","backmountain","range","westfield","plain","meadow"]:
			for visit in [Vector2i(1,375),Vector2i(2,730),Vector2i(40,1230),Vector2i(57,740),Vector2i(58,1080),Vector2i(85,1035),Vector2i(86,10)]:
				var weather := Farm.weather_for_day(visit.x)
				var season: String = Farm.SEASONS[Farm._season_for_day(visit.x)]
				var t := 1.32+float(passes)*0.081
				Air.ground(self,id,visit.y,season,weather,t,true)
				Air.sky(self,id,visit.y,season,weather,t,true,Light.darkness(visit.x,visit.y))
		passes+=1

var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check(Air._hearth(368,"Spring")>Air._hearth(750,"Spring"),"breakfast fire quiets down at noon")
	check(Air._hearth(1110,"Autumn")>Air._hearth(900,"Autumn"),"supper relights the hearth")
	check(Air._hearth(4,"Summer")==0 and Air._hearth(4,"Winter")>0,"only winter heat overnight")
	for weather in ["Snow","Rain","Wind","Clear"]:
		var bounded := true
		for i in range(95):
			for t in [0.0,1.54,48.5,1200.5,6259.72]:
				var p := Air._air_point(i,t,weather)
				bounded = bounded and Air.PLAY.encloses(Rect2(p-Vector2(3,1),Vector2(15,10)))
		check(bounded,weather+" avoids map chrome")
		var initial := Air._air_point(13,1.0,weather)
		check(initial==Air._air_point(13,1.0,weather),"no random jitter in paused "+weather)
		check(initial!=Air._air_point(13,1.75,weather),"motion in "+weather)
	for eave: Vector2 in Air.EAVES:
		check(District.TOWN.grow(-18).has_point(eave),"lamp is on village land")
	for bank in Air.FIREFLIES.values():
		for p: Vector2 in bank:
			check(Air.PLAY.encloses(Rect2(p-Vector2(43,19),Vector2(86,38))),"firefly patch stays in view")
	var probe:=Probe.new()
	root.add_child(probe)
	await process_frame
	await process_frame
	check(probe.passes>=1,"all regions rendered")
	probe.queue_free()
	await process_frame
	print("TOWN ATMOSPHERE ", "PASS" if failures==0 else "FAIL")
	quit(int(failures!=0))
