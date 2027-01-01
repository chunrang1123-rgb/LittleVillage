extends SceneTree
## Water shares a career meter. The active specialty and its workdays are distinct.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const Cast=preload("res://scripts/creek_angling.gd")
var w
var f
var r
var d
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=pressed
	root.push_input(e,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func date(day:int)->void:
	f.day=day
	f.minute_of_day=600
	f.vitals.refill()

func hook(extra:float,catch_fish:=false)->void:
	var a=w.angling
	w._open_angling("creek")
	a.set_process(false)
	check(a.visible and a.active and a.stage==Cast.Stage.READY,"creek ready")
	check(is_equal_approx(a.hook_time,1.25+0.1*f.career.bonus("water")+extra),"bite window +"+str(extra))
	if not catch_fish:
		tap(KEY_ESCAPE)
		return
	tap(KEY_SPACE)
	for i in ceili(a.wait_time/.05)+1:a._process(.05)
	check(a.stage==Cast.Stage.BITE,"bite")
	tap(KEY_SPACE)
	for i in 600:
		if a.stage!=Cast.Stage.REEL:break
		if a.tension<.37:key(KEY_SPACE,true)
		elif a.tension>.74:key(KEY_SPACE,false)
		a._process(.05)
	key(KEY_SPACE,false)
	check(a.stage==Cast.Stage.RESULT and a.outcome==1,"land fish")
	for i in 40:a._process(.05)
	check(not a.visible and f.career.xp("water")==2,"catch trains shared career")

func air(extra:int,land:=false)->void:
	r.open_region(f,"creek")
	r.set_process(false)
	tap(KEY_V)
	d.set_process(false)
	check(d.visible and d.capacity==12+2*f.career.bonus("water")+extra and d.oxygen==d.capacity,"air +"+str(extra))
	if land:
		var xp:int=f.career.xp("water")
		for code in [KEY_DOWN,KEY_UP]:
			key(code,true)
			d._process(1.2)
			key(code,false)
		check(d.finished and d.paid and f.dive_day==f.day,"return to float")
		check(f.career.xp("water")==xp+2,"dive shares career")
		check(f.item_count("river_shell")==1 and f.item_count("quartz")==1,"shell and crystal")
		tap(KEY_ENTER)
	else:tap(KEY_ESCAPE)
	r.close_region()

func sell_shell()->void:
	r.open_region(f,"village")
	r.avatar=r.SHOPS[0][1]
	tap(KEY_E)
	tap(KEY_TAB)
	var index:int=r.trade.stock(r).find("river_shell")
	check(index>=0,"shell in village shop")
	for i in index:tap(KEY_DOWN)
	var cash:int=f.coins
	tap(KEY_ENTER)
	check(f.coins==cash and f.item_count("river_shell")==1,"quote only")
	tap(KEY_ENTER)
	check(f.coins==cash+245 and f.item_count("river_shell")==0 and f.item_count("quartz")==1,"sale at counter")
	tap(KEY_ESCAPE)
	r.close_region()

func run()->void:
	var prefix:="user://water48_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	w=Scene.instantiate()
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"night.json"
	w.options_path=prefix+"settings.cfg"
	root.add_child(w)
	w.set_physics_process(false)
	w.toolbelt_view._layout_path=prefix+"belt.json"
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_1)
	tap(KEY_ENTER)
	f=w.state
	r=w.regions
	d=r.diving
	f.coins=120000
	var c=f.council
	date(113)
	c.act(f,"join")
	hook(0)
	check(f.pathways.choose(f,"water"),"choose fishing")
	hook(.15,true)
	check(f.pathways.days[4]==1 and f.pathways.days[5]==0,"only fishing day")
	for day in range(114,304):
		date(day)
		if day<118:
			for id in c.RESIDENTS:c.greet(id,day)
		if (day-114)%7==0:c.act(f,"work"+str(((day-114)/7)%2))
		if day<155:f.train_class("water",1)
		if day==126:hook(.30)
	date(325)
	c.act(f,"work0")
	c.act(f,"vote")
	check(c.chief(f.day) and c.direction(f.day)=="","chief elected")
	hook(.45)
	air(0)
	c.act(f,"focus2")
	check(c.direction(f.day)=="water","water policy")
	hook(.65)
	air(3)
	check(f.pathways.choose(f,"dive"),"change to diving")
	hook(.20)
	air(5,true)
	check(f.pathways.days[4]==42 and f.pathways.days[5]==1,"independent diving day")
	check(f.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"save round trip")
	check(f.council.direction(f.day)=="water" and f.pathways.focus=="dive" and f.dive_day==325,"policy and diving persisted")
	sell_shell()
	for day in range(326,367):
		date(day)
		f.train_class("dive",2)
		if day==338:air(7)
	air(9)
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("WATER SPECIALTY ",checks," checks, ",failures," failures")
	quit(int(failures>0))
