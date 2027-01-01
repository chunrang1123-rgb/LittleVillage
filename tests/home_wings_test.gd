extends SceneTree
const Scene=preload("res://scenes/main.tscn")
const State=preload("res://scripts/game_state.gd")
var world
var f
var panel
var count:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func key(k:int)->void:
	var input:=InputEventKey.new()
	input.keycode=k
	input.physical_keycode=k
	for down in [true,false]:
		input.pressed=down
		root.push_input(input,true)

func roundtrip()->void:
	var data:Dictionary=f.snapshot()
	var other:=State.new()
	check(other.restore(JSON.parse_string(JSON.stringify(data))) and other.snapshot()==data,"saved rooms "+str(panel._tier()))

func run()->void:
	world=Scene.instantiate()
	var prefix:="user://home_wings_%d_"%OS.get_process_id()
	world.options_path=prefix+"prefs.cfg"
	world.manual_path=prefix+"manual.json"
	world.night_path=prefix+"night.json"
	root.add_child(world)
	world.set_physics_process(false)
	world._present_title()
	await process_frame
	key(KEY_ENTER)
	key(KEY_ESCAPE)  # Skip the return to Solnae.
	key(KEY_1)
	key(KEY_ENTER)
	f=world.state
	panel=world.home_view
	world.player=world.SLEEP
	f.coins=1200000
	f.add_item("wood",160)
	f.add_item("iron",60)
	f.add_item("potato",3)
	f.add_item("carrot",1)
	f.add_item("egg",1)
	for tier in range(1,7):
		key(KEY_V)
		check(panel.visible and panel._tier()==tier,"door works on level "+str(tier))
		check(world._target_at(world.SLEEP)==19 and not world._is_blocked(world.SLEEP),"threshold")
		check(world._is_blocked(world._home_body().get_center()) and not world._is_blocked(world.START_POSITION),"home collision")
		key(KEY_R)
		var rooms=panel._rooms
		check(rooms.visible and rooms.choice==tier-1,"newest room first")
		key(KEY_1)
		key(KEY_6)
		check(rooms.choice==(5 if tier==6 else 0),"locked room inaccessible")
		if tier==2:
			f.vitals.stamina=25
			key(KEY_2)
			key(KEY_Q)
			check(rooms.vegetable=="potato","breakfast ingredient switch")
			var potatoes:int=f.item_count("potato")
			key(KEY_E)
			key(KEY_ENTER)
			check(f.table_day==f.day and f.item_count("potato")==potatoes-1 and f.vitals.stamina==57,"breakfast paid from stock")
			var breakfast:Dictionary=f.snapshot()
			key(KEY_E)
			key(KEY_ENTER)
			check(f.snapshot()==breakfast,"one breakfast per day")
		if tier>=4:
			key(KEY_1+tier-1)
			f.vitals.stamina=15
			f.vitals.health=3
			f.vitals.mana=1
			var before:Dictionary=f.snapshot()
			var potatoes:int=f.item_count("potato")
			key(KEY_E)
			check(rooms.pending and before==f.snapshot(),"no cost without confirmation")
			key(KEY_ESCAPE)
			check(not rooms.pending and rooms.visible and before==f.snapshot(),"cancel room action")
			key(KEY_E)
			key(KEY_ENTER)
			var amount:Vector3i=rooms.RECOVER[tier-1]
			check(f.improvements.room_day==f.day and f.vitals.stamina==15+amount.x and f.vitals.health==3+amount.y and f.vitals.mana==1+amount.z,"vital benefits "+str(tier))
			check(f.item_count("potato")==potatoes-int(tier==4),"potato only in kitchen")
			before=f.snapshot()
			key(KEY_4)
			key(KEY_E)
			key(KEY_ENTER)
			check(before==f.snapshot(),"daily room limit")
			roundtrip()
		key(KEY_ESCAPE)
		check(panel.visible and not rooms.visible,"return to home plan")
		if tier<6:
			var old_size:Vector2=world._home_body().size
			if tier>=3:
				f.day=[224,448,1008][tier-3]
				panel._refresh()
				check(panel._upgrade_button.disabled,"year gate")
				f.day+=1
				panel.open_home(f)
			var quote:Dictionary=panel._quote()
			var stock:Vector3i=Vector3i(f.coins,f.item_count("wood"),f.item_count("iron"))
			key(KEY_ENTER)
			key(KEY_LEFT)
			key(KEY_ENTER)
			check(panel._tier()==tier+1 and panel._pending_level==0,"upgrade by house menu")
			check(stock-Vector3i(f.coins,f.item_count("wood"),f.item_count("iron"))==Vector3i(quote.coins,quote.wood,quote.iron),"charged price")
			check(world._home_body().size.x>old_size.x and world._home_body().size.y>old_size.y,"growing width and depth")
			roundtrip()
		else:
			check(panel._maxed.visible and not panel._upgrade_button.visible,"no further upgrades")
		key(KEY_ESCAPE)
	check(not world._modal_open(),"walk away")
	print("HOME WINGS ",count," checks, ",failures," failures")
	world.queue_free()
	await process_frame
	quit(int(failures>0))
