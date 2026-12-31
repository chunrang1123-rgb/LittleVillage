extends SceneTree
const State = preload("res://scripts/game_state.gd")
const Cast = preload("res://scripts/creek_angling.gd")
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(value:bool,why:String)->void:
	if not value:
		failures+=1
		printerr("FAIL ",why)

func run()->void:
	var farm:=State.new()
	var cast:=Cast.new()
	root.add_child(cast)
	var before:=farm.snapshot()
	cast.open_cast(farm)
	var rig:=cast._rod
	var rest:=cast._tackle()
	check(rest.y>rig.eyes[-1].y+50,"ready hook hangs from tip")
	check(rig.eyes.size()==7,"seven line guides")
	cast._press()
	check(cast._tackle().is_equal_approx(rest),"cast starts at resting hook")
	var apex:=rest.y
	for i in range(69):
		cast._process(0.01)
		var anchor:=cast._tackle()
		apex=minf(apex,anchor.y)
		check(Cast.SCENE.grow(-5).has_point(anchor),"float inside scene")
		for point in rig.spine:
			check(Cast.SCENE.grow(-4).has_point(point),"rod inside scene")
		check(Cast.SCENE.has_point(rig.local(51,46)),"reel clearance")
	check(apex<rest.y-45 and cast._tackle().x>455,"visible arc across the water")
	while cast.stage==Cast.Stage.WAIT: cast._process(0.05)
	cast._process(0.05)
	var bite:=cast._tackle()
	cast._press()
	check(cast._tackle().is_equal_approx(bite),"set hook keeps bite position")
	cast._process(0.1)
	check(rig.crank>0,"crank turns while held")
	var turn:=rig.crank
	cast.held=false
	cast._process(0.1)
	check(rig.crank==turn,"crank stops on release")
	cast.fight_time=0.7
	cast.tension=0.0
	cast._tackle()
	var relaxed:=rig.eyes[-1]
	cast.tension=0.99
	var end:=cast._tackle()
	check(rig.eyes[-1].y>relaxed.y+30,"tip bends with load")
	var length:=0.0
	for i in range(1,rig.spine.size()): length+=rig.spine[i].distance_to(rig.spine[i-1])
	check(absf(length-rig.BLANK)<0.01,"blank keeps length under tension")
	cast._finish(1,"")
	check(cast._tackle().is_equal_approx(end),"continuous lift from the water")
	check(before==farm.snapshot(),"rendering and species preview leave farm untouched")
	cast.close_cast()
	for i in range(3):
		var preview:=farm.fishing.preview_catch(farm)
		if i==0: check(cast._species==preview,"scene displays expected species")
		var reward:=farm.fishing.attempt(farm,true,1)
		check(reward.caught and preview==reward.item,"preview agrees with actual reward")
	check(farm.fishing.preview_catch(farm).is_empty(),"no preview after last slot")
	cast.queue_free()
	await process_frame
	if failures==0: print("FISHING ROD PASS: guides, arc, bounds, crank, bend, retrieval and species")
	quit(0 if failures==0 else 1)
