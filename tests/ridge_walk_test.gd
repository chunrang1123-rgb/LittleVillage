extends SceneTree
## Check that all wayside activities can be reached in the playable map and
## do not steal interactions from a gate, landmark, gathering site or fish bank.
const Farm := preload("res://scripts/game_state.gd")
const Region := preload("res://scripts/region_map.gd")
const Ridge := preload("res://scripts/ridge_life.gd")
const Trail := preload("res://scripts/trail_walk.gd")
var failures:=0
var checked:=0

func verify(ok:bool,detail:String)->void:
	checked+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func _initialize()->void:
	run.call_deferred()

func path(area,pts:Array)->void:
	var p:=Vector2(pts[0],pts[1])
	for i in range(2,pts.size(),2):
		var q:=Vector2(pts[i],pts[i+1])
		var steps:=ceili(q.distance_to(p))
		for j in range(steps+1):
			var at:=p.lerp(q,float(j)/steps)
			if area.blocked(at):
				verify(false,"blocked %s on %s→%s at %s"%[area.id,p,q,at])
				break
		p=q

func run()->void:
	var area:=Region.new()
	verify(Ridge.bell().get_length()==3.0,"bronze bell duration")
	root.add_child(area)
	var farm:=Farm.new()
	farm.minute_of_day=730
	for id in Ridge.STOPS:
		area.open_region(farm,id)
		area.set_process(false)
		for spot in Ridge.STOPS[id]:
			area.avatar=spot[0]
			verify(not area.blocked(spot[0]),"blocked stop "+spot[1])
			verify(area.bank()=="" and area._nearest().is_empty(),"stop overrides older contact "+spot[1])
			verify(area.hint()==Ridge.hint(area) and not area.hint().is_empty(),"hint "+spot[1])
			area.message=""
			area.interact()
			verify(area.message!="" and area._active and not area.suspended,"E visit "+spot[1])
		for gate in area.GATES[id]:
			area.avatar=gate[1]
			verify(Ridge.hint(area)=="","map exit")
		for stop in Trail.STOPS[id]:
			area.avatar=stop[0]
			verify(Ridge.hint(area)=="","foraging")
		if id=="backmountain":
			path(area,[318,270,318,190,176,180,99,180,109,208,315,190,489,182])
			path(area,[315,299,304,355,337,408,326,485,363,528,404,584,405,648,320,635,482,647,520,786])
			path(area,[1269,697,1316,743,1309,801,1254,830,1230,825])
		else:
			path(area,[320,275,324,174,139,166,324,174,324,101])
			path(area,[1467,336,1562,336,1612,275,1580,177,1599,145,1635,124,1710,165])
			area.avatar=Vector2(1564,155)
			verify(Ridge.hint(area)=="","river fishing survives")
	area.open_region(farm,"backmountain")
	area.set_process(false)
	farm.coins=100
	area.avatar=Vector2(99,180)
	area.interact()
	verify(farm.coins==100 and farm.minute_of_day==730,"full-energy stop has no charge")
	farm.vitals.stamina=10
	area.interact()
	verify(farm.coins==20 and farm.vitals.stamina==34 and farm.minute_of_day==740,"mountain lunch")
	area.interact()
	verify(farm.coins==20 and farm.vitals.stamina==34 and farm.minute_of_day==740,"insufficient funds")
	farm.minute_of_day=1080
	farm.coins=100
	area.interact()
	verify(farm.coins==100 and farm.minute_of_day==1080,"shop closed")
	area.avatar=Vector2(482,643)
	farm.vitals.mana=0
	area.interact()
	verify(farm.vitals.stamina==40 and farm.vitals.mana==4 and farm.minute_of_day==1090,"ten-minute temple pause")
	farm.minute_of_day=115
	area.interact()
	verify(farm.vitals.stamina==40 and farm.minute_of_day==115,"do not force a day change")
	area.queue_free()
	print("ridge_walk: ",checked," checks, ",failures," failures")
	quit(1 if failures else 0)
