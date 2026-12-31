extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Food=preload("res://scripts/eateries.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const View=preload("res://scripts/dining_view.gd")
const Cafe=preload("res://scripts/cafe_counter.gd")
const Cave=preload("res://scripts/mine_view.gd")
var failures:=0
var checks:=0
var counter:=View.new()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func tap(k:Key,echo:=false)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=k
	event.echo=echo
	event.pressed=true
	counter._input(event)

func click(rect:Rect2)->void:
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.position=counter.get_global_transform_with_canvas()*rect.get_center()
	counter._input(mouse)

func run()->void:
	root.add_child(counter)
	var farm:=Farm.new()
	var dishes:Array=Food.PLACES[Food.CAFE].menu
	farm.minute_of_day=420
	farm.coins=0
	farm.vitals.spend(92,36)
	farm.vitals.damage(27)
	counter.open_view(farm,Food.CAFE)
	await process_frame
	tap(KEY_LEFT)
	check(counter.selected==8,"left wraps to tea list")
	tap(KEY_4)
	check(counter.selected==8,"there is no fourth brew")
	tap(KEY_KP_3)
	check(counter.selected==10,"keypad chooses ginseng")
	click(Cafe.tab_rect(0))
	click(Cafe.row_rect(2))
	check(counter.selected==2,"green tea selected")
	tap(KEY_TAB)
	check(counter.selected==4,"snacks by tab")
	tap(KEY_4)
	check(counter.selected==7,"ginger snack")
	tap(KEY_RIGHT)
	check(counter.selected==8,"ingredients page")
	for i in range(8,11):
		var dish:Dictionary=dishes[i]
		var recipe:Dictionary=Farm.Kitchen.RECIPES[dish.tea]
		var id:String=recipe.needs.keys()[0]
		check(recipe.label==dish.name and dish.icon==Farm.Kitchen.TEA_ART[dish.tea],"same cup in both menus")
		check(dish.gain==Vector3i(recipe.stamina,recipe.health,recipe.mana),"same recovery at home and cafe")
		counter.open_view(farm,Food.CAFE)
		click(Cafe.tab_rect(2))
		click(Cafe.row_rect(i-8))
		check(counter.selected==i,"mouse tea choice")
		farm.vitals.refill()
		farm.vitals.spend(95,38)
		farm.vitals.damage(27)
		var before:=farm.snapshot()
		click(View.ORDER)
		check(not counter._tea_confirm and farm.snapshot()==before,"missing supplies never spend money or advance")
		farm.add_item(id,1)
		before=farm.snapshot()
		tap(KEY_ENTER)
		tap(KEY_ENTER,true)
		await process_frame
		check(counter._tea_confirm and farm.snapshot()==before,"inspection and key repeat do not brew")
		tap(KEY_ESCAPE)
		check(counter.visible and not counter._tea_confirm and farm.snapshot()==before,"cancel without loss")
		tap(KEY_ENTER)
		tap(KEY_UP)
		check(not counter._tea_confirm and farm.snapshot()==before,"changing the selection cancels")
		tap(KEY_DOWN)
		click(View.ORDER)
		farm.minute_of_day=1260
		click(View.ORDER)
		farm.minute_of_day=420
		check(not counter._notice.ok and farm.snapshot()==before,"hours rechecked after confirmation")
		click(View.ORDER)
		farm.remove_item(id,1)
		click(View.ORDER)
		check(not counter._notice.ok and farm.vitals.health==3 and farm.coins==0,"stock checked again at confirmation")
		farm.add_item(id,1)
		click(View.ORDER)
		click(View.ORDER)
		check(counter._notice.ok and farm.item_count(id)==0 and farm.coins==0,"one ingredient, no coins")
		check(farm.vitals.health==3+dish.gain.y and farm.vitals.mana==2+dish.gain.z and farm.vitals.stamina==5+dish.gain.x,"gain applied once")
		check(farm.kitchen.discovered().is_empty(),"cafe serves tea, discovery requires home brewing")
		var done:=farm.snapshot()
		tap(KEY_ENTER)
		check(not counter.visible and done==farm.snapshot(),"receipt cannot replay")
		var home:=Farm.new()
		home.add_item(id,1)
		check(home.can_cook_meal(dish.tea),"home recipe available")
		home.cook_meal(dish.tea)
		check(home.item_count(id)==0 and home.item_count(dish.tea)==1 and home.kitchen.discovered()==[dish.tea],"kitchen uses real item, logs new recipe")
		var loaded:=Farm.new()
		check(loaded.restore(JSON.parse_string(JSON.stringify(home.snapshot()))) and loaded.item_count(dish.tea)==1 and loaded.kitchen.discovered()==[dish.tea],"brewed tea and recipe survive save")
		loaded.vitals.spend(10,5)
		if dish.tea=="cook_ginseng_tea":
			loaded.remove_item("rice_ball",loaded.item_count("rice_ball"))
			var cave:=Cave.new()
			root.add_child(cave)
			cave.open_mine(loaded)
			cave._quick_food()
			check(loaded.item_count(dish.tea)==1,"mine quick food never uses ginseng tea")
			cave.close_mine()
			cave.queue_free()
		loaded.eat_food(dish.tea)
		check(loaded.vitals.stamina==100 and loaded.item_count(dish.tea)==0,"manual use")
	counter.queue_free()
	await process_frame
	Art.clear_cache()
	print("CAFE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
