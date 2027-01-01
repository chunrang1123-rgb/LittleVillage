extends SceneTree
const Farm:=preload("res://scripts/game_state.gd")
const Dol:=preload("res://scripts/doljabi.gd")
const Art:=preload("res://scripts/minhwa_art.gd")
const Scene:=preload("res://scenes/main.tscn")
var total:=0
var failed:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	total+=1
	if ok:return
	failed+=1
	printerr("FAIL ",label)

func grow(f:Farm,siblings:=false)->void:
	f.start_farm()
	var kin=f.family
	f.add_item("carrot",20)
	for d in range(1,20):
		f.day=d
		kin.talk(f,0)
		kin.gift(f,0,"carrot")
		kin.story(f,0)
		if d==8:kin.confess(f,0)
		if d in [9,11,13]:kin.date(f,0)
	f.day=64
	kin.propose(f,0)
	f.day=65
	kin.wedding(f,0)
	f.day=93
	kin.welcome(f,"하늘")
	if siblings:
		f.day=177
		kin.welcome(f,"나래")
	check(kin.children.size()==1+int(siblings),"family in farm")

func roundtrip(f:Farm,label:String)->void:
	var copy:=Farm.new()
	var save:=f.snapshot()
	check(copy.restore(JSON.parse_string(JSON.stringify(save))) and copy.snapshot()==save,label)

func locks()->void:
	var f:=Farm.new()
	grow(f,true)
	var family=f.family
	f.day=204
	var before:=f.snapshot()
	check(not Dol.choose(family,0,f.day,"bow") and before==f.snapshot(),"day before first birthday")
	f.day=205
	check(Dol.available(family,f.day) and not Dol.ready(family,1,f.day),"individual birthdays")
	check(not Dol.choose(family,0,f.day,"invalid") and not Dol.choose(family,2,f.day,"bow"),"bad choices")
	check(Dol.choose(family,0,f.day,"thread"),"first birthday is inclusive")
	check(not Dol.choose(family,0,f.day,"bow") and not Dol.available(family,f.day),"no reroll")
	f.day=1230
	roundtrip(f,"legacy child without keepsake")
	check(Dol.choose(family,1,f.day,"book"),"second can choose even in year eleven")
	check(Dol.picked(family,0)=="thread" and Dol.picked(family,1)=="book","siblings keep separate talents")
	roundtrip(f,"two keepsakes")
	var original:Dictionary=family.snapshot()
	for pair in [["dol",12],["dol","unknown"],["dol_day",1231],["dol_day",204],["dol_day",210.1],["alien",1]]:
		var bad:=original.duplicate(true)
		bad.children[0][pair[0]]=pair[1]
		check(not family.restore(bad,f.day) and family.snapshot()==original,"reject "+str(pair))
	var missing:=original.duplicate(true)
	missing.children[0].erase("dol")
	check(not family.restore(missing,f.day),"no half-written choices")

func rewards()->void:
	var f:=Farm.new()
	grow(f,true)
	f.day=289
	Dol.choose(f.family,0,f.day,"thread")
	Dol.choose(f.family,1,f.day,"bow")
	f.vitals.spend(75,20)
	f.vitals.damage(8)
	f.family.help_farm(f,"rest")
	check(f.vitals.stamina==58 and f.vitals.mana==25 and f.vitals.health==26,"thread and bow bonuses")
	var after:=f.snapshot()
	f.family.help_farm(f,"rest")
	check(after==f.snapshot(),"no repeat bonus")
	f.day=317
	f.family.help_farm(f,"rest")
	check(f.vitals.stamina==91 and f.vitals.mana==35 and f.vitals.health==30,"apprentice thread")
	f.day=512
	check(f.party.reason(f,1)!="","no early hunt")
	f.day=513
	f.party.choose(f,1)
	check(f.party.assist(f)==3,"bow when grown up")
	f.vitals.damage(7)
	f.family.help_farm(f,"rest")
	check(f.vitals.health==23,"hunter away cannot help twice")
	f.day+=1
	f.party.choose(f,-1)
	f.family.help_farm(f,"rest")
	check(f.vitals.health==27,"bow can heal when other pools full")
	roundtrip(f,"bow and thread")
	f=Farm.new()
	grow(f)
	f.day=205
	Dol.choose(f.family,0,f.day,"book")
	for day in [205,317,318]:
		f.day=day
		var plant:=f.hillside_id()
		var desired:=2 if day==205 else 3
		if day==318:
			f.add_item(plant,f.MAX_ITEM_COUNT-f.item_count(plant)-1)
			desired=1
		var count:=f.item_count(plant)
		f.family.help_farm(f,"forage")
		check(f.item_count(plant)==count+desired,"book "+str(day))
	roundtrip(f,"full basket")
	f=Farm.new()
	grow(f)
	f.day=317
	Dol.choose(f.family,0,f.day,"rice")
	for i in 4:f._apply_action(i,0)
	f.household.tasks=8
	f.household.set_family(f,true)
	f.household.dawn(f)
	check(f.household.watered==4 and f.household.paid==0 and f.household.child_mask==1,"rice apprentice adds one slot")
	roundtrip(f,"extra chore valid")
	f=Farm.new()
	grow(f)
	f.day=205
	Dol.choose(f.family,0,f.day,"rice")
	f.day=317
	f.add_item("carrot_seed",6)
	for i in 6:
		f.tilled[i]=true
		check(f._sow_plot(i,"carrot"),"sow carrots")
	f.family.help_farm(f,"water")
	check(f.crop_states.count(Farm.CropState.WATERED)==5,"rice manual watering")

func tap(code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)

func run()->void:
	locks()
	rewards()
	var w=Scene.instantiate()
	var p:="user://qa_dol_%d_"%OS.get_process_id()
	w.manual_path=p+"manual.json"
	w.night_path=p+"night.json"
	w.options_path=p+"options.cfg"
	root.add_child(w)
	w.toolbelt_view._layout_path=p+"tools.json"
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	var f:Farm=w.state
	grow(f,true)
	var ui=w.hearts
	f.day=205
	f.minute_of_day=1090
	tap(KEY_F2)
	tap(KEY_5)
	check(ui.page=="children" and ui._buttons.size()==4,"family menu")
	await process_frame
	tap(KEY_4)
	check(ui.page=="children" and not ui.note.is_empty(),"second child too young")
	tap(KEY_3)
	check(ui.page=="dols" and ui._buttons.size()==4,"four objects")
	await process_frame
	tap(KEY_3)
	check(ui.page=="ask","confirm")
	await process_frame
	tap(KEY_N)
	check(ui.page=="dols" and Dol.picked(f.family,0)=="","no mutation on decline")
	tap(KEY_1)
	tap(KEY_Y)
	check(ui.page=="scene" and Dol.picked(f.family,0)=="rice","decide")
	await process_frame
	tap(KEY_ENTER)
	var saved:=f.snapshot()
	tap(KEY_3)
	check(ui.page=="scene" and f.snapshot()==saved,"replay is read-only")
	tap(KEY_ENTER)
	tap(KEY_1)
	check(ui.page=="scene" and "논밭지기" in ui._heading and "물조리개" in ui._line,"first birthday shapes daily speech")
	tap(KEY_F2)
	roundtrip(f,"birthday via UI")
	w.queue_free()
	await process_frame
	await process_frame
	Art.clear_cache()
	print("DOLJABI ",total," checks, ",failed," failures")
	quit(int(failed!=0))
