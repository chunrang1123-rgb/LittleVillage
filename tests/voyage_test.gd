extends SceneTree
## Exercise the live Main input stack, not separate instances of the overlays.
## Set dates and positions, then use the same buttons as in a desktop session.
const Scene:=preload("res://scenes/main.tscn")
const State:=preload("res://scripts/game_state.gd")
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
	var prefix:="user://qa_voyage_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	var v=area.voyage
	var water=farm.fishing
	farm.day=20
	farm.coins=2500
	farm.minute_of_day=440
	check(area.open_region(farm,"coast"),"arrive on coast")
	area.set_process(false)
	area.avatar=v.PORT
	tap(KEY_E)
	check(v.mode=="choose" and area.browsing(),"port options")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(v.mode=="choose" and v.notice.contains("21일"),"not today")
	v.click(area,Vector2(570,18))
	check(v.mode=="","close by click")
	farm.day=21
	check(water._active_pool(farm,"island")==["fish_moonfin"],"island standard species")
	area.avatar=area.FISHING.coast
	tap(KEY_R)
	check(v.mode=="gear","open tackle case")
	var before:=farm.minute_of_day
	w._physics_process(2.0)
	check(before==farm.minute_of_day,"pause clock in tackle case")
	tap(KEY_3)
	tap(KEY_ENTER)
	check(water.rod_grade==2 and farm.coins==700,"trade in rod")
	check(not water._active_pool(farm,"island").has("fish_star"),"rare needs premium bait too")
	v.click(area,Vector2(128,192))
	v.click(area,Vector2(128,192))
	check(water.bait==3 and water.use_bait and farm.coins==685,"bait by click")
	check(water._active_pool(farm,"island").has("fish_star"),"premium access")
	tap(KEY_1)
	tap(KEY_ENTER)
	check(water.status(farm,"net").remaining==180,"net countdown")
	var saved:=farm.snapshot()
	var second:=State.new()
	check(second.restore(saved) and second.fishing.snapshot()==water.snapshot(),"travel kit and deployed net round trip")
	tap(KEY_ESCAPE)
	area.avatar=v.PORT
	tap(KEY_E)
	v.click(area,Vector2(434,150))
	v.click(area,Vector2(434,150))
	check(v.mode=="sail" and v.destination=="island","click to set sail")
	v.advance(area,3.1)
	check(v.mode=="island" and not area.browsing() and v.feet==v.MOOR,"island landing")
	key(KEY_D,true)
	for i in 58: v.advance(area,1.0/12.0)
	key(KEY_D,false)
	check(v.feet.distance_to(v.COVE)<40,"walk along ridge")
	tap(KEY_E)
	check(w.angling.visible and area.suspended and w.angling.site_id=="island","start fishing")
	tap(KEY_ESCAPE)
	check(not w.angling.visible and not area.suspended and v.mode=="island","cancel back to inlet")
	tap(KEY_ESCAPE)
	check(v.mode=="" and area.avatar==v.PORT,"return to port")
	tap(KEY_E)
	tap(KEY_ENTER)
	v.advance(area,3.1)
	check(v.mode=="boat","ordinary offshore")
	tap(KEY_E)
	check(w.angling.visible and w.angling.site_id=="boat","deck fishing")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	area.avatar=v.ROCKS
	tap(KEY_E)
	check(w.angling.visible and w.angling.site_id=="rocks","coastal rocks")
	tap(KEY_ESCAPE)
	check(water.bait==3 and water.remaining(21)==3,"no spending on cancel")
	area.close_region()
	check(v.mode=="","clear on leaving")
	w.queue_free()
	await process_frame
	await process_frame
	Art.clear_cache()
	print("VOYAGE ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
