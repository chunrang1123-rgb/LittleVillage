extends RefCounted
## Seasonal film segment for a SceneTree input recorder at 15 fps.
## Only the arrival shot is staged. Walking, casting and landing use game inputs.
const Gear = preload("res://scripts/stream_fishing.gd")
const Angling = preload("res://scripts/creek_angling.gd")
const RIG := {"creek":"gyeonji", "coast":"surf", "reservoir":"lure"}

func play(r,location:String)->void:
	var area = r.area
	var farm = r.farm
	var cast = r.world.angling
	var attempts:int = farm.fishing.remaining(farm.day)
	if not RIG.has(location) or not area.open_region(farm,location):
		r.verify(false,"낚시터 진입 "+location)
		return
	var shore:Vector2 = area.FISHING[location]
	area.avatar = shore - Vector2(94,0)
	area.facing = Vector2.RIGHT
	area.pet_position = area.avatar - Vector2(26,0)
	area.message = ""
	r.key(KEY_RIGHT,true)
	for i in 23:
		if shore.x-area.avatar.x <= 14: break
		await r.wait_frames(1)
	r.key(KEY_RIGHT,false)
	await r.wait_frames(6)
	await r.press(KEY_E,5)
	r.verify(cast.active and cast.site_id==location,"낚시터 "+location)
	if not cast.active:
		await r.press(KEY_ESCAPE,3)
		return
	var rig:String = RIG[location]
	await r.press(KEY_LEFT if rig=="lure" else KEY_RIGHT,12)
	r.verify(cast.rig_id==rig,Gear.RIG_NAMES[rig])
	var species:String = farm.fishing.preview_catch(farm,location,rig)
	var count:int = farm.item_count(species)
	# Let go of the surf rod at the top of its charge. Twitch a lure twice.
	if rig=="surf":
		r.key(KEY_SPACE,true)
		await r.wait_frames(10)
		r.key(KEY_SPACE,false)
		r.verify(cast._cast_power>=0.8,"원투 거리")
	else:
		await r.press(KEY_SPACE)
	if rig=="lure":
		await r.wait_frames(13)
		await r.press(KEY_SPACE,11)
		await r.press(KEY_SPACE)
	for i in 68:
		if cast.stage!=Angling.Stage.WAIT: break
		await r.wait_frames(1)
	await r.wait_frames(5)
	r.verify(cast.stage==Angling.Stage.BITE,"입질")
	r.key(KEY_SPACE,true)
	var hold := true
	for i in 155:
		if cast.stage!=Angling.Stage.REEL: break
		# Short repeated turns on the gyeonji. Other reels use drag control.
		var next := hold
		if rig=="gyeonji": next = i%4!=3
		elif cast.tension>0.79: next = false
		elif cast.tension<0.44: next = true
		if next!=hold:
			hold = next
			r.key(KEY_SPACE,hold)
		await r.wait_frames(1)
	if hold: r.key(KEY_SPACE,false)
	r.verify(cast.stage==Angling.Stage.RESULT and cast.outcome==1,"낚아 올리기")
	await r.wait_frames(37)
	r.verify(not cast.active and farm.item_count(species)==count+int(not Angling.Scale.release(species,cast.length_mm)) and farm.fishing.remaining(farm.day)==attempts-1,"어획 확인 "+species)
	if cast.active: await r.press(KEY_ESCAPE,21)
	await r.press(KEY_ESCAPE,3)
	r.verify(not area.visible and not cast.visible,"농장 복귀")
