extends SceneTree
## The full-house rescue must require a separate confirmation. Test real
## buttons, including closing the panel and stale quotes, across both houses.
const View=preload("res://scripts/ranch_housing_view.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
var panel=View.new()

func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func tap(code:int)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func enter(button:Button)->void:
	button.grab_focus()
	tap(KEY_ENTER)

func setup(house:String,source:int):
	var f=Farm.new()
	f.start_farm()
	f.coins=30000
	f.add_item("wood",20)
	f.housing_build(house)
	for i in 2:f.housing_buy(source)
	return f

func exchange(house:String,source:int,target:int)->void:
	var f=setup(house,source)
	check(f._housing.exchange_offer(f,target).is_empty(),"no exchange before expansion")
	f.housing_upgrade(house)
	check(f._housing.exchange_offer(f,target).is_empty(),"normal purchase with vacancies")
	for i in 6:f.housing_buy(source)
	f.add_item("feed",20)
	f.housing_care(source,7)
	f.tick(91.0)
	f.housing_care(source,6)
	panel.open_house(f,house)
	var before=f.snapshot()
	var row=panel._rows[1]
	check(row.buy.text.contains("교체") and not row.buy.disabled,"offer for missing species")
	enter(row.buy)
	check(panel._cancel.has_focus() and panel._approve.visible,"cancel is default")
	check(panel._capacity_note.text.contains(f.Housing.NAMES[source]) and panel._capacity_note.text.contains(f.Housing.NAMES[target]) and panel._capacity_note.text.contains(str(f.housing_price(target))),"exact preview")
	check(panel._offer.get("extra")==4,"skip ready and producing extras")
	tap(KEY_ESCAPE)
	check(panel.visible and panel._offer.is_empty() and f.snapshot()==before,"escape cancels only quote")
	enter(row.buy)
	tap(KEY_ENTER)
	check(f.snapshot()==before and panel._offer.is_empty(),"repeated Enter never commits")
	enter(row.buy)
	panel.close_view()
	check(f.snapshot()==before and panel._offer.is_empty(),"close cancels")
	panel.open_house(f,house)
	enter(row.buy)
	var funds=f.coins
	f.coins=0
	enter(panel._approve)
	check(f.animal_count(source)==8 and f.animal_count(target)==0 and f.coins==0,"short on funds")
	f.coins=funds
	panel._refresh()
	enter(row.buy)
	f.housing_care(source,5)
	before=f.snapshot()
	enter(panel._approve)
	check(f.snapshot()==before,"no substitute when reserved animal has eaten")
	var old=f.animal_members(source)
	old.remove_at(4)
	enter(row.buy)
	enter(panel._approve)
	check(f.animal_members(source)==old and f.animal_count(target)==1,"right animal moved")
	check(f.housing_count(house)==8 and f.coins==funds-f.housing_price(target),"full, debited once")
	check(panel._offer.is_empty() and row.buy.disabled and f._housing.exchange_offer(f,target).is_empty(),"no duplicates on confirmation")
	var restored=Farm.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and restored.animal_members(source)==old and restored.animal_count(target)==1,"new composition restored")
	f.housing_feed(source)
	var other:int=f.Housing.SPECS[house].targets[2]
	check(f._housing.exchange_offer(f,other).is_empty(),"no idle extra to exchange")
	panel.close_view()

func partial(house:String,source:int,per:int)->void:
	var f=setup(house,source)
	f.remove_item("feed",f.item_count("feed")) # The fixture has just one portion left.
	f.add_item("feed",per)
	panel.open_house(f,house)
	var row=panel._rows[0]
	var before=f.snapshot()
	f.housing_feed(source)
	check(before==f.snapshot(),"bulk remains atomic")
	check(not row.feed.disabled and row.feed.text=="한 마리","one animal affordable")
	enter(row.feed)
	var members=f.animal_members(source)
	check(f.item_count("feed")==0 and members[0].state==1 and members[1].state==0 and row.feed.disabled,"feed one and only one")
	f.tick(141.0)
	f.add_item("feed",per)
	panel._refresh()
	enter(row.feed)
	members=f.animal_members(source)
	check(members[0].state==2 and members[1].state==1,"do not take stored produce")
	panel.close_view()

func run()->void:
	root.add_child(panel)
	await process_frame
	exchange("coop",12,15)
	exchange("grazing",13,14)
	partial("rabbit",16,1)
	partial("pig",18,2)
	panel.queue_free()
	await process_frame
	Art.clear_cache()
	print("HERD CHOICE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
