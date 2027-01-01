extends SceneTree
## Exercise real region interactions, including prices, movement and shared time.
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Resort=preload("res://scripts/resort_life.gd")
var c:=Region.new()
var f:=Farm.new()
var errors:Array[String]=[]
var casts:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func check(value:bool,label:String)->void:
	if not value:errors.append(label)

func walk(p:Vector2)->void:
	c.move(p-c.avatar)
	check(c.avatar.distance_to(p)<1,"could not walk to %s, stopped at %s"%[p,c.avatar])

func run()->void:
	root.add_child(c)
	f.start_farm()
	f.day=29
	f.minute_of_day=832
	f.coins=400
	check(c.open_region(f,"creek"),"creek entry")
	c.fishing_requested.connect(func(place):casts.append(place))
	for r:Rect2 in Resort.WALLS:check(c.blocked(r.get_center()),"building collision")
	for p:Vector2 in Resort.DOORS:check(not c.blocked(p),"open approach")
	for d in [1,2,29,30,31,32,62,87]:
		f.day=d
		for minute in range(360,1320):
			f.minute_of_day=minute
			var staff:=Region.RegionalWork.person("creek",f,Region.NPC.creek[1],Region.NPC_ART.creek.x)
			if not staff.is_empty() and c.blocked(staff.pos):
				errors.append("guide blocked on day %d at minute %d"%[d,minute])
				break
		f.minute_of_day=720
		check(Resort.swimming(f)==(d in [29,30]),"swimming by weather and season")
	f.day=29
	for m in [539,540,1079,1080]:
		f.minute_of_day=m
		check(Resort.swimming(f)==(m>=540 and m<1080),"guarded hours")
	f.minute_of_day=832
	walk(Vector2(320,139))
	walk(Vector2(525,137))
	check(c.hint().contains("솔잎 삼계탕"),"restaurant entrance")
	c.interact()
	c.interact()
	check(f.coins==400 and f.minute_of_day==832,"no charge at full health and stamina")
	f.vitals.stamina=25
	f.vitals.health=16
	f.vitals.mana=15
	c.interact()
	check(f.coins==400 and c.hint().contains("140원"),"confirm bill first")
	c._clock+=5.1
	c.interact()
	check(f.coins==400,"expired confirmation")
	c.interact()
	check(f.coins==260 and f.minute_of_day==872,"soup bill")
	check(f.vitals.stamina==60 and f.vitals.health==24 and f.vitals.mana==15,"soup recovery")
	walk(Vector2(320,139))
	walk(Vector2(182,119))
	check(c.hint().contains("달여울 펜션"),"pension entrance")
	c.interact()
	check(f.coins==260,"confirm lodge first")
	c.interact()
	check(f.coins==180 and f.minute_of_day==932,"pension bill")
	check(f.vitals.stamina==82 and f.vitals.health==24 and f.vitals.mana==27,"lodge recovery")
	walk(Vector2(320,145))
	walk(Vector2(320,283))
	walk(Vector2(166,282))
	check(c.hint().contains("물가 평상"),"platform approach")
	c.interact()
	check(f.coins==180 and f.minute_of_day==942 and f.vitals.stamina==87 and f.vitals.health==25 and f.vitals.mana==28,"ten free minutes")
	walk(Vector2(320,283))
	walk(Vector2(320,166))
	walk(Region.FISHING.creek)
	c.interact()
	check(casts==["creek"],"fishing overlay")
	c.suspended=false
	walk(Resort.DOORS[1])
	f.coins=139
	c.interact()
	c.interact()
	check(f.coins==139 and f.minute_of_day==942,"insufficient funds")
	f.coins=400
	f.minute_of_day=1200
	c.interact()
	c.interact()
	check(f.coins==400 and f.minute_of_day==1200,"restaurant closed")
	c.queue_free()
	await process_frame
	if errors.is_empty():
		print("resort_walk_test passed")
	else:
		for label in errors:push_error(label)
	quit(0 if errors.is_empty() else 1)
