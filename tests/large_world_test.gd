extends SceneTree
## Exercise the live Main input stack, not separate instances of the overlays.
## Only the chosen hour, a few positions and test supplies are staged.
const Scene:=preload("res://scenes/main.tscn")
const State:=preload("res://scripts/game_state.gd")
const D:=preload("res://scripts/district.gd")
const Food:=preload("res://scripts/eateries.gd")
const Art:=preload("res://scripts/minhwa_art.gd")
var w
var farm:State
var area
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=15: printerr("FAIL ",note)

func key(code:int,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	root.push_input(event,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func run()->void:
	var prefix:="user://qa_district_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	w=Scene.instantiate()
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"dawn.json"
	w.options_path=prefix+"options.cfg"
	root.add_child(w)
	w.set_physics_process(false)
	w.toolbelt_view._layout_path=prefix+"tools.json"
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	farm=w.state
	area=w.regions
	check(not w._modal_open(),"at home")
	enter("village")
	cross(KEY_RIGHT,1)
	guide(D.DINERS)
	streets()
	restaurants()
	old_exit()
	enter("westfield")
	cross(KEY_LEFT,-1)
	guide(D.SITES)
	streets()
	work_and_buy()
	save_and_load()
	for path in [w.options_path,w.manual_path,w.night_path,w.toolbelt_view._layout_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	area=null
	farm=null
	Art.clear_cache()
	print("LARGE WORLD ",checks," checks, ",errors," failures")
	quit(int(errors!=0))

func enter(id:String)->void:
	w.player=w.EXITS[id]
	tap(KEY_E)
	check(area.visible and area.id==id and not area.browsing(),"walk through "+id+" gate")
	area.set_process(false)

func cross(code:int,side:int)->void:
	var id:String=area.id
	var at:Vector2=area.avatar
	var initial:=D.camera(id,at)
	var previous:=initial
	var uninterrupted:=true
	key(code,true)
	for i in 145:
		area._process(0.1)
		w._physics_process(0.1)
		var camera:=D.camera(id,area.avatar)
		var motion:float=(camera.x-previous.x)*side
		if motion<0 or motion>10 or not D.OLD.has_point(area.avatar-camera): uninterrupted=false
		if area.id!=id or area.browsing() or area.blocked(area.avatar): uninterrupted=false
		previous=camera
	key(code,false)
	check(uninterrupted,"continuous camera and open road in "+id)
	check((area.avatar.x-at.x)*side>D.OLD.size.x*1.8 and (previous.x-initial.x)*side>D.OLD.size.x,"held arrow scrolls more than a screen in "+id)
	check(farm.companion.kind=="dog" and area.pet_position.distance_to(area.avatar)<96 and area.facing.x==side,"pet and facing follow scrolling avatar")
	check(area.hint().contains("M ") or not area.hint().is_empty(),"region prompt survives scrolling")

func frozen(context:String)->void:
	var pos:Vector2=area.avatar
	var clock:float=area._clock
	var before:=farm.snapshot()
	tap(KEY_K)
	tap(KEY_O)
	tap(KEY_E)
	key(KEY_RIGHT,true)
	w._physics_process(62.0)
	area._process(1.0)
	key(KEY_RIGHT,false)
	check(before==farm.snapshot() and clock==area._clock and pos==area.avatar,"clock and controls paused during "+context)
	check(not w.skills_view.visible and not FileAccess.file_exists(w.manual_path),"no farm shortcut through "+context)

func guide(places:Array)->void:
	var pos:Vector2=area.avatar
	for i in places.size():
		tap(KEY_M)
		check(area.suspended and area.guide.visible,"M opens map")
		frozen("map")
		tap(KEY_1+i)
		check(area.guide.selected==i,"number selects "+str(i))
		var name_:String=area.guide.entries[i][0]
		tap(KEY_ENTER)
		check(not area.suspended and not area.browsing() and area.guide.goal==name_,"Enter pins "+name_)
		check(area.guide.target==D.entrance(places[i]) and not area.guide.route.is_empty(),"route to "+name_)
		var clear:=true
		for point in area.guide.route:
			if area.blocked(point): clear=false
		check(clear and pos==area.avatar,"walkable path without teleporting to "+name_)
	tap(KEY_M)
	tap(KEY_X)
	check(not area.browsing() and not area.suspended and area.guide.goal=="" and area.guide.route.is_empty(),"X clears directions")
	area._process(0.1)
	check(pos==area.avatar,"held key forgotten after map closes")

func streets()->void:
	# Use the real map, including its old buildings and new river and bridges.
	var before:=farm.minute_of_day
	var encounters:={}
	var bad:={}
	for minute in range(360,1440,3):
		farm.minute_of_day=minute
		for person in area.residents():
			if area.blocked(person.pos): bad[person.id]=person.pos
			if person.id.begins_with("cook_") or person.id.begins_with("visitor_") or person.id.begins_with("helper_") or person.id.begins_with("stroll_"):
				encounters[person.id]=true
	check(bad.is_empty(),"no added or existing resident walks into a blocker "+str(bad))
	check(encounters.size()==(16 if area.id=="village" else 6),"all new neighbours on map")
	farm.minute_of_day=before

func restaurants()->void:
	area.avatar=D.entrance(D.DINERS[0])
	tap(KEY_E)
	check(not area.browsing() and area.message.contains(Food.PLACES[0].hours),"closed shop reports hours")
	farm.minute_of_day=1120
	farm.coins=1400
	for i in D.DINERS.size():
		var entry:=D.entrance(D.DINERS[i])
		var shop:Dictionary=Food.PLACES[i]
		area.avatar=entry
		check(not area.blocked(entry) and area.hint().contains(shop.title),"matching door for "+shop.title)
		farm.vitals.spend(51)
		var coins:=farm.coins
		var stamina:=farm.vitals.stamina
		tap(KEY_E)
		check(area.suspended and area.dining.visible and area.dining.shop==i,"menu opens at "+shop.title)
		frozen(shop.title)
		if i==Food.CAFE:
			check(area.dining.selected==4,"right arrow changes the cafe tab without moving the player")
			tap(KEY_LEFT)
			check(area.dining.selected==0,"return to coffee before ordering")
		tap(KEY_ENTER)
		check(farm.coins==coins-shop.menu[0].price and farm.vitals.stamina>stamina,"one meal at "+shop.title)
		tap(KEY_ESCAPE)
		check(not area.browsing() and not area.suspended and area.avatar==entry and area.id=="village" and area.visible,"Esc returns to counter")

func old_exit()->void:
	area.avatar=area.GATES.village[1][1]
	tap(KEY_E)
	check(area.id=="coast" and D.camera(area.id,area.avatar)==Vector2.ZERO,"coast retains its small map")
	tap(KEY_E)
	check(area.id=="village" and area.avatar.x>1000 and not area.blocked(area.avatar),"return at eastern edge")
	tap(KEY_ESCAPE)
	check(not area.visible and w.player==w.EXITS.village and not w._modal_open(),"Esc returns through the correct gate")

func work_and_buy()->void:
	farm.minute_of_day=farm.WAKE_MINUTE  # Six paid shifts now take most of a day.
	farm.coins=0
	farm.vitals.refill()
	var earned:=0
	for i in D.SITES.size():
		var door:=D.entrance(D.SITES[i])
		area.avatar=door
		var row:Dictionary=farm.coop.rows(farm)[i]
		check(not area.blocked(door) and area.hint().contains(row.title),"work door "+row.title)
		tap(KEY_E)
		check(area.estate.visible and area.estate.index==i and area.suspended,"work opens at "+row.title)
		frozen(row.title)
		tap(KEY_SPACE)
		check(farm.coins==earned,"first step unpaid")
		tap(KEY_SPACE)
		earned+=row.wage
		check(farm.coins==earned and farm.coop.rows(farm)[i].worked,"paid from a zero starting balance")
		tap(KEY_ESCAPE)
		check(area.visible and not area.browsing() and not area.suspended and area.avatar==door,"step outside after shift")
	tap(KEY_ESCAPE)
	check(not area.visible and w.player==w.EXITS.westfield,"return from work")
	w.player=w.SLEEP
	tap(KEY_E)
	check(farm.day==2 and FileAccess.file_exists(w.night_path),"day rolled over and auto saved")
	enter("westfield")
	area.avatar=D.entrance(D.SITES[0])
	var offer:Dictionary=farm.coop.rows(farm)[0]
	check(offer.can_act and not offer.worked,"next-day shift available")
	tap(KEY_E)
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	var before:=farm.coins
	check(before==earned+offer.wage and not farm.coop.rows(farm)[0].can_upgrade,"two shifts no longer buy out a farm")
	tap(KEY_U)
	check(not area.estate.confirming,"no premature purchase confirmation")
	tap(KEY_ESCAPE)
	for i in 6:
		farm.sleep_until_morning()
		farm.coop.act(farm,0)
	farm.day=336
	farm.coins=20000+farm.bills.quote(farm).total # keep the original purchasing budget after winter bills
	tap(KEY_E)
	tap(KEY_U)
	check(not area.estate.confirming,"even a rich apprentice waits until the next year")
	tap(KEY_ESCAPE)
	farm.sleep_until_morning()
	before=farm.coins
	tap(KEY_E)
	check(farm.coop.rows(farm)[0].can_upgrade,"qualified for processing at spring of fourth year")
	tap(KEY_U)
	check(area.estate.confirming and farm.coins==before,"U waits for confirmation")
	tap(KEY_ENTER)
	check(farm.coop.stage(0)==1 and farm.coins==before-offer.price,"Enter purchases once")
	farm.add_item("carrot",1)
	tap(KEY_SPACE)
	check(farm.coop.rows(farm)[0].processing and farm.item_count("carrot")==0,"first processing batch")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(not area.browsing() and not area.visible and not w._modal_open(),"work overlay leaves no lock")

func save_and_load()->void:
	var saved:=farm.snapshot()
	tap(KEY_K)
	check(FileAccess.file_exists(w.manual_path),"K writes independent slot")
	farm.coop=State.Cooperative.new()
	farm.coins=0
	farm.add_item("carrot",4)
	tap(KEY_L)
	check(w.state.snapshot()==saved and w.state.coop.rows(w.state)[0].processing,"L restores work, money and inventory")
	enter("westfield")
	area.avatar=D.entrance(D.SITES[0])
	tap(KEY_E)
	check(area.estate.visible and area.estate.index==0,"reopen purchased site after loading")
	tap(KEY_ESCAPE)
	w.state.minute_of_day=119
	w._physics_process(1.5)
	check(not area.visible and not area.browsing() and w.state.day==338 and w.player==w.SLEEP,"02:00 closes district and returns home")
