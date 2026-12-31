extends SceneTree
## Check the same people, actions and projected boxes used by the live street.
const Area=preload("res://scripts/region_map.gd")
const State=preload("res://scripts/game_state.gd")
const Cue=preload("res://scripts/npc_cue.gd")
var farm:=State.new()
var town:=Area.new()
var checks:=0
var failures:=0
var selected:=-1

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<10: printerr("FAIL ",note)
		failures+=1

func key(code:int)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func visit(id:String,day:int,minute:int)->void:
	farm.day=day
	farm.minute_of_day=minute
	farm._clock_fraction=0.0
	town._npc_obstacles.clear()
	for person in town.residents():
		if person.id!=id: continue
		town.avatar=person.pos+Vector2(16,1)
		town.view=town.sight()
		town._zoom=town.lens
		check(town._nearest().get("id","")==id,"input focus "+id)
		return
	check(false,"missing "+id)

func mark(id:String)->String:
	for row in town._npc_cues():
		if row.id==id: return row.mark
	return ""

func run()->void:
	root.add_child(town)
	town.open_region(farm,"village")
	town.set_process(false)
	town.heart_requested.connect(func(i):selected=i)
	visit("courier",1,504)
	var before:=farm.snapshot()
	var carried:=farm.item_count("rice_ball")
	check(mark("courier")=="!" and "우편" in town.hint(),"available before post office opens")
	check(before==farm.snapshot(),"drawing never claims a parcel")
	key(KEY_T)
	check(farm.item_count("rice_ball")==carried+1 and mark("courier")=="...","parcel claimed")
	key(KEY_T)
	check(farm.item_count("rice_ball")==carried+1,"second chat cannot pay twice")
	visit("courier",2,504)
	check(mark("courier")=="?","daily chat but weekly parcel already taken")
	visit("courier",8,504)
	check(mark("courier")=="!","new weekly parcel")
	farm.add_item("rice_ball",farm.MAX_ITEM_COUNT-farm.item_count("rice_ball"))
	check(mark("courier")!="!","full stack prevents false reward")
	farm.remove_item("rice_ball",1)
	check(mark("courier")=="!","capacity available")
	visit("farmer",3,377)
	check(mark("farmer")=="!" and "T  함께하기" in town.hint(),"first furrow")
	key(KEY_T)
	check(farm.life.remembered("farm") and mark("farmer")=="...","shared moment ends")
	visit("constable",1,678)
	check(mark("constable")=="?","patrol greeting")
	key(KEY_T)
	check(mark("constable")=="...","ordinary conversation")
	visit("heart_0",1,600)
	check(mark("heart_0")=="?","morning greeting")
	key(KEY_T)
	check(selected==0,"T reaches person")
	farm.family.talk(farm,0)
	check(mark("heart_0")=="...","daily greeting consumed")
	for next_day in range(2,11):
		farm.day=next_day
		farm.family.talk(farm,0)
	visit("heart_0",10,600)
	check(mark("heart_0")=="!" and "추억" in town.hint(),"story available")
	selected=-1
	key(KEY_F2)
	check(selected==0,"F2 reaches the same person")
	farm.family.story(farm,0)
	check(mark("heart_0")=="...","story no longer offered")
	town.suspended=true
	check(town._npc_cues().is_empty(),"no badges under modals")
	town.suspended=false
	check(Cue.mark_for(farm,{"opacity":0.3},false)=="","no badge while fading")
	for zoom in [0.50,0.67,0.94,1.20]:
		town.lens=zoom
		for scene in [["mail",1,469],["grandma",5,714],["courier",15,504],["firefighter",2,688],["constable",1,678],["heart_2",2,600]]:
			visit(scene[0],scene[1],scene[2])
			var rows:=town._npc_cues()
			check(not rows.is_empty() and rows[0].id==scene[0],"closest badge first "+str(scene))
			check(rows.size()<=Cue.LIMIT,"limit density")
			var used:=[]
			for row in rows:
				for box in [row.box,row.get("label",Rect2())]:
					if not box.has_area(): continue
					check(Area.PLAY.encloses(box),"no HUD clipping")
					for prior in used: check(not box.intersects(prior),"no overlap between labels and cues")
					used.append(box)
			town._npc_obstacles.append_array(used)
			for row in town._npc_cues():
				for prior in used: check(not row.box.intersects(prior),"preserve building names")
	town.close_region()
	for location in ["creek","coast","reservoir"]:
		town.open_region(farm,location)
		town.lens=1.0
		visit(location,1,600)
		check(mark(location)=="?",location+" new greeting")
		key(KEY_T)
		check(mark(location)=="...",location+" after greeting")
		town.close_region()
	check(town._npc_cues().is_empty(),"no ghosts after leaving")
	town.queue_free()
	await process_frame
	print("NPC CUES ",checks," checks, ",failures," failures")
	quit(int(failures>0))
