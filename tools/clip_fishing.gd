extends "res://tools/record_year.gd"
## Travel, starting cash and calendar are staged. All catches, lengths,
## releases, ticket costs and records are made through normal game input.
const District=preload("res://scripts/district.gd")

func land(site:String)->void:
	var c=world.angling
	verify(c.active and c.site_id==site and c.stage==c.Stage.READY,"채비 "+site)
	if not c.active:return
	var species:String=c._species
	var mm:int=c.length_mm
	var count:int=farm.item_count(species)
	var release_:bool=c.Scale.release(species,mm)
	var prior:int=farm.fishing.logbook.freed
	await press(KEY_SPACE,2)
	for i in 85:
		if c.stage!=c.Stage.WAIT:break
		await process_frame
	await wait_frames(4)
	verify(c.stage==c.Stage.BITE,"입질")
	key(KEY_SPACE,true)
	var held:=true
	var countered:=false
	var delay:=0
	for i in 290:
		if c.stage!=c.Stage.REEL:break
		if c.dart>0:
			delay+=1
			if delay>=6:
				var steer:int=KEY_LEFT if c.side<0 else KEY_RIGHT
				key(steer,true)
				key(steer,false)
				countered=countered or c.counter>0
				delay=0
		var lift:bool=c.rig_id in ["boat_jig","pole"]
		if held and (c.tension>.76 or lift and c._lift>.86):
			key(KEY_SPACE,false)
			held=false
		elif not held and c.tension<.39 and (not lift or c._lift<.18):
			key(KEY_SPACE,true)
			held=true
		await process_frame
	if held:key(KEY_SPACE,false)
	verify(countered and c.outcome==1 and c.stage==c.Stage.RESULT,"돌진 대응 · "+species+" "+str(mm))
	await wait_frames(28)
	verify(farm.item_count(species)==count+int(not release_) and farm.fishing.logbook.freed==prior+int(release_),"보관 및 방류")
	verify(int(farm.fishing.logbook.records.get(species,0))>=mm,"기록부")

func run()->void:
	seed(37)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	farm.coins=3500
	world._refresh_land()
	world.toolbelt_view.show()
	date(1,436)
	verify(area.open_region(farm,"village"),"마을")
	place(Vector2(District.river(180)-42,180))
	await walk(KEY_RIGHT,8)
	await wait_frames(11)
	await press(KEY_F5,21)
	await land("river")
	await press(KEY_ESCAPE,4)
	date(5,436)
	verify(area.open_region(farm,"coast"),"방파제")
	place(area.FISHING.coast)
	await wait_frames(19)
	await press(KEY_F5,14)
	await land("coast")
	verify(farm.fishing.logbook.freed>0,"방류 확인")
	await press(KEY_ESCAPE,3)
	date(34,436)
	verify(area.open_region(farm,"coast"),"여름 바다")
	place(area.voyage.PORT)
	await wait_frames(17)
	await press(KEY_E,25)
	await press(KEY_ENTER,53)
	verify(area.voyage.mode=="boat","승선")
	var coins:int=farm.coins
	await press(KEY_E,22)
	await land("boat")
	await land("boat")
	verify(farm.coins==coins-720 and farm.fishing.logbook.tickets==1 and farm.fishing.logbook.paid_casts==2,"한 장으로 두 번")
	verify(farm.fishing.logbook.records.get("fish_yellowtail",0)>1000,"대방어")
	await press(KEY_ESCAPE,19)
	await press(KEY_ESCAPE,13)
	await press(KEY_F8,36)
	verify(area.fish_album.visible,"낚시 수첩")
	await press(KEY_TAB,47)
	await press(KEY_ESCAPE,8)
	await press(KEY_ESCAPE,2)
	await finish()
