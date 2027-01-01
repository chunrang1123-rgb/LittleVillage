extends SceneTree
## Walk from the actual stop via the public map. Use the live region input chain.
const Game=preload("res://scripts/game_state.gd")
const Area=preload("res://scripts/region_map.gd")
const Shops=preload("res://scripts/shopping_street.gd")
const Life=preload("res://scripts/side_street.gd")
var n:=0
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,note:String):
	n+=1
	if ok:return
	errors+=1
	printerr("FAIL ",note)
func tap(key:int):
	for down in [true,false]:
		var ev:=InputEventKey.new()
		ev.keycode=key
		ev.physical_keycode=key
		ev.pressed=down
		root.push_input(ev,true)

func run()->void:
	var f:=Game.new()
	f.start_farm()
	var a:=Area.new()
	root.add_child(a)
	a.open_region(f,"village")
	a.listen(false)
	a.set_process(false)
	var room:=a.street_room
	var m:=a.guide
	for i in 9:
		var label:String=Shops.NAMES[i]
		f.day=2
		f.minute_of_day=960
		a.avatar=Vector2(1887,530)
		tap(KEY_M)
		tap(KEY_L)
		check(m.lane and m.entries.size()==9,"nine places on map")
		for j in i:check(m._project(Shops.DOORS[i]).distance_to(m._project(Shops.DOORS[j]))>20,"separate pins")
		tap(KEY_1+i)
		tap(KEY_SPACE)
		check(m.strolling and m.target==Shops.DOORS[i],"select "+label)
		for step in 1400:
			if not m.strolling:break
			m.step_walk(110,.1)
		check(not m.strolling and Shops.near(a.avatar)==i,"arrive "+label+" "+str(a.avatar))
		a.avatar=Shops.DOORS[i]
		var before:=f.snapshot()
		tap(KEY_E)
		check(room.visible and a.browsing() and a.suspended and room.site==i,"visit "+label)
		if not room.visible:continue
		tap(KEY_T)
		check(room._talk>0,"say hello")
		tap(KEY_E)
		for step in 70:room._process(.06)
		check(room._near(),"reach counter "+label)
		tap(KEY_E)
		check(room.phase>0,"prompt "+label)
		tap(KEY_ESCAPE)
		check(room.phase==0 and f.snapshot()==before,"cancel for free")
		f.coins=500
		f.vitals.stamina=40
		tap(KEY_E)
		if room.PRICE[i]:
			tap(KEY_E)
			check(500-f.coins==room.PRICE[i] and f.minute_of_day==960+room.MINUTES[i] and f.vitals.stamina==40+room.ENERGY[i],"one meal "+label)
			tap(KEY_E)
			f.coins=0
			var poor:=f.snapshot()
			tap(KEY_E)
			tap(KEY_E)
			check(f.snapshot()==poor and room.phase==2,"not enough money")
			tap(KEY_E)
			f.coins=500
			f.minute_of_day=Life.END[i]*60-1
			var late:=f.snapshot()
			tap(KEY_E)
			tap(KEY_E)
			check(f.snapshot()==late and room.phase==2,"kitchen closed")
		elif i==8:
			tap(KEY_5)
			check(room._step==0,"different keys")
			for k in room.NOTES:tap(KEY_1+k)
		elif i==1:tap(KEY_2)
		elif i==7:
			tap(KEY_1+(room.answer+1)%3)
			check(room.phase==1,"retry arithmetic")
			tap(KEY_1+room.answer)
		check(room.phase==2,"complete "+label)
		tap(KEY_ESCAPE)
		tap(KEY_ESCAPE)
		check(not a.browsing() and not a.suspended and not room.visible,"leave "+label)
		f.minute_of_day=Life.END[i]*60
		tap(KEY_E)
		check(not room.visible and not a.suspended,"closed "+label)
	for d in [1,7,29,64,91]:
		f.day=d
		var clear:=true
		for minute in range(360,1440,5):
			f.minute_of_day=minute
			for p in Life.people(f):
				if a.blocked(p.pos) or (d%7==0 and p.id in ["lane_6","lane_9","lane_10"]):clear=false
		check(clear,"valid schedules")
	f.day=7
	f.minute_of_day=960
	check(not Life.open(f,5) and not Life.open(f,8) and Life.open(f,4),"Sunday timetable")
	a.queue_free()
	await process_frame
	print("SIDE ROOM ",n," checks, ",errors," failures")
	quit(int(errors>0))
