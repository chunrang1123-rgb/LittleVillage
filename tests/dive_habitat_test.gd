extends SceneTree
## Swim to every subject with the same keys as gameplay. No simulated purchases or inventory.
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const District=preload("res://scripts/district.gd")
const Log=preload("res://scripts/dive_log.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var f:=Farm.new()
var r:=Region.new()
var d
var errors:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,s:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=12:printerr("FAIL "+s)

func key(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func tap(k:int)->void:
	key(k,true)
	key(k,false)

func enter(zone:int)->void:
	var land:String=["coast","creek","reservoir","village","reservoir"][zone]
	r.open_region(f,land)
	if zone==3:r.avatar=Vector2(District.river(-1120)-45,-1120)
	tap(KEY_V)
	if zone==4:tap(KEY_2)
	check(d.visible and d._index==zone and r.suspended,"launch "+str(zone))

func aim(p:Vector2,kick:=true,target:=-1)->void:
	for i in 235:
		if d.finished:break
		if target>=0 and d.nearby()==target:break
		if target<0 and d.swimmer.distance_to(p)<9:break
		var offset:Vector2=(d.subject(target) if target>=0 else p)-d.swimmer
		var h:=KEY_RIGHT if offset.x>0 else KEY_LEFT
		var v:=KEY_DOWN if offset.y>0 else KEY_UP
		key(h,absf(offset.x)>6)
		key(v,absf(offset.y)>6)
		if kick and d._rest<=0 and offset.length()>106:tap(KEY_SHIFT)
		d._process(1.0/30.0)
		key(h,false)
		key(v,false)

func one(zone:int,j:int)->void:
	enter(zone)
	if not d.visible:return
	tap(KEY_B)
	check(d.album,"album opens")
	tap(KEY_RIGHT)
	check(d._review==(zone+1)%5,"next page")
	tap(KEY_ESCAPE)
	check(not d.album and d._index==zone and d.oxygen==d.capacity,"album no air cost")
	if j==2:aim(Vector2(d.subject(j).x,88))
	aim(d.subject(j),true,j)
	check(d.nearby()==j,"focus "+str(zone)+"/"+str(j))
	tap(KEY_SPACE)
	check(d.photos==1<<j and not f.dives.masks[zone]&(1<<j),"local photo")
	var started_zone:int=d._index
	tap(KEY_1)
	tap(KEY_2)
	check(d._index==started_zone,"cannot move after start")
	if j==2:aim(Vector2(d.swimmer.x,88))
	aim(d.HOME)
	check(d.paid and f.dives.masks[zone]&(1<<j)!=0,"safe return "+str(zone)+"/"+str(j)+" "+str(d.swimmer))
	check(f.dives.total()==zone*3+j+1 and f.dives.rank()==f.dives.total()/5,"rank")
	tap(KEY_ENTER)
	check(not d.visible and not r.suspended,"exit")
	tap(KEY_V)
	check(not d.visible,"no second award")
	r.close_region()
	f.sleep_until_morning()

func run()->void:
	f.start_farm()
	root.add_child(r)
	r.listen(false)
	d=r.diving
	enter(0)
	var base:=f.snapshot()
	key(KEY_DOWN,true)
	tap(KEY_SHIFT)
	d._process(.12)
	check(d._dash>0 and not d._streak.is_empty() and d.swimmer.y>112,"kick swim")
	var wait:float=d._rest
	tap(KEY_SHIFT)
	check(d._rest==wait,"kick cooldown")
	d._process(.91)
	key(KEY_DOWN,false)
	aim(d.subject(0),false,0)
	tap(KEY_SPACE)
	check(d.photos==1,"shoot")
	tap(KEY_ESCAPE)
	check(base==f.snapshot(),"aborted photo not kept")
	r.close_region()
	for z in 5:
		for j in 3:one(z,j)
		if errors:break
	var data:Dictionary=JSON.parse_string(JSON.stringify(f.snapshot()))
	var restored:=Farm.new()
	check(restored.restore(data) and restored.dives.total()==15 and restored.dives.sessions==15,"restore full album")
	check(restored.dives.kick_delay()<Log.new().kick_delay() and restored.dives.photo_radius()>Log.new().photo_radius(),"equipment")
	var expected:=restored.snapshot()
	for bad in ["future","badmask","size","count","fraction","conflict"]:
		var malformed:=data.duplicate(true)
		match bad:
			"future":malformed.dives.last_day=f.day+1
			"badmask":malformed.dives.masks[2]=8
			"size":malformed.dives.masks.pop_back()
			"count":malformed.dives.sessions=3
			"fraction":malformed.dives.masks[0]=1.4
			"conflict":malformed.dive_day=0
		check(not restored.restore(malformed) and restored.snapshot()==expected,"reject "+bad)
	data.erase("dives")
	check(restored.restore(data) and restored.dives.total()==0 and restored.dive_day==f.dive_day,"legacy date")
	r.free()
	Art.clear_cache()
	print("DIVE HABITATS ",checks," checks, ",f.dives.total()," pictures, ",errors," errors")
	quit(int(errors>0))
