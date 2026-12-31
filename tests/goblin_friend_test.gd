extends SceneTree
const Friend=preload("res://scripts/goblin_friend.gd")
const Farm=preload("res://scripts/game_state.gd")
var failures:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok: return
	failures+=1
	if failures<=8: printerr("FAIL ",label)

func _initialize()->void:
	var f:=Farm.new()
	var friend:=Friend.new()
	var before:=f.snapshot()
	check(friend.empty(),"new farm")
	for i in 2:
		f.day=1+i*27
		check(friend.talk(f).length()<=42 and friend.visits==i+1 and friend.last_day==f.day,"nonconsecutive visits")
		var first:=friend.snapshot()
		for m in [360,680,1319,0,119]:
			f.minute_of_day=m
			check(friend.talk(f).length()<=42 and friend.snapshot()==first,"midnight is not a new day")
		check(not friend.gift_claimed and f.item_count("quartz")==0,"no early gift")
	f.day=36
	var mine:Array=Farm.Expedition.MAPS[1]
	check(mine[1].substr(mine[1].length()-2,1)=="Q","secret matches northeast mineral vein")
	var message:=friend.talk(f)
	check(Friend.SECRET in message and message.length()<=42 and f.item_count("quartz")==1 and friend.gift_claimed,"one gift")
	var copy:=Friend.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(friend.snapshot())),f.day) and copy.snapshot()==friend.snapshot(),"JSON friendship")
	var greetings:={}
	for day in range(37,150):
		f.day=day
		for minute in [360,720,1080,0]:
			f.minute_of_day=minute
			var line:=copy.talk(f)
			greetings[line]=true
			check(line.length()<=42 and not line.is_empty() and copy.talk(f)==line,"single-line greetings")
	check(greetings.size()>=48 and copy.snapshot()==friend.snapshot() and f.item_count("quartz")==1,"season / time / weather, no duplicates")
	check(f.coins==before.coins and f.vitals.snapshot()==before.vitals,"peaceful meeting")
	for delay in [0,21]:
		var full:=Farm.new()
		full.add_item("quartz",full.MAX_ITEM_COUNT)
		var pending:=Friend.new()
		for day in range(1,4):
			full.day=day
			message=pending.talk(full)
		check(message.length()<=42 and "가방" in message and pending.visits==3 and not pending.gift_claimed,"full inventory keeps friendship")
		var restored:=Friend.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(pending.snapshot())),3),"deferred gift survives load")
		full.remove_item("quartz",2)
		full.day+=delay
		restored.talk(full)
		restored.talk(full)
		check(restored.gift_claimed and full.item_count("quartz")==full.MAX_ITEM_COUNT-1,"retry once at any later conversation")
	var valid:=copy.snapshot()
	for malformed in [null,[],{},{"visits":0,"last_day":1,"gift_claimed":false},{"visits":1.5,"last_day":2,"gift_claimed":false},{"visits":3,"last_day":2,"gift_claimed":true},{"visits":3,"last_day":21,"gift_claimed":false},{"visits":2,"last_day":3,"gift_claimed":true},{"visits":3,"last_day":3,"gift_claimed":1},{"visits":4,"last_day":4,"gift_claimed":true}]:
		check(not copy.restore(malformed,20) and copy.snapshot()==valid,"reject invalid state atomically")
	farm_save()
	print("GOBLIN FRIEND ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func farm_save()->void:
	var farm:=Farm.new()
	var old:=farm.snapshot()
	check(not old.has("goblin"),"legacy optional state")
	for step in 2:
		farm.goblin.talk(farm)
		farm.sleep_until_morning()
	var restored:=Farm.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and restored.goblin.visits==2,"friend survives two sleeps")
	restored.add_item("quartz",Farm.MAX_ITEM_COUNT)
	restored.goblin.talk(restored)
	check(farm.restore(JSON.parse_string(JSON.stringify(restored.snapshot()))) and not farm.goblin.gift_claimed and farm.goblin.visits==3,"reload pending gift")
	farm.remove_item("quartz",Farm.MAX_ITEM_COUNT)
	farm.goblin.talk(farm)
	check(restored.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and restored.goblin.gift_claimed,"reload gift")
	restored.goblin.talk(restored)
	check(restored.item_count("quartz")==1,"no duplicate across saves")
	var invalid:=restored.snapshot()
	invalid.goblin.last_day+=1
	check(not restored.restore(invalid) and restored.snapshot()==farm.snapshot(),"reject future encounter")
	check(restored.restore(old) and restored.goblin.empty() and restored.snapshot()==old,"loading a legacy farm clears prior friendship")
