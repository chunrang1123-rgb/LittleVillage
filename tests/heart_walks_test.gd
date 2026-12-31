extends SceneTree
## Fast deterministic checks of the real village, paths and input subscription.
const Region=preload("res://scripts/region_map.gd")
const Heart=preload("res://scripts/heart_walks.gd")
const Farm=preload("res://scripts/game_state.gd")
const D=preload("res://scripts/district.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var zone:=Region.new()
var farm:=Farm.new()
var checks:=0
var errors:=0
var opened:=[]
func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=14: printerr("FAIL ",label)

func tap(code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)

func _lanes()->void:
	for chain in Heart.LANES:
		for k in range(1,chain.size()):
			var p:Vector2=Heart.POINTS[chain[k-1]]
			var q:Vector2=Heart.POINTS[chain[k]]
			var n:=ceili(p.distance_to(q))
			var clear:=true
			for step in n+1:
				if zone.blocked(p.lerp(q,float(step)/n)):
					clear=false
					break
			check(clear,"unblocked lane %d to %d"%[chain[k-1],chain[k]])

func _appointments()->void:
	var days:=range(1,113)
	for i in 6:
		for day in days:
			farm.day=day
			farm.minute_of_day=600
			var visit:=zone.heart_location(farm,i)
			check(visit.available and not visit.home,"daytime visitor")
			if day==1: check(visit.pos==Heart.POINTS[i],"meet at work "+str(i))
			if day==6: check(visit.pos!=Heart.POINTS[i],"Saturday off work "+str(i))
			for spouse in [true,false]:
				if spouse and day%7 in [0,6]: continue
				var until:=480.0 if spouse else 420.0
				var p:Vector2
				var moved:=false
				var ok:=true
				for segment in zone.hearts._plan(farm,i,spouse):
					if not is_equal_approx(segment[0],until) or (moved and p!=segment[2]): ok=false
					if segment[2]!=segment[3]: moved=true
					until=segment[1]
					p=segment[3]
				check(moved and ok and until==(1020.0 if spouse else 1260.0),"appointment continuity %d/%d/%s"%[day,i,str(spouse)])
		farm.day=1
		farm.minute_of_day=600
		farm.family.spouse=i
		check(zone.heart_location(farm,i).available,"a spouse keeps working")
		for minute in [0,360,479,1020,1139,1439]:
			farm.minute_of_day=minute
			var off:=zone.heart_location(farm,i)
			check(off.home and not off.available,"spouse on farm outside shift")
		farm.day=6
		farm.minute_of_day=600
		check(zone.heart_location(farm,i).home,"weekend on farm")
		farm.family.spouse=-1
	farm.day=1
	farm.minute_of_day=600

func _spacing()->void:
	# Check shared counters and pavements across schedules, including market days.
	for day in [1,5,6,29,57,85,90]:
		farm.day=day
		var conflicts:={}
		for minute in range(420,1260,15):
			farm.minute_of_day=minute
			var waiting:=[]
			for actor in zone.residents():
				if actor.walking: continue
				for prior in waiting:
					if actor.pos.distance_to(prior.pos)<16:
						conflicts[actor.id+" / "+prior.id]=minute
				waiting.append(actor)
		check(conflicts.is_empty(),"stationary overlap on day %d %s"%[day,conflicts])
	farm.day=1
	farm.minute_of_day=600

func _places()->void:
	var home:=Vector2(85,180)
	for i in 6:
		zone.avatar=home
		check(zone.heart_guide(i) and zone.guide.tracked==i and not zone.guide.route.is_empty(),"directions "+str(i))
		check(zone.avatar==home,"no teleport")
		for point in zone.guide.route: zone.move(point-zone.avatar)
		check(zone.heart_near(i),"follow path to "+str(i))
		zone.guide.follow()
		check(zone.guide.tracked==-1 and zone.guide.goal.is_empty(),"arrive")
		zone.avatar=zone.heart_location(farm,i).pos
		tap(KEY_T)
		check(opened.pop_back()==i,"T meet "+str(i))
		tap(KEY_F2)
		check(opened.pop_back()==i,"F2 counterpart "+str(i))
	zone.avatar=home
	tap(KEY_F2)
	check(opened.pop_back()==-1,"F2 directory")
	zone.heart_open=true
	zone.suspended=true
	tap(KEY_T)
	tap(KEY_F2)
	check(zone.browsing() and zone.avatar==home and opened.is_empty(),"modal does not leak keys")
	zone.heart_open=false
	zone.suspended=false
	check(zone.heart_guide(0),"track a teacher")
	farm.minute_of_day=694
	zone.guide.follow()
	var stop:=zone.heart_location(farm,0)
	check(stop.walking and zone.guide.target==stop.pos and zone.guide.route[-1].distance_to(stop.pos)<20,"route while walking")
	farm.minute_of_day=1260
	zone.guide.follow()
	check(not zone.heart_guide(0) and zone.guide.tracked==-1 and zone.guide.goal=="","cancel at night")
	farm.minute_of_day=600
	tap(KEY_M)
	var m=zone.guide
	for i in 2:
		var last:int=m.entries.size()-2+i
		check(m.entries[last][0]==D.SCHOOLS[i] and m._button(last).end.y<=320,"school button "+str(i))
		check(m.entries[last][1]==D.entrance(D.SCHOOL_FEET[i]) and not zone.blocked(m.entries[last][1]),"school entrance")
	tap(KEY_ESCAPE)
	check(not zone.suspended,"map closes")

func run()->void:
	root.add_child(zone)
	await process_frame
	zone.heart_requested.connect(func(i): opened.append(i))
	farm.minute_of_day=600
	check(zone.heart_location(farm,0).available and not zone.heart_near(0),"directory from farm")
	check(not zone.heart_location(farm,6).available and not zone.heart_location(farm,-1).available,"cast boundary")
	zone.open_region(farm,"village")
	zone.set_process(false)
	var original:=farm.snapshot()
	_lanes()
	_appointments()
	_spacing()
	_places()
	check(farm.snapshot()==original,"navigation and sampling preserve all progress")
	zone.heart_open=true
	zone.close_region()
	check(not zone.browsing() and not zone.heart_open and not zone.heart_guide(0),"close clears selection")
	zone.open_region(farm,"coast")
	tap(KEY_F2)
	check(opened.is_empty() and not zone.heart_near(0) and not zone.heart_guide(0),"no town interactions at sea")
	zone.queue_free()
	await process_frame
	Art.clear_cache()
	print("HEART WALKS ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
