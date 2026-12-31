extends SceneTree
## Real transactions and saves for tools, field work, mushroom logs and the market.
const State = preload("res://scripts/game_state.gd")
const Save = preload("res://scripts/save_store.gd")
const Night = preload("res://scripts/night_save.gd")
const Region = preload("res://scripts/region_map.gd")
var checks := 0
var errors := 0
var requests := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",why)

func run() -> void:
	tools()
	mushrooms()
	machines()
	market()
	saves()
	market_entry()
	await process_frame
	print("FARM PROGRESS %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))

func powered() -> State:
	var s := State.new()
	s.coins = 4000
	s.add_item("wood",8)
	s.add_item("iron",6)
	s.add_item("copper",5)
	s.upgrade_tools()
	s.upgrade_tools()
	return s

func tools() -> void:
	var s := State.new()
	check(s.tool_grade==1 and s.tool_label("hoe")=="작은 호미" and s.tool_label("sickle")=="손낫","starter labels")
	check(s.tool_label("milk_pail")=="착유통" and s.work_cost(21)==4,"unchanged tools and starting stamina cost")
	s.add_item("wood",6)
	s.add_item("iron",6)
	var before := s.snapshot()
	s.upgrade_tools()
	s.mechanize(21)
	s.toggle_auto_reap()
	check(before==s.snapshot(),"unaffordable upgrade and disabled actions are free")
	s.coins=4000
	s.upgrade_tools()
	check(s.tool_grade==2 and s.coins==3200 and s.item_count("iron")==4 and s.item_count("wood")==4,"steel payment")
	check(s.tool_label("hoe")=="강철 호미" and s.tool_label("sickle")=="강철 낫" and s.work_cost(21)==3,"steel equipment")
	before = s.snapshot()
	s.upgrade_tools()
	check(before==s.snapshot(),"missing last ingredient does not consume earlier ones")
	s.add_item("copper",3)
	s.upgrade_tools()
	check(s.tool_grade==3 and s.coins==0 and s.item_count("wood")+s.item_count("copper")+s.item_count("iron")==0,"powered payment")
	check(s.tool_label("hoe")=="동력 관리기" and s.tool_label("sickle")=="전동 수확기" and s.work_cost(21)==2,"powered tools")
	before = s.snapshot()
	s.upgrade_tools()
	s.mechanize(0)
	s.mechanize(7)
	s.toggle_auto_reap()
	check(before==s.snapshot(),"no grade 4, automation without irrigation, automatic seeding or livestock work")
	s.vitals.stamina=5
	s.mechanize(28)
	check(s.tilled.count(true)==6 and s.tilled[11] and s.tilled[4] and s.vitals.stamina==1,"powered tilling wraps from target within the west field and stops on fatigue")
	s.vitals.refill()
	s.mechanize(22)
	check(s.tilled.count(true)==12,"remaining ground tilled")
	for target in [0,1,21]: s.perform_action(target)
	var energy := s.vitals.stamina
	s.mechanize(0)
	check(s.crop_states.count(State.CropState.WATERED)==2 and s.crop_states[4]==State.CropState.PLANTED and s.vitals.stamina==energy-4,"batch watering stays in the chosen field")
	s.mechanize(21)
	for i in range(3): s.sleep_until_morning()
	check(s.work_cost(0)==1 and s.harvest_ready(21),"discounted harvest")
	s.mechanize(1)
	check(s.crop_states.count(State.CropState.RIPE)==1 and s.harvest_ready(21) and s.carrots>=2,"powered harvest respects separate field")
	var harvest := s.carrots
	s.mechanize(21)
	check(s.carrots>harvest and State.new().restore(s.snapshot()),"west field harvest and roundtrip")

func mushrooms() -> void:
	var s := State.new()
	s.add_item("wood",1)
	var first := s.snapshot()
	s.mushroom_action()
	check(s.snapshot()==first,"two logs required")
	s.add_item("wood",1)
	s.mushroom_action()
	check(s.mushroom_day==1 and s.item_count("wood")==0,"logs paid once")
	for i in range(3):
		var before := s.snapshot()
		s.mushroom_action()
		check(before==s.snapshot(),"no early mushrooms on day %d" % s.day)
		s.sleep_until_morning()
	s.add_item("shiitake",State.MAX_ITEM_COUNT-1)
	var full := s.snapshot()
	s.mushroom_action()
	check(full==s.snapshot(),"full stack retains ready mushrooms")
	s.remove_item("shiitake",State.MAX_ITEM_COUNT-1)
	s.mushroom_action()
	s.mushroom_action()
	check(s.mushroom_day==0 and s.item_count("shiitake")==2,"exactly two mushrooms after three days")
	s.day=State.MAX_DAY-2
	s.add_item("wood",2)
	s.mushroom_action()
	check(s.mushroom_day==0 and s.item_count("wood")==2,"no unreachable mushroom crop at date limit")

func machines() -> void:
	var s := powered()
	s.forge("irrigator")
	s.toggle_auto_reap()
	check(s.auto_reap and s.item_count("irrigator")==1,"irrigation and grade 3 unlock automatic harvesting")
	s.perform_action(0)
	s.perform_action(21)
	s.select_crop("cucumber")
	s.add_item("cucumber_seed",1)
	s.perform_action(21)
	s.sleep_until_morning()
	s.sleep_until_morning()
	check(s.carrots==0 and s.item_count("cucumber")==0,"no premature harvest")
	s.tick(State.ACTIVE_MINUTES)
	check(s.day==4 and s.carrots>0 and s.vitals.stamina==State.Vitals.MAX_STAMINA,"02:00 auto sleep harvest preserves dawn stamina")
	check(s.item_count("cucumber")>0 and s.harvest_round(4)==2 and s.crop_states[4]==State.CropState.WATERED,"repeat crop begins next round automatically")
	var count := s.item_count("cucumber")
	s.toggle_auto_reap()
	for i in range(3): s.sleep_until_morning()
	check(not s.auto_reap and s.harvest_ready(21) and count==s.item_count("cucumber"),"disable keeps ripe crop")
	s.toggle_auto_reap()
	s.sleep_until_morning()
	check(s.item_count("cucumber")>count and s.harvest_round(4)==3,"manual sleep reaps on next dawn")
	s.add_item("cucumber",State.MAX_ITEM_COUNT-s.item_count("cucumber"))
	for i in range(3): s.sleep_until_morning()
	check(s.harvest_ready(21) and s.item_count("cucumber")==State.MAX_ITEM_COUNT,"bag overflow retains ripe crop")
	s.remove_item("cucumber",10)
	s.sleep_until_morning()
	check(s.crop_states[4]==State.CropState.EMPTY and s.item_count("cucumber")>State.MAX_ITEM_COUNT-10,"retry after room opens")
	check(State.new().restore(s.snapshot()),"automated harvest state roundtrip")

func market() -> void:
	var s := State.new()
	s.add_item("shiitake",4)
	s.add_item("wood",2)
	var before := s.snapshot()
	s.stall_sell("shiitake",2)
	check(s.stall_prices().is_empty() and before==s.snapshot(),"closed market rejects sales")
	s.day=5
	var prices := s.stall_prices()
	check(prices.shiitake==504 and prices.milk==324 and prices.egg==114 and prices.truffle==648,"fresh produce and livestock prices")
	for id in prices:
		check(prices[id]==roundi(s.sale_prices()[id]*(1.30 if id in ["wild_chive","mountain_garlic"] else 1.20)),"premium "+id)
	prices.shiitake=1
	check(s.stall_prices().shiitake==504 and s.sale_prices().shiitake==420,"quotes detached from both price lists")
	before=s.snapshot()
	for n in [0,-1,5,State.MAX_ITEM_COUNT+1]: s.stall_sell("shiitake",n)
	s.stall_sell("wood",1)
	s.stall_sell("no_such_item",1)
	check(s.snapshot()==before,"bad quantities, raw timber and unknown goods rejected atomically")
	s.stall_sell("shiitake",2)
	s.sell_goods({"shiitake":1})
	check(s.coins==State.START_COINS+1008+420 and s.item_count("shiitake")==1,"market and regular sales keep separate prices")
	s.coins=State.MAX_COINS-503
	before=s.snapshot()
	s.stall_sell("shiitake",1)
	check(before==s.snapshot(),"wallet overflow leaves stock intact")
	s.coins-=1
	s.stall_sell("shiitake",1)
	check(s.coins==State.MAX_COINS and s.item_count("shiitake")==0,"wallet exact limit")

func saves() -> void:
	var s := powered()
	s.forge("irrigator")
	s.toggle_auto_reap()
	s.day=85
	s.snowman_stage=3
	s.add_item("wood",2)
	s.mushroom_action()
	var data := s.snapshot()
	var loaded := State.new()
	check(loaded.restore(data) and loaded.snapshot()==data,"all new values roundtrip")
	var stem := "user://farmprog%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	for store in [Save,Night]:
		var path := stem+("night" if store==Night else "manual")+".json"
		check(store.save_game(s,Vector2(372,223),path).is_empty(),"slot written")
		var restored := State.new()
		check(store.load_game(restored,path).ok and restored.snapshot()==data,"file roundtrip")
		for suffix in ["",".tmp",".rollback",".bak"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	var bad_fields := {"tool_grade":[null,0,-1,4,1.5,true,"2",INF,NAN], "auto_reap":[null,1,"true",[]],
		"mushroom_day":[-4,86,1.5,"1",true,null],"snowman_stage":[0,4,null,"3",2.2]}
	for field in bad_fields:
		for value in bad_fields[field]:
			var bad := data.duplicate(true)
			bad[field]=value
			check(not loaded.restore(bad) and loaded.snapshot()==data,"reject malformed "+field)
	for n in range(5):
		var bad := data.duplicate(true)
		match n:
			0: bad.inventory.erase("irrigator")
			1: bad.tool_grade=2
			2: bad.day=86
			3: bad.industry.tree_states[0]=999
			4:
				bad.schema_version=9
				bad.erase("crop_care")
				bad.erase("snowman_stage")
		check(not loaded.restore(bad) and loaded.snapshot()==data,"reject inconsistent snapshot %d without partial restore" % n)
	s.sleep_until_morning()
	check(s.snowman_stage==0 and s.mushroom_day==85,"snowman resets at dawn but logs persist")
	var old := State.new().snapshot()
	check(loaded.restore(old) and loaded.snapshot()==old and loaded.tool_grade==1 and loaded.mushroom_day==0 and not loaded.auto_reap and loaded.snowman_stage==0,"older save defaults clear new progress")

func market_entry() -> void:
	var area := Region.new()
	root.add_child(area)
	area.stall_requested.connect(func(): requests+=1)
	var s := State.new()
	area.open_region(s,"village")
	area.avatar=Region.SHOPS[3][1]
	var key := InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_F
	area._input(key)
	check(requests==0,"closed stall keyboard blocked")
	s.day=5
	area._input(key)
	check(requests==1 and area.hint().contains("좌판"),"village keyboard entry")
	area.interact()
	var click := InputEventMouseButton.new()
	click.position=area.get_global_transform_with_canvas()*Region.STALL_BUTTON.get_center()
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	area._input(click)
	check(requests==2 and area._shop.is_empty(),"switch from market purchases by mouse")
	area.interact()
	area._input(key)
	check(requests==3 and area._shop.is_empty(),"switch from market purchases by keyboard")
	area.suspended=true
	area._input(key)
	check(requests==3,"no nested openings")
	area.queue_free()
