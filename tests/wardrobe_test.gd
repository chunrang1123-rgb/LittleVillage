extends SceneTree

const Wardrobe=preload("res://scripts/wardrobe.gd")
const View=preload("res://scripts/wardrobe_view.gd")

# Exercise the real event logs without changing a save file or opening the town.
class Profile:
	var frontier:=true
	var wardrobe:=Wardrobe.new()
	var coins:=30000
	var day:=85
	var winter_log:=preload("res://scripts/winter_log.gd").new()
	var vitals:=preload("res://scripts/player_vitals.gd").new()
	var kitchen:=preload("res://scripts/seasonal_kitchen.gd").new()
	var letter:=preload("res://scripts/seasonal_letter.gd").new()
	var enterprise:=preload("res://scripts/crop_enterprise.gd").new()
	var paddy:=preload("res://scripts/paddy.gd").new()
	var squirrel:=preload("res://scripts/squirrel_friend.gd").new()
	var goblin:=preload("res://scripts/goblin_friend.gd").new()

class Host extends Node:
	var state:=Profile.new()
	var regions:={"visible":false,"id":"village"}

var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func tap(ui,code:int,echo:=false)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	e.echo=echo
	ui.handle(e)
	e.pressed=false
	ui.handle(e)

func catalog(world)->void:
	var f=world.state
	var w=f.wardrobe
	check(w.snapshot()=={} and w.look()=={},"legacy character unchanged")
	check(w.speed("Rain")==1.0 and w.discount("hoe","Clear")==0 and w.quality()==0,"no starting perks")
	check(not w.has(-1,0) and not w.wear(6,1) and not w.claim(f,1,6),"bounds check")
	check(w.wear(4,2) and w.discount("hoe","Wind")==1,"starter grip gloves")
	check(w.wear(4,1,true) and w.look()=={"gloves":1} and w.discount("hoe","Rain")==1,"style without replacing gear")
	check(w.wear(4,0,true) and w.look()=={} and w.discount("hoe","Rain")==1,"bare-handed appearance")
	check(w.wear(4,0) and w.snapshot().is_empty(),"default gear clears style")
	world.regions.visible=true
	for slot in 6:
		var names:={}
		for v in 6:
			var item:Dictionary=w.ITEMS[slot][v]
			check(not names.has(item.name) and not w.perk(slot,v).is_empty(),"unique name and nonempty perk")
			names[item.name]=true
			var before:int=f.coins
			if item.has("price"):
				check(not w.wear(slot,v,true) and not w.claim(f,slot,v),"no free shop unlock")
				check(w.buy(world,slot,v) and before-f.coins==item.price,"exact cost")
			else:
				check(not w.buy(world,slot,v) and before==f.coins,"not for sale")
			check(not w.buy(world,slot,v),"no repeat charge")
			if v>=4:
				check(not w.claim(f,slot,v) and not w.wear(slot,v),"event locked until earned")
		f.winter_log.finish(f,slot,59)
		check(not w.claim(f,slot,5),"winter threshold")
		f.winter_log.finish(f,slot,60)
		f.day=113
		check(w.claim(f,slot,5) and not w.claim(f,slot,5),"claim after winter ended")
		f.day=85
	f.letter.last_claim=14
	f.squirrel.gift_claimed=true
	f.goblin.gift_claimed=true
	f.enterprise.cycles=1
	f.paddy.cuts=1
	f.kitchen.mark_cooked("cook_ongsimi")
	for slot in 6:
		check(w.claim(f,slot,4) and w.wear(slot,4) and not w.claim(f,slot,4),"one-time village gift")
		check(w.owned[slot]==63,"all variants owned")
	check(w.quality()==5 and is_equal_approx(w.speed("Clear"),1.07),"bounded care and walking")
	check(w.wear(1,3) and w.discount("build","Rain")==1 and w.discount("build","Clear")==0,"rain equipment")
	check(w.wear(5,2) and w.discount("build","Rain")==1,"no duplicated stamina reduction")
	check(w.wear(2,5) and w.wear(3,5) and is_equal_approx(w.speed("Snow"),1.1) and w.speed("Rain")==1.0,"snow gear")
	check(w.wear(2,1,true) and is_equal_approx(w.speed("Snow"),1.1),"vanity ignores speed")
	var saved:Dictionary=w.snapshot()
	var cloned:=Wardrobe.new()
	check(cloned.restore(JSON.parse_string(JSON.stringify(saved))) and cloned.snapshot()==saved and cloned.look()==w.look(),"JSON round trip")
	saved.gear[1]=0
	check(w.gear[1]==3,"snapshot isolation")
	for bad in [null,[],7,{"gear":[]},true]:
		check(not cloned.restore(bad) and cloned.snapshot()==w.snapshot(),"atomic type validation")
	for pair in [["gear",-1],["gear",6],["gear",1.5],["gear",true],["gear",NAN],["owned",128],["owned",1],["vanity",-2],["vanity",6]]:
		var bad:Dictionary=w.snapshot()
		bad[pair[0]][0]=pair[1]
		check(not cloned.restore(bad) and cloned.snapshot()==w.snapshot(),"reject invalid "+str(pair))
	var missing:Dictionary=w.snapshot()
	missing.owned[0]=3
	check(not cloned.restore(missing) and cloned.snapshot()==w.snapshot(),"unowned equipped")
	check(cloned.restore({}) and cloned.snapshot().is_empty(),"restore old data")

