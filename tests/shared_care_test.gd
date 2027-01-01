extends SceneTree
const Main=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var bad:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		bad+=1
		printerr("FAIL ",msg)

func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	for value in [true,false]:
		e.pressed=value
		root.push_input(e,true)

func run()->void:
	var w=Main.instantiate()
	root.add_child(w)
	w.title_screen.hide()
	w.music.stop()
	var f=w.state
	f.start_farm()
	f.companion.adopt("dog")
	w.player=w._ranch_marker(6)
	tap(KEY_E)
	check("당근 1개" in w.message,"feed mill needs carrot")
	f.coins=10000
	f.add_item("wood",20)
	f.add_item("feed",6)
	f.housing_buy(15)
	f.housing_upgrade("coop")
	f.housing_buy(15)
	f.housing_feed(15)
	f.tick(61)
	w.player=w._ranch_marker(12)
	tap(KEY_SPACE)
	check(w.challenge.visible and w.challenge_animal==Vector2i(15,0),"duck from shared coop")
	tap(KEY_ESCAPE)
	check(f.item_count("duck_egg")==0,"cancel without collection")
	f.housing_care(15,0)
	tap(KEY_SPACE)
	check(w.challenge.visible and w.challenge_animal==Vector2i(15,1),"second animal ready")
	w.challenge.close_challenge()
	w._challenge_completed(true)
	w._challenge_completed(true)
	check(f.item_count("duck_egg")==5 and f.item_count("manure")==2 and f.vitals.mana==35,"single bonus and mana charge")
	f.housing_build("grazing")
	f.housing_buy(14)
	f.housing_feed(14)
	f.tick(71)
	w.player=w._ranch_marker(13)
	tap(KEY_SPACE)
	check(w.challenge.visible and w.challenge_animal.x==14,"goat")
	w.challenge.close_challenge()
	w.player=w._ranch_marker(12)
	w._challenge_completed(true)
	check(f.item_count("goat_milk")==0 and f.vitals.mana==35,"stale challenge")
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("SHARED CARE ",bad," failures")
	quit(int(bad>0))
