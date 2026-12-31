extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const Meal = preload("res://scripts/porch_meal.gd")
const DISHES := [
	["cook_ongsimi", "감자옹심이", {"potato":1}],
	["cook_olchaengi", "올챙이국수", {"corn":1}],
	["cook_kotdeung", "콧등치기국수", {"buckwheat":1,"shiitake":1}],
	["cook_jeonbyeong", "메밀전병", {"buckwheat":1,"frostleaf":1}]
]
var checks := 0
var failures := 0

func check(ok: bool, description: String) -> void:
	checks+=1
	if ok: return
	failures+=1
	printerr("FAIL ",description)

func _schedule() -> void:
	var f := Farm.new()
	for at in [[1,479,false],[1,480,true],[1,1079,true],[1,1080,false],[2,600,false],
			[5,480,true],[5,1080,false],[10,1020,true],[29,600,false],[30,700,true]]:
		f.day=at[0]
		f.minute_of_day=at[1]
		check(f.market_class_open()==at[2], "lesson schedule %s" % [at])
		var before := f.snapshot()
		f.finish_market_class("cook_shiitake_rice")
		f.finish_market_class("unknown")
		if not at[2]: f.finish_market_class("cook_ongsimi")
		check(f.snapshot()==before, "invalid or stale request changes nothing")

func _recipe(index: int) -> void:
	var id: String = DISHES[index][0]
	var label: String = DISHES[index][1]
	var needs: Dictionary = DISHES[index][2]
	var f := Farm.new()
	f.minute_of_day=480
	f.coins=0
	var meal := Meal.new()
	meal.setup(f)
	check(Kitchen.MARKET_ART.get(id)==index and meal.title(id)==label and Kitchen.RECIPES[id].needs==needs, "catalog "+id)
	for item in needs: f.add_item(item,needs[item])
	var before := f.snapshot()
	f.cook_meal(id)
	meal.prepare(id)
	check(not f.can_cook_meal(id) and id not in meal.options() and f.snapshot()==before,"locked at home "+id)
	var expected: Dictionary = before.inventory.duplicate()
	expected[id]=1
	check(f.finish_market_class(id).contains(label),"first lesson "+id)
	check(f.coins==0 and f.snapshot().inventory==expected and f.kitchen.discovered()==[id],"teacher supplies ingredients "+id)
	check(id in meal.options() and not meal.needs_fire(id) and not meal.line(id).is_empty(),"take home "+id)
	before=f.snapshot()
	f.finish_market_class(id)
	check(f.snapshot()==before,"no repeat serving "+id)
	var copy := Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(before))) and copy.snapshot()==before,"save and restore "+id)
	meal.setup(copy)
	copy.vitals.stamina=1
	copy.vitals.health=1
	copy.vitals.mana=1
	meal.eat(id)
	var r: Dictionary = Kitchen.RECIPES[id]
	check(copy.item_count(id)==0 and copy.vitals.stamina==1+r.stamina and copy.vitals.health==1+r.health and copy.vitals.mana==1+r.mana,"eat one serving "+id)
	for d in [5,30,60,85,115]:
		copy.day=d
		before=copy.snapshot()
		copy.finish_market_class(id)
		check(copy.snapshot()==before and meal.needs_fire(id),"unlocked all year without more servings "+id)
	meal.prepare(id)
	check(copy.item_count(id)==1 and copy.kitchen.discovered()==[id],"cook at home "+id)
	for item in needs: check(copy.item_count(item)==0,"uses exact ingredients "+item)
	check(not copy.can_cook_meal(id),"cannot cook without ingredients "+id)

func _capacity() -> void:
	var f := Farm.new()
	f.minute_of_day=480
	for i in range(Farm.MAX_ITEM_TYPES - f.snapshot().inventory.size()): f.add_item("extra_%d" % i,1)
	var before := f.snapshot()
	f.finish_market_class("cook_ongsimi")
	check(before.inventory.size()==Farm.MAX_ITEM_TYPES and f.snapshot()==before,"full bag loses neither reward nor ingredients")
	f.remove_item("extra_0",1)
	f.finish_market_class("cook_ongsimi")
	check(f.kitchen.learned("cook_ongsimi") and f.item_count("cook_ongsimi")==1,"retry after clearing one slot")
	var full := Farm.new()
	full.minute_of_day=480
	full.add_item("cook_kotdeung",Farm.MAX_ITEM_COUNT)
	before=full.snapshot()
	full.finish_market_class("cook_kotdeung")
	check(full.snapshot()==before and not full.kitchen.learned("cook_kotdeung"),"full stack cannot claim recipe")

func _ledger() -> void:
	var k := Kitchen.new()
	var old := k.snapshot()
	old.erase("discovered")
	check(k.restore(old,1),"legacy save")
	check(k.take_recommendation(1,{"potato":1}).is_empty(),"no unlearned suggestions")
	k.mark_cooked("cook_ongsimi")
	check(k.take_recommendation(1,{"potato":1})=="cook_ongsimi","suggest after learning")
	var before := k.snapshot()
	var bad := k.snapshot()
	bad.discovered.clear()
	check(not k.restore(bad,1) and k.snapshot()==before,"reject impossible recommendation without side effects")
	var f := Farm.new()
	f.minute_of_day=500
	for id in Kitchen.MARKET_ART: f.finish_market_class(id)
	var copy := Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and copy.kitchen.discovered()==Kitchen.MARKET_ART.keys(),"all four lessons coexist")

func _initialize() -> void:
	_schedule()
	for i in range(DISHES.size()): _recipe(i)
	_capacity()
	_ledger()
	print("market recipes: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
