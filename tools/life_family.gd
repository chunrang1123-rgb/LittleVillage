extends RefCounted
## Family chapter, 15 fps. Cut travel and the repeated school visits between
## milestones. Even on omitted days all conversations go through the real UI.
## The caller picks the dates for the children and any home improvements.

func _tap(r,key:int)->void:
	r.key(key,true)
	r.key(key,false)

func _scene(r,choice:String,frames:int)->void:
	var book=r.world.hearts
	r.verify(book.visible and book.page=="scene" and book._choice==choice,choice+" "+book._line)
	if frames>0:await r.wait_frames(frames)
	_tap(r,KEY_ENTER)

func _confirm(r,key:int,choice:String,hold:int)->void:
	var book=r.world.hearts
	await r.press(key,13)
	r.verify(book.page=="ask" and book._choice==choice,"마음 확인 "+choice)
	_tap(r,KEY_Y)
	await _scene(r,choice,hold)

func _school(r,n:int)->void:
	var f=r.farm
	var area=r.area
	var book=r.world.hearts
	f.tick(maxi(0,600-f.minute_of_day)/f.GAME_MINUTES_PER_SECOND)
	var spot:Dictionary=area.heart_location(f,0)
	r.place(spot.pos+Vector2(-23,2))
	if n==1:await r.wait_frames(20)
	elif n in [10,20,21,27,34,35]:await r.wait_frames(9)
	# The notebook normally opens directly to the nearest neighbour.
	# On market days another walker can be closer. Select the teacher from
	# the list in that case. Conversations still require actual proximity.
	_tap(r,KEY_F2)
	if book.page=="person" and (book.who!=0 or n==1):_tap(r,KEY_ESCAPE)
	if book.page=="list":
		if n==1:
			await r.wait_frames(20)
			r.verify(book._buttons.size()==6,"이웃 여섯 사람")
		_tap(r,KEY_1)
		_tap(r,KEY_ENTER)
	r.verify(book.visible and book.page=="person" and book.who==0 and book._near(),"서윤 씨와 만난 날 %d"%n)
	if n==1:await r.wait_frames(17)
	if n in [10,20,27,34,35]:await r.wait_frames(10)

func romance(r)->void:
	var f=r.farm
	var kin=f.family
	r.verify(kin.spouse<0 and kin.partner<0,"이웃으로 시작")
	r.area.open_region(f,"village")
	for n in range(1,35):
		if n>1:r.next_day()
		await _school(r,n)
		if n<=34 and kin.reason(f,0,"talk")=="":
			_tap(r,KEY_1)
			await _scene(r,"talk",34 if n==1 else 0)
		if n==1 and f.item_count("carrot")>0 and kin.reason(f,0,"gift","carrot")=="":
			var before:int=f.item_count("carrot")
			await r.press(KEY_2,11)
			await _confirm(r,KEY_1,"gift",29)
			r.verify(f.item_count("carrot")==before-1,"농장에서 딴 당근 선물")
		if (n==10 and kin.stories(0)==0) or (n==27 and kin.stories(0)==1):
			_tap(r,KEY_3)
			await _scene(r,"story",38)
		if n==20:
			await _confirm(r,KEY_4,"confess",35)
			r.verify(kin.partner==0 and kin.dating_day==f.day,"연인이 된 날")
		if n in [21,24,30]:
			_tap(r,KEY_5)
			await _scene(r,"date",32 if n==21 else 0)
		if n==34:
			r.verify(kin.points(0)>=80 and kin.stories(0)==2 and kin.dates(0)==3,"추억 두 편과 데이트 세 번")
			r.verify(kin.reason(f,0,"propose")!="" and kin.proposed==-1,"두 계절 동안 교제")
		_tap(r,KEY_F2)
	await r.press(KEY_ESCAPE,6)
	r.verify(not r.area.visible and not r.world.hearts.visible,"농장으로 돌아오기")

func ceremony(r)->void:
	var f=r.farm
	var kin=f.family
	r.area.open_region(f,"village")
	await _school(r,34)
	r.verify(f.day>=kin.dating_day+kin.COURTSHIP,"교제 56일")
	await _confirm(r,KEY_4,"propose",37)
	r.verify(kin.proposed==0 and kin.spouse==-1,"청혼")
	_tap(r,KEY_F2)
	r.next_day()
	await _school(r,35)
	await _confirm(r,KEY_4,"wedding",54)
	r.verify(kin.spouse==0 and kin.married_day==f.day,"혼례")
	_tap(r,KEY_F2)
	await r.press(KEY_ESCAPE,6)
	r.verify(not r.area.visible and not r.world.hearts.visible,"혼례 뒤 농장으로")

func _album(r)->void:
	r.place(r.world.START_POSITION)
	await r.wait_frames(16)
	await r.press(KEY_F2,13)
	var book=r.world.hearts
	r.verify(book.visible and book.page=="home" and book._near(),"아침에 만난 가족")

func _welcome(r,index:int)->void:
	await _album(r)
	await r.press(KEY_4,11)
	r.verify(r.world.hearts.page=="names","아이 이름 정하기")
	await _confirm(r,KEY_1 if index==0 else KEY_3,"welcome",39)
	var f=r.farm
	r.verify(f.family.children.size()==index+1 and f.family.child_stage(f,index)=="아기","식구가 늘었어요")
	await r.press(KEY_F2,9)

func welcome(r)->void:
	await _welcome(r,0)

func toddler(r)->void:
	await _album(r)
	await r.press(KEY_5,10)
	_tap(r,KEY_1)
	await _scene(r,"child",34)
	r.verify(r.farm.family.child_stage(r.farm,0)=="유아","첫째의 걸음마")
	await r.press(KEY_F2,6)

func sibling(r)->void:
	await _welcome(r,1)
	r.verify(r.farm.family.helpers(r.farm)==1,"동생과 첫째")

func family_day(r)->void:
	var f=r.farm
	var kin=f.family
	r.verify(kin.helpers(f)==2,"아이 둘이 자란 겨울")
	await _album(r)
	await r.press(KEY_5,12)
	_tap(r,KEY_2)
	await _scene(r,"child",32)
	await r.press(KEY_ESCAPE,8)
	var water:bool=kin.reason(f,0,"help_farm","water")==""
	_tap(r,KEY_1 if water else KEY_2)
	await _scene(r,"help_farm",40)
	r.verify(kin.help_day==f.day and kin.help_kind==("water" if water else "forage"),"함께한 아침일")
	await r.press(KEY_F2,38)

func upgrade(r)->void:
	var f=r.farm
	var v=r.world.home_view
	var initial:int=f.home_level
	r.place(r.world.SLEEP)
	await r.wait_frames(11)
	await r.press(KEY_V,19)
	r.verify(v.visible and f.home_offer().can_upgrade,"집을 넓힐 준비")
	if v.visible and f.home_offer().can_upgrade:
		await r.press(KEY_ENTER,7)
		await r.press(KEY_LEFT,9)
		await r.press(KEY_ENTER,21)
		r.verify(f.home_level==initial+1,"우리 집 증축")
	if v.visible:await r.press(KEY_ESCAPE,19)
