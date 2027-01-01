extends SceneTree
const Town=preload("res://scripts/region_map.gd")
const Game=preload("res://scripts/game_state.gd")
const D=preload("res://scripts/district.gd")
const P=preload("res://scripts/precinct.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<15:printerr("FAIL ",why)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var zone=Town.new()
	var f=Game.new()
	root.add_child(zone)
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.minute_of_day=521
	zone.open_region(f,"village")
	zone.listen(false)
	zone.set_process(false)
	P._build()
	P._shops(zone)
	var walls:=0
	var set_:={}
	for lot in P.rows:
		check(not set_.has(lot.foot),"separate lot "+str(lot.foot))
		set_[lot.foot]=true
		check(D.TOWN.encloses(lot.area),"inside town")
		check(P.contains(lot.foot) and not P.blocked(D.entrance(lot.foot)),"open entrance")
		if lot.kind<=P.KINDER:
			check(not lot.back.is_empty(),"back boundary")
			for dy in range(6,lot.style[3]+7,4):
				for dx in [-14,0,14]:
					check(not zone.blocked(lot.foot+Vector2(dx,dy)),"central aisle "+str(lot.foot))
			for panel in lot.front+lot.back:
				if lot.style[4]==P.PLANT:continue
				var p:Vector2=panel[0].lerp(panel[1],.5)
				check(P.blocked(p),"raised wall contact")
				walls+=1
	check(walls>10,"solid walls")
	check(P.rows.size()==41,"forty-one individual lots")
	for lane in D.TOWN_ROADS:
		var clear:=true
		for i in range(1,lane.size()-2,2):
			var a:=Vector2(lane[i],lane[i+1])
			var b:=Vector2(lane[i+2],lane[i+3])
			var n:=maxi(1,ceili(a.distance_to(b)/6))
			for j in n:
				if P.blocked(a.lerp(b,float(j)/n)):clear=false
		check(clear,"unobstructed road")
	var collisions:=[]
	for walk in P.Street.WALKERS:
		var steps:=ceili(walk[3].distance_to(walk[4])/2.0)
		for j in steps+1:
			if P.blocked(walk[3].lerp(walk[4],float(j)/steps)):
				collisions.append(walk[0])
				break
	check(collisions.is_empty(),"resident walkways cross at gates "+str(collisions))
	for spot in P.benches():
		var start:Vector2=spot+Vector2(0,10)
		f.vitals.stamina=51
		zone.avatar=start
		check(not zone.blocked(start),"bench access")
		var minute:int=f.minute_of_day
		check(zone.pause_seat.sit(zone) and zone.pause_seat.foot==spot,"bench selection")
		check(f.minute_of_day==minute+10 and f.vitals.stamina>51,"10 minute recovery")
		zone.pause_seat.get_up(zone)
		check(zone.avatar==start and not zone.pause_seat.sitting,"stand")
	zone.queue_free()
	await process_frame
	Art.clear_cache()
	print("PRECINCT ",P.rows.size()," lots / ",walls," walls / ",P.benches().size()," garden seats / ",checks," checks, ",failures," failures")
	quit(int(failures>0))
