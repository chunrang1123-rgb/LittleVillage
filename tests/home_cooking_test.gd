extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
const Stove = preload("res://scripts/home_cooking.gd")
const Recipes = preload("res://scripts/seasonal_kitchen.gd")
const POTATO := "cook_potato_pancake"
var checks := 0
var failures := 0
var exits := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize() -> void:
	run.call_deferred()

func select_dish(v: Stove, id: String) -> void:
	for i in v.dishes.size():
		if v.dish==id: return
		v.handle(KEY_DOWN)
	check(false,"dish not listed "+id)

func make_dish(v: Stove) -> void:
	v.handle(KEY_ENTER)
	v.handle(KEY_SPACE)
	v._process(2.0)
	v.handle(KEY_ENTER)

func run() -> void:
	var f := Farm.new()
	var v := Stove.new()
	root.add_child(v)
	v.returned.connect(func(): exits+=1)
	var before := f.snapshot()
	v.open(f)
	v.handle(KEY_ENTER)
	check(v.phase==Stove.MENU and before==f.snapshot(),"no cooking without stock")
	v.handle(KEY_TAB)
	check(v.dish=="rice_ball","first-year prepared pantry")
	v.handle(KEY_ENTER)
	v.handle(KEY_ENTER)
	check(v.phase==Stove.SERVED and before==f.snapshot(),"no eating at full health")
	f.vitals.stamina=10
	v.handle(KEY_ENTER)
	check(f.vitals.stamina==35 and f.item_count("rice_ball")==1 and f.minute_of_day==360,"snack costs no cooking time")
	v.handle(KEY_ENTER)
	check(f.item_count("rice_ball")==1 and v.phase==Stove.MENU,"confirmation cannot repeat a bite")
	v.handle(KEY_ESCAPE)
	v.handle(KEY_ESCAPE)
	check(exits==1 and not v.visible and v.farm==null,"dismiss once")
	f.add_item("egg",1)
	f.add_item("potato",1)
	before=f.snapshot()
	v.open(f)
	check(v.dish==POTATO,"ready dishes first")
	v.handle(KEY_ENTER)
	v.handle(KEY_SPACE)
	v.handle(KEY_ENTER)
	check(v.phase==Stove.STOVE and before==f.snapshot(),"rapid key presses cannot skip the stove")
	v._process(2)
	v.handle(KEY_ESCAPE)
	check(before==f.snapshot(),"cancel before plating costs nothing")
	v.open(f)
	v.handle(KEY_ENTER)
	v.handle(KEY_SPACE)
	v._process(2)
	f.remove_item("egg",1)
	before=f.snapshot()
	v.handle(KEY_ENTER)
	check(before==f.snapshot() and v.phase==Stove.MENU,"missing ingredient at plating")
	f.add_item("egg",1)
	v.open(f)
	v.handle(KEY_ENTER)
	v.handle(KEY_SPACE)
	v._process(2)
	f.day+=1
	before=f.snapshot()
	v.handle(KEY_ENTER)
	check(before==f.snapshot() and v.phase==Stove.MENU,"stale day")
	f.minute_of_day=110
	v.open(f)
	before=f.snapshot()
	make_dish(v)
	check(before==f.snapshot() and v.phase==Stove.MENU,"no forced 02:00 sleep in modal")
	f.minute_of_day=1436
	v.open(f)
	make_dish(v)
	check(f.minute_of_day==6 and f.day==2 and v.phase==Stove.SERVED,"cross midnight without changing lifestyle day")
	v.handle(KEY_ESCAPE)
	check(f.item_count(POTATO)==1 and f.kitchen.learned(POTATO),"keep meal on leave")
	f.day=85
	v.open(f)
	v.handle(KEY_TAB)
	select_dish(v,POTATO)
	v.handle(KEY_ENTER)
	v.handle(KEY_ENTER)
	check(f.item_count(POTATO)==0 and f.minute_of_day==6,"eat out-of-season prepared dish")
	f=Farm.new()
	f.add_item("potato",1)
	v.open(f)
	select_dish(v,"cook_ongsimi")
	before=f.snapshot()
	v.handle(KEY_ENTER)
	check(before==f.snapshot() and v.phase==Stove.MENU and "중앙시장" in v.message,"market class required")
	f=Farm.new()
	f.add_item("egg",2)
	f.add_item("cook_steamed_egg",Farm.MAX_ITEM_COUNT)
	v.open(f)
	select_dish(v,"cook_steamed_egg")
	before=f.snapshot()
	v.handle(KEY_ENTER)
	check(before==f.snapshot() and "가방" in v.message,"stack ceiling")
	var tried := {}
	for day in [1,29,57,85]:
		for id in Recipes.recipe_ids(day):
			if tried.has(id): continue
			tried[id]=true
			f=Farm.new()
			f.day=day
			f.minute_of_day=109
			f.vitals.stamina=1
			if id in Recipes.MARKET_ART: f.kitchen.mark_cooked(id)
			var spec: Dictionary=Recipes.RECIPES[id]
			for item in spec.needs: f.add_item(item,spec.needs[item])
			v.open(f)
			select_dish(v,id)
			check("_" not in v._ingredients(),"Korean units "+id)
			before=f.snapshot()
			make_dish(v)
			check(v.phase==Stove.SERVED and f.item_count(id)==1 and f.minute_of_day==119 and f.kitchen.learned(id),"one serving "+id)
			for item in spec.needs:
				check(f.item_count(item)==int(before.inventory[item])-spec.needs[item],"exact stock "+item)
			v.handle(KEY_ENTER)
			check(v.phase==Stove.DONE and f.item_count(id)==0 and f.vitals.stamina==1+int(spec.stamina),"one meal "+id)
	check(tried.size()==Recipes.RECIPES.size(),"every recipe appears during the year")
	v.close()
	v.free()
	print("HOME COOKING ",tried.size()," recipes, ",checks," checks, ",failures," failures")
	quit(int(failures>0))
