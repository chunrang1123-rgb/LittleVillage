extends "res://tests/shore_access_test.gd"
const Book=preload("res://scripts/mountain_journal.gd")
const Farm=preload("res://scripts/game_state.gd")
func run()->void:
	var path:="user://solnae_tracks_%d_"%OS.get_process_id()
	world=Main.instantiate()
	world.options_path=path+"options.cfg"
	world.manual_path=path+"manual.json"
	world.night_path=path+"auto.json"
	root.add_child(world)
	world.set_physics_process(false)
	world.title_screen.hide()
	world.music.stop()
	town=world.regions
	town.listen(false)
	cast=world.angling
	farm=world.state
	farm.start_farm()
	farm.guardians.choose("hyeonmu",1)
	farm.companion.adopt("cat")
	farm.minute_of_day=477
	world._refresh_land()
	var legacy:Dictionary=farm.snapshot()
	var s=town.wildlife
	check(not legacy.has("mountain_journal"),"unchanged legacy")
	enter("backmountain",Vector2(320,186))
	point(Vector2(672,710),"pond")
	point(Vector2(976,684),"pond")
	check(town.blocked(Trail.POND),"pond deep")
	enter("range",Vector2(320,186))
	point(Vector2(1400,914),"creek")
	point(Vector2(1636,905),"creek")
	check(town.blocked(Trail.BASIN) and town.blocked(Vector2(1444,805)),"basin and waterfall")
	check(not town.blocked(Vector2(1518,630)),"bridge to gorge")
	check(Book.appears(1,2,500) and not Book.appears(1,85,500),"chipmunk winter")
	check(Book.appears(5,1,1180) and not Book.appears(5,1,540),"raccoon active time")
	for d in range(1,113):
		check(Book.appears(11,d,1223)==((d-1)%28+1 in [14,15,16]),"lunar night")
		check(not Book.appears(11,d,730),"night only")
	var journal=farm.mountain_journal
	for i in Book.IDS.size():
		if town.visible:town.close_region()
		farm.day=15 if i==11 else 1
		farm.minute_of_day=Book.START[i]*60+7
		check(town.open_region(farm,Book.zone(i)),"visit")
		town.set_process(false)
		s.advance(town,.05)
		check(s.creatures.has(i),"present "+Book.IDS[i])
		var b=s.creatures[i]
		town.avatar=Book.HOME[i]+Vector2(0,52)
		if i==2:town.avatar=Vector2(182,455)
		if i==10:town.avatar=Vector2(1466,966)
		if i==11:town.avatar=Vector2(680,788)
		check(not town.blocked(town.avatar),"free bank "+str(i))
		var before:Dictionary=farm.snapshot()
		var start:Vector2=b.p
		for n in 80:
			s.advance(town,.05)
			if i==10:check(Trail.Lake.inside(b.p-Trail.BASIN,false),"in basin")
			else:check(not town.blocked(b.p),"free creature "+str(i))
		check(b.p!=start,"moving "+str(i))
		check(before==farm.snapshot(),"passive")
		tap(KEY_B)
		check(s.page==i and town.browsing() and Book.IDS[i] in journal.entries,"record "+str(i))
		tap(KEY_RIGHT)
		check(s.page==(i+1)%12,"turn")
		tap(KEY_LEFT)
		tap(KEY_ENTER)
		check(s.page==-1 and s.guide==i,"wayfinding")
		tap(KEY_B)
		tap(KEY_ESCAPE)
		check(s.page==-1 and town.visible and not town.wild.active,"close stays outdoors")
		check(journal.entries.get(Book.IDS[i],[0,0,0,0])[3]==1,"no repeat")
	var loaded=Farm.new()
	var record:Dictionary=JSON.parse_string(JSON.stringify(farm.snapshot()))
	check(journal.entries.size()==12 and loaded.restore(record) and loaded.mountain_journal.entries==journal.entries,"all observations saved")
	var valid:Dictionary=loaded.snapshot()
	for bad in [[],{"unknown":[1,1,420,1]},{"monkey":[1,1,1420,1]},{"dog":[1,1,420,true]},{"hare":[1,3,380,5]},{"dog":[16,16,420,1]}]:
		record["mountain_journal"]=bad
		check(not loaded.restore(record) and loaded.snapshot()==valid,"reject malformed")
	check(loaded.restore(legacy) and loaded.snapshot()==legacy,"old save")
	farm.minute_of_day=492
	town.close_region()
	town.open_region(farm,"backmountain")
	town.avatar=Vector2(588,183)
	town.walking=true
	town._keys[KEY_SHIFT]=true
	s.advance(town,.03)
	check(s.creatures[1].flee>0 and s.nearest(town)!=1,"sprint startles")
	town.close_region()
	check(s.page<0 and s.creatures.is_empty(),"reset")
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("MOUNTAINS ",checks," checks, ",errors," errors")
	quit(int(errors>0))