func board(world)->void:
	world.state=Profile.new()
	var ui:=View.new()
	world.add_child(ui)
	ui.setup(world)
	var f=world.state
	var w=f.wardrobe
	world.regions.visible=false
	ui.open_board(true)
	await process_frame
	check(ui.visible and not ui.shop,"home only")
	tap(ui,KEY_5)
	tap(ui,KEY_DOWN)
	tap(ui,KEY_DOWN)
	check(w.look().is_empty(),"preview is local")
	tap(ui,KEY_ENTER)
	check(w.gear[4]==2,"equip gloves")
	tap(ui,KEY_TAB)
	tap(ui,KEY_UP)
	tap(ui,KEY_ENTER)
	check(w.shown(4)==1 and w.gear[4]==2,"tab changes appearance only")
	tap(ui,KEY_X)
	check(w.shown(4)==2,"style reset")
	tap(ui,KEY_R)
	tap(ui,KEY_Q)
	await process_frame
	check(ui.facing==1 and ui.walking,"rotating and walking")
	tap(ui,KEY_ESCAPE)
	tap(ui,KEY_X)
	check(not ui.visible and not ui.is_processing() and w.gear[4]==2,"hidden ignores input")
	world.regions.visible=true
	world.regions.id="mountain"
	ui.open_board(true)
	check(not ui.shop and not w.buy(world,0,2),"no store outside village")
	world.regions.id="village"
	ui.open_board(false)
	tap(ui,KEY_DOWN)
	tap(ui,KEY_DOWN)
	tap(ui,KEY_ENTER)
	check(ui._offer.is_empty(),"no backdoor when shop_mode false")
	ui.open_board(true)
	tap(ui,KEY_DOWN)
	tap(ui,KEY_DOWN)
	f.coins=439
	tap(ui,KEY_ENTER)
	check(ui._offer.is_empty() and not w.has(0,2) and f.coins==439,"no overdraft")
	f.coins=450
	tap(ui,KEY_ENTER)
	tap(ui,KEY_RIGHT)
	tap(ui,KEY_ENTER,true)
	await process_frame
	check(ui.slot==0 and f.coins==450 and not ui._offer.is_empty(),"confirmation locks selection and rejects echo")
	tap(ui,KEY_ESCAPE)
	check(ui.visible and ui._offer.is_empty() and f.coins==450,"cancel purchase")
	tap(ui,KEY_ENTER)
	f.coins-=1
	tap(ui,KEY_ENTER)
	check(f.coins==449 and not w.has(0,2),"stale price")
	tap(ui,KEY_ENTER)
	world.regions.visible=false
	tap(ui,KEY_ENTER)
	check(f.coins==449 and not w.has(0,2),"leaving town cancels charge")
	world.regions.visible=true
	tap(ui,KEY_ENTER)
	tap(ui,KEY_ENTER)
	tap(ui,KEY_ENTER)
	check(f.coins==9 and w.gear[0]==2,"confirm, purchase and equip only once")
	f.letter.last_claim=14
	tap(ui,KEY_DOWN)
	tap(ui,KEY_DOWN)
	tap(ui,KEY_ENTER)
	check(w.gear[0]==4 and f.coins==9,"event prize equipped without payment")
	tap(ui,KEY_SEMICOLON)
	check(not ui.visible,"close shop")

