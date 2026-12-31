extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
const Meal = preload("res://scripts/porch_meal.gd")
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const RICE := "cook_shiitake_rice"
var checks := 0
var failures := 0

func check(ok: bool, description: String) -> void:
	checks+=1
	if ok: return
	failures+=1
	printerr("FAIL ",description)

func _initialize() -> void:
	var meal := Meal.new()
	check(meal.options().is_empty() and not meal.needs_fire(RICE),"not attached")
	var f := Farm.new()
	meal.setup(f)
	f.add_item("milk",1)
	f.add_item("carrot",1)
	f.add_item("redbean_porridge",1)
	check(meal.options()==["rice_ball","redbean_porridge"],"only ready food, no raw ingredients")
	f.add_item("shiitake",2)
	f.add_item("cook_cucumber_soup",1)
	var before := f.snapshot()
	check(meal.options()==[RICE,"cook_cucumber_soup","rice_ball","redbean_porridge"],"cookable first, prepared out-of-season dish still edible")
	check(meal.needs_fire(RICE) and not meal.needs_fire("cook_cucumber_soup"),"only start a fire to cook")
	check(meal.title(RICE)=="표고버섯밥" and meal.detail(RICE)=="표고버섯 1개 · 보리주먹밥 1개","list ingredient costs")
	check(meal.line(RICE).contains("뒷산") and f.snapshot()==before,"preview does not touch recommendation ledger")
	meal.eat(RICE)
	meal.prepare("carrot")
	meal.eat("milk")
	meal.prepare("invalid")
	check(f.snapshot()==before,"no implicit cooking, no raw food")
	meal.prepare(RICE)
	check(f.item_count("shiitake")==1 and f.item_count("rice_ball")==1 and f.item_count(RICE)==1 and f.kitchen.discovered()==[RICE],"exact exchange and discovery")
	before = f.snapshot()
	meal.prepare(RICE)
	check(f.can_cook_meal(RICE) and not meal.needs_fire(RICE) and meal.options().count(RICE)==1 and f.snapshot()==before,"prefer the cooked portion")
	meal.eat(RICE)
	check(f.snapshot()==before,"full vitals consume nothing")
	f.vitals.stamina=12
	meal.eat(RICE)
	check(f.vitals.stamina==53 and f.item_count(RICE)==0 and meal.needs_fire(RICE),"one deliberate bite")
	f.remove_item("shiitake",1)
	before=f.snapshot()
	meal.prepare(RICE)
	check(not meal.needs_fire(RICE) and RICE not in meal.options() and f.snapshot()==before,"stale ingredients cannot be spent")
	meal.prepare("rice_ball")
	check(f.snapshot()==before,"setting out a snack costs nothing")
	meal.eat("rice_ball")
	check(f.item_count("rice_ball")==0 and f.vitals.stamina==78,"prepared snack uses normal recovery")
	for mark in [[360,"아침"],[659,"아침"],[660,"점심"],[1019,"점심"],[1020,"저녁"],[1259,"저녁"],[1260,"밤참"],[60,"밤참"]]:
		f.minute_of_day=mark[0]
		check(meal.meal_time()==mark[1],"meal boundary %d" % mark[0])
	f.day=2
	check(meal.line("cook_potato_pancake").contains("전 부치는"),"rainy day memory")
	for day in [1,29,57,85]:
		var full := Farm.new()
		full.day = day
		for recipe in Kitchen.RECIPES.values():
			for item in recipe.needs: full.add_item(item,2)
		meal.setup(full)
		var ids := meal.options()
		check(RICE in ids,"mushroom rice in season %d" % day)
		for id in ids:
			var info := meal.detail(id)
			var line := meal.line(id)
			check(not info.is_empty() and info.length()<=23 and not info.contains("_") and line.length()<=32 and not line.is_empty(),"short Korean table text "+id)
	for tea in Kitchen.TEA_ART:
		var farm_tea := Farm.new()
		meal.setup(farm_tea)
		var ingredient:String=Kitchen.RECIPES[tea].needs.keys()[0]
		farm_tea.add_item(ingredient,1)
		var original:=farm_tea.snapshot()
		check(tea in meal.options() and meal.needs_fire(tea),"harvest available on porch")
		if tea=="cook_ginseng_tea":
			check(meal.detail(tea).contains("백년산삼") and meal.detail(tea).contains("모두"),"warn about the whole rare root")
		check(farm_tea.snapshot()==original,"tea preview spends nothing")
		meal.prepare(tea)
		check(farm_tea.item_count(ingredient)==0 and farm_tea.item_count(tea)==1 and meal.detail(tea).contains("1잔"),"tea brewed and stored")
		meal.prepare(tea)
		check(farm_tea.item_count(tea)==1,"serving twice cannot multiply a cup")
		farm_tea.vitals.spend(75)
		check(meal.eat(tea).contains("마시기"),"tea is served by the cup")
		check(farm_tea.item_count(tea)==0 and farm_tea.vitals.stamina>25,"drink restores stamina once")
	print("PORCH MEAL ",checks," checks, ",failures," failures")
	quit(int(failures>0))
