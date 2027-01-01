extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const View=preload("res://scripts/skills_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var errors:=0
var checks:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)
func tap(key:int)->void:
	for on in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=key
		event.pressed=on
		root.push_input(event,true)
func cycle(f:Farm)->void:
	var clone:=Farm.new()
	var data:=f.snapshot()
	check(clone.restore(JSON.parse_string(JSON.stringify(data))) and clone.snapshot()==data,"save round trip")
func events()->void:
	var f:=Farm.new()
	f.start_farm()
	var book=f.career.practice
	check(not book.choose(f,"farm",0),"first day locked")
	check(f.jobs.begin(f,13),"hardware job opens")
	f.jobs.cancel()
	check(book.balance(f).left==0,"cancel free")
	f.jobs.begin(f,13)
	for k in 3:
		var card:Dictionary=f.jobs.card()
		f.jobs.answer(f,card.choices.find(f.jobs.REQUESTS[13][k][2]))
		check(book.balance(f).left==int(k==2),"only the third request commits")
	f.sports.finish(6,f.day,0,false,true)
	check(book.balance(f).games==1,"sports XP")
	f.perform_action(8)
	f.tick(f.production_real_seconds(Farm.TREE_SECONDS))
	f.skill_harvest(8,false)
	check(book.days==0,"miss counts no stamp")
	for n in 2:
		f.perform_action(8)
		f.tick(f.production_real_seconds(Farm.TREE_SECONDS))
		f.skill_harvest(8,true)
		check(book.days==1,"first successful harvest per day")
	f.sleep_until_morning()
	f.housing_feed(12)
	f.tick(f.production_real_seconds(f.animal_timer(12)+1))
	f.challenge_animal(12,0,true)
	check(book.days==2 and book.last==2,"coop challenge added")
	f.challenge_animal(12,0,true)
	check(book.days==2,"stale challenge ignored")
	cycle(f)
	while f.day<85:f.sleep_until_morning()
	f.winter_log.finish(f,0,60)
	f.winter_log.finish(f,0,81)
	check(book.balance(f).games==2,"winter best credits once")
	cycle(f)

func run()->void:
	events()
	var f:=Farm.new()
	f.start_farm()
	var book=f.career.practice
	for i in 8:
		f.coop.act(f,0)
		f.coop.act(f,0)
		f.sleep_until_morning()
	check(book.balance(f).left==8 and not f.career.snapshot().has("practice"),"retroactive shifts, untouched old format")
	cycle(f)
	check(not book.choose(f,"mine",0),"skill prerequisite")
	var v:=View.new()
	root.add_child(v)
	await process_frame
	v.open_view(f)
	var before:=f.snapshot()
	tap(KEY_T)
	tap(KEY_Q)
	await process_frame
	check(v._pending==0 and v._practice_page and f.snapshot()==before,"preview no charge")
	tap(KEY_ESCAPE)
	check(v._pending==-1 and v.visible,"cancel keeps notebook")
	tap(KEY_Q)
	tap(KEY_ENTER)
	await process_frame
	check(book.tracks[0]=="farm" and f.career.bonus("farm")==1 and book.balance(f).left==0,"confirmed training")
	check(not book.choose(f,"farm",1) and not book.choose(f,"hunt",0),"duplicate and lock")
	cycle(f)
	var bad:=f.snapshot()
	bad.erase("coop")
	check(not Farm.new().restore(bad),"spent stamps require evidence")
	bad=f.snapshot()
	bad.career.practice.fields[1]="farm"
	bad.career.practice.chosen[1]=f.day
	check(not Farm.new().restore(bad),"malformed choice")
	for i in 44:
		f.coop.act(f,3 if i<20 else 2)
		f.sleep_until_morning()
		if i==15:check(not book.choose(f,"mine",0),"28 day commitment")
	check(not book.choose(f,"mine",1),"second slot waits for second year")
	check(book.choose(f,"mine",0) and book.balance(f).left==36,"retrain consumes eight")
	check(f.career.bonus("farm")==0 and f.mine.ore_yield(f)==3,"only new bonus applies")
	cycle(f)
	while f.day<113:f.sleep_until_morning()
	tap(KEY_3)
	tap(KEY_E)
	tap(KEY_ENTER)
	await process_frame
	check(book.tracks==["mine","forest"] and book.balance(f).left==0,"second-year combination")
	cycle(f)
	tap(KEY_T)
	check(v.career_page and not v._practice_page,"return to normal growth")
	v.queue_free()
	await process_frame
	Art.clear_cache()
	print("PRACTICE 54 ",checks," checks, ",errors," failures")
	quit(int(errors>0))
