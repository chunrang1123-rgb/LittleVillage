extends "res://tools/record_year.gd"
## Four separate mornings. V, direction, kick, shutter and surfacing are real inputs.
const District=preload("res://scripts/district.gd")

func leg(x:int,y:int,n:int,kick:=false)->void:
	var h:=KEY_D if x>0 else KEY_A
	var v:=KEY_S if y>0 else KEY_W
	if x:key(h,true)
	if y:key(v,true)
	if kick:key(KEY_SHIFT,true)
	await wait_frames(n)
	if kick:key(KEY_SHIFT,false)
	if x:key(h,false)
	if y:key(v,false)

func shoot(i:int)->void:
	var d=area.diving
	verify(d.nearby()==i,"렌즈 "+str(i)+" "+str(d.swimmer))
	await press(KEY_SPACE,17)
	verify(d.photos&(1<<i)!=0,"촬영 성공")

func visit(site:String,n:int)->void:
	verify(area.open_region(farm,site),"물가 "+site)
	if site=="village":
		area.lens=.9
		place(Vector2(District.river(-1120)-50,-1120))
	else:place(area.FISHING[site])
	await wait_frames(9)
	await press(KEY_V,10)
	var d=area.diving
	if n==4:await press(KEY_2,12)
	elif n==2:await press(KEY_1,5)
	verify(d.visible and not d.started and d._index==n,"잠수 준비")
	if not d.visible:return
	match n:
		0:
			await leg(0,1,18)
			await leg(1,1,6)
			await shoot(0)
			await leg(-1,-1,7)
			await leg(0,-1,19,true)
		3:
			await leg(0,1,17,true)
			await shoot(0)
			await leg(-1,-1,11)
			await leg(0,-1,19,true)
		2:
			await leg(1,1,8)
			await shoot(0)
			await leg(-1,-1,10)
		4:
			await leg(1,0,28,true)
			await leg(1,0,25,true)
			await leg(0,1,11)
			await shoot(2)
			await leg(0,-1,12)
			await leg(-1,0,28,true)
			await leg(-1,0,30,true)
	await wait_frames(20)
	verify(d.finished and d.paid,"부표 귀환  "+str(d.swimmer)+" 공기  "+str(d.oxygen))
	if n==4:
		await press(KEY_B,38)
		verify(d.album and farm.dives.masks[4]&4!=0,"푸른 종 기록")
		await press(KEY_B,3)
	await press(KEY_ESCAPE,3)
	await press(KEY_ESCAPE,3)
	verify(not area.visible,"귀가")

func run()->void:
	seed(3730)
	setup()
	farm.start_farm()
	farm.companion.adopt("cat")
	world._refresh_land()
	world.toolbelt_view.show()
	date(29,540)
	await visit("coast",0)
	date(30,630)
	await visit("village",3)
	date(31,720)
	await visit("reservoir",2)
	date(32,900)
	await visit("reservoir",4)
	var copy:=Farm.new()
	verify(copy.restore(farm.snapshot()) and copy.dives.total()==4,"잠수 기록 저장")
	await finish()
