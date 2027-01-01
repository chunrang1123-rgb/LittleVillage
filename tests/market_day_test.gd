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
	var prefix:="user://qa_market_day_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	var ui=area.kitchen_day
	var market:Vector2=area.SHOPS[3][1]
	farm.day=10
	farm.minute_of_day=672
	check(area.open_region(farm,"village"),"visit on market morning")
	area.set_process(false)
	area.avatar=market
	var vendor:Dictionary=area._nearest()
	check(vendor.get("id","")=="market" and market.distance_to(vendor.pos)>20,"room to greet vendor")
	tap(KEY_T)
	var greeting:String=area.message
	check(greeting.begins_with("장터 옥분"),"market invitation")
	area.close_region()
	farm.day=1
	farm.minute_of_day=479
	check(area.open_region(farm,"village"),"arrive in village")
	area.set_process(false)
	area.avatar=market
	tap(KEY_B)
	check(not ui.visible and not area.suspended,"wait until eight")
	farm.minute_of_day=480
	area.avatar=Vector2(52,240)
	tap(KEY_B)
	check(not ui.visible,"must reach market")
	tap(KEY_M)
	tap(KEY_0)
	check(area.guide.visible and area.guide.entries[area.guide.selected][1]==market,"map shortcut")
	tap(KEY_ENTER)
	check(area.guide.target==market and not area.suspended,"map pin")
	area.avatar=market
	tap(KEY_E)
	check(area._shop=="" and "B" in area.hint(),"welcome activity without early trading")
	tap(KEY_F)
	check(not w.stall.visible,"no day one stall")
	tap(KEY_B)
	check(ui.visible and area.suspended and area.browsing(),"class opens")
	ui.set_process(false)
	w._physics_process(5.0)
	check(farm.minute_of_day==480,"clock pauses")
	tap(KEY_1)
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	check(ui._mistakes==1 and ui.progress==0,"miss without progress")
	key(KEY_SPACE,true)
	ui._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ui._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	key(KEY_SPACE,false)
	check(ui.progress==0 and ui._hold==0,"focus cancels hold")
	tap(KEY_ESCAPE)
	check(ui.phase==ui.MENU and not farm.kitchen.learned("cook_ongsimi"),"cancel safe")
	for i in 4:
		tap(KEY_1+i)
		tap(KEY_ENTER)
		var food:String=ui.recipe()
		check(ui.phase==ui.COOK and ui.choice==i,"start "+food)
		if i==0: tap(KEY_S)
		check(ui.slow,"slower mode")
		for step in ui.COUNTS[i]:
			if ui._uses_arrows():
				tap(KEY_LEFT if ui._arrow()==KEY_RIGHT else KEY_RIGHT)
				check(ui.progress==step,"wrong side "+food)
				tap(ui._arrow())
			else:
				if i==0: key(KEY_SPACE,true)
				for tick in 340:
					ui._process(1.0/30)
					if ui._aim(): break
				if i==0: key(KEY_SPACE,false)
				else: tap(KEY_SPACE)
			check(ui.progress==step+1,"hand motion "+food)
		check(ui.phase==ui.FINISH and farm.kitchen.learned(food) and farm.item_count(food)==1,"learn "+food)
		tap(KEY_ENTER)
		check(ui.phase==ui.MENU,"return to menu")
	tap(KEY_3)
	tap(KEY_ENTER)
	for j in 6: tap(KEY_LEFT if j%2==0 else KEY_RIGHT)
	check(ui.phase==ui.FINISH and not ui._fresh and farm.item_count(ui.recipe())==1,"free practice without duplicate")
	tap(KEY_ESCAPE)
	tap(KEY_5)
	tap(KEY_ENTER)
	check(ui.rhythm.visible,"perform")
	var before:bool=w.music_enabled
	tap(KEY_M)
	check(w.music_enabled!=before and ui.rhythm.listening==w.music_enabled,"sound support")
	tap(KEY_M)
	tap(KEY_SPACE)
	tap(KEY_F)
	check(not w.stall.visible and not w.book.visible,"no leaked play keys")
	tap(KEY_ESCAPE)
	check(not ui.rhythm.visible and ui.visible and area.browsing(),"back to market")
	tap(KEY_ESCAPE)
	check(not ui.visible and not area.browsing() and not area.suspended,"resume walking")
	farm.day=2
	tap(KEY_B)
	check(not ui.visible,"ordinary day")
	farm.day=5
	farm.minute_of_day=672
	tap(KEY_T)
	check("네 가지" in area.message and area.message!=greeting,"vendor remembers lessons")
	farm.minute_of_day=1080
	tap(KEY_B)
	check(not ui.visible,"end time exclusive")
	farm.minute_of_day=1079
	tap(KEY_E)
	check(area._shop=="market","shop unaffected")
	tap(KEY_B)
	check(ui.visible and area._shop=="","shop to kitchen")
	area.close_region()
	check(not ui.visible and not area.suspended and not area.browsing(),"leave town cleanly")
	w.queue_free()
	await process_frame
	await process_frame
	Art.clear_cache()
	print("MARKET DAY ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