func farm_state()->void:
	var Farm=preload("res://scripts/game_state.gd")
	var f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	check(not f.snapshot().has("wardrobe"),"default equipment adds no save data")
	f.tilled[0]=false
	var base:int=f.work_cost(0)
	check(f.wardrobe.wear(4,2) and f.work_cost(0)==base-1,"hoe cost in real farm")
	f.wardrobe.wear(4,1,true)
	f.day=14
	f.letter.claim(f)
	check(f.wardrobe.claim(f,0,4) and f.wardrobe.wear(0,4),"equinox gift")
	var loaded=Farm.new()
	var data=JSON.parse_string(JSON.stringify(f.snapshot()))
	check(loaded.restore(data) and loaded.wardrobe.snapshot()==f.wardrobe.snapshot(),"full farm round trip")
	check(loaded.wardrobe.valid_rewards(loaded.letter,loaded.enterprise,loaded.paddy,loaded.kitchen,loaded.squirrel,loaded.goblin,loaded.winter_log),"valid event records")
	var empty=Farm.new()
	check(not loaded.wardrobe.valid_rewards(empty.letter,empty.enterprise,empty.paddy,empty.kitchen,empty.squirrel,empty.goblin,empty.winter_log),"reject absent event")

	data.erase("letter")
	check(not loaded.restore(data) and loaded.wardrobe.snapshot()==f.wardrobe.snapshot(),"reject tampered farm atomically")

func press(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)

func click(control:Control,p:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=control.get_global_transform_with_canvas()*p
		e.pressed=down
		root.push_input(e,true)

func play()->void:
	var w=load("res://scenes/main.tscn").instantiate()
	var path:="user://wardrobe_%d_"%OS.get_process_id()
	w.options_path=path+"prefs.cfg"
	w.manual_path=path+"manual.json"
	w.night_path=path+"night.json"
	root.add_child(w)
	w.title_screen.hide()
	w.state.start_farm()
	w.state.companion.adopt("dog")
	var ui=w.wardrobe_view
	press(KEY_SEMICOLON)
	check(ui.visible and not ui.shop,"open from homestead")
	var before=w.state.snapshot()
	press(KEY_M)
	w._physics_process(60.0)
	check(w.state.snapshot()==before and not w.atlas.visible,"clock and shortcuts suspended")
	click(ui,ui._tab(4).get_center())
	click(ui,ui._row(2).get_center())
	click(ui,ui.ACTION.get_center())
	check(w.state.wardrobe.gear[4]==2,"main scene mouse equip")
	press(KEY_ESCAPE)
	check(not ui.visible,"close homestead wardrobe")
	w.regions.open_region(w.state,"village")
	press(KEY_SEMICOLON)
	check(ui.visible and ui.shop and w.regions.suspended,"open from village")
	w.state.coins=1000
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(w.state.wardrobe.gear[0]==2 and w.state.coins==560,"village purchase via keyboard")
	press(KEY_ESCAPE)
	check(not ui.visible and w.regions.visible and not w.regions.suspended,"return to village")
	w.free()

func run()->void:
	var world:=Host.new()
	root.add_child(world)
	catalog(world)
	farm_state()
	await board(world)
	world.free()
	play()
	print("wardrobe ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
