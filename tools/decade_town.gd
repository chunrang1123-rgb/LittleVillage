extends RefCounted
## Visits share a save, and follow the same key bindings as ordinary play.
const D=preload("res://scripts/district.gd")
const Food=preload("res://scripts/eateries.gd")
const Tales=preload("res://scripts/porch_stories.gd")
const Yard=preload("res://scripts/courtyard_life.gd")
const WORK:=[[],[],[0,1,2],[5,3,4],[12,13,14],[15,16],[6,7,8],[9,10,11],[],[],[]]
const REST:=[[],[],[15],[0,3],[7,8],[1,2],[4,5],[6,9],[10,11,12],[13,14],[]]
const TIMES:=[581,668,766,903,1100,563,772,1040,1173,686,792,964,578,693,834,553,733]
var workplaces:={}
var homes:={}

func mark(r,title:String)->void:
	print("MARK ",Engine.get_process_frames()," ",(r.farm.day-1)/112+1,"년 차  ·  ",title)

func entry(r,i:int)->Vector2:
	if i<6:return D.entrance(D.public_foot(i))
	if i<12:return D.entrance(D.DINERS[i-6])
	if i<15:return r.area.SHOPS[i-12][1]
	return D.entrance(D.SCHOOL_FEET[i-15])

func approach(r,spot:Vector2,minute:int)->void:
	# The perimeter pavement is different at each door.
	var offset:=Vector2.ZERO
	r.street(r.farm.day,minute,spot,1.04)
	for v in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
		var start:Vector2=spot+v*71
		if not r.area.blocked(start) and not r.area.blocked(spot+v*46):
			offset=v
			r.place(start)
			break
	await r.wait_frames(7)
	if offset!=Vector2.ZERO:await r.walk(KEY_UP if offset.y>0 else KEY_LEFT if offset.x>0 else KEY_RIGHT,11)
	await r.wait_frames(6)

func look(r,tag:String)->void:
	var room=r.area.workplace
	await r.press(KEY_R,39)
	r.verify(room.mode=="look" and tag in room._note[2],"살펴보기 "+tag+" "+str(room.foot))
	if room.mode=="look":await r.press(KEY_ENTER,4)

func public_service(r)->void:
	var room=r.area.workplace
	await r.press(KEY_E,42)
	r.verify(room.mode=="offer" and room.can_work(),"경찰서 민원 봉사")
	if room.mode!="offer" or not room.can_work():return
	var start:int=r.farm.coins
	await r.press(KEY_ENTER,21)
	for n in 3:
		var card:Dictionary=r.farm.jobs.card()
		var choice:int=card.choices.find(r.farm.jobs._case()[2])
		await r.press(KEY_1+choice,24 if n==2 else 15)
		r.verify(room.mode==("finished" if n==2 else "result"),"민원 처리 "+str(n+1))
		await r.press(KEY_ENTER,19 if n<2 else 5)
	r.verify(r.farm.coins>start,"한 시간 일한 품삯")

func around(r,i:int)->void:
	var room=r.area.workplace
	match i:
		0,5:
			if i==5:
				await r.walk(KEY_UP,7)
				await r.walk(KEY_RIGHT,18)
				await r.wait_frames(3)
				await r.walk(KEY_UP,3)
				await look(r,"의사")
				await r.walk(KEY_DOWN,3)
				await r.walk(KEY_LEFT,25)
				await r.wait_frames(3)
				await r.walk(KEY_DOWN,6)
			else:await r.walk(KEY_LEFT,7)
			await r.press(KEY_E,19)
			r.verify(room._floors.storey==2,"위층 "+str(i))
			if i==5:
				await r.walk(KEY_LEFT,3)
				await r.wait_frames(2)
				await look(r,"간호사")
				await r.walk(KEY_RIGHT,17)
				await r.wait_frames(2)
				await r.walk(KEY_DOWN,5)
				await r.press(KEY_E,23)
				r.verify(room._floors.storey==3,"산마루 찻방")
				await r.press(KEY_ESCAPE,7)
			else:
				await r.walk(KEY_RIGHT,6)
				await r.press(KEY_T,39)
				if room.mode=="visit":await r.press(KEY_ENTER,4)
			await r.press(KEY_ESCAPE,6)
		1,2:
			await r.press(KEY_E,48)
			r.verify(room.mode=="offer","안내 창구")
			await r.press(KEY_BACKSPACE,4)
		3:
			await r.walk(KEY_UP,7)
			await r.walk(KEY_RIGHT,15)
			await r.wait_frames(3)
			await look(r,"장비")
		4:
			await r.walk(KEY_RIGHT,1)
			await r.wait_frames(3)
			await look(r,"귀가")
			await public_service(r)
		12,13,14:
			await r.walk(KEY_UP,6)
			await r.walk(KEY_RIGHT,12 if i==12 else 8 if i==13 else 9)
			if i==14:await r.walk(KEY_DOWN,2)
			await look(r,["생활 잡화","손공구","간편식"][i-12])
		15,16:
			await r.walk(KEY_LEFT if i==15 else KEY_RIGHT,6)
			await look(r,"관찰" if i==15 else "그림")
		_:
			await r.press(KEY_V,6)
			await r.walk(KEY_UP,7)
			await r.walk(KEY_LEFT if i in [6,8,10] else KEY_RIGHT,10)
			await r.wait_frames(13)
			if i in [6,11]:
				await r.press(KEY_T,44)
				r.verify(room.mode=="chat","식당 손님과 대화")
				if room.mode=="chat":await r.press(KEY_ENTER,4)

func work(r,i:int)->void:
	var title:String=D.OFFICES[i] if i<6 else Food.PLACES[i-6].title if i<12 else ["동네 마트","철물점","편의점"][i-12] if i<15 else D.SCHOOLS[i-15]
	mark(r,title)
	await approach(r,entry(r,i),TIMES[i])
	r.verify(r.area._job_site()==i,"문 앞 "+title+" "+str(r.area.avatar))
	await r.press(KEY_F,17)
	var room=r.area.workplace
	r.verify(room.visible and room.site==i,"실내 "+title)
	if room.visible:
		workplaces[i]=true
		await around(r,i)
		await r.press(KEY_ESCAPE,5)
		r.verify(not room.visible,"나가기 "+title)
	if i in [9,11]:
		await r.press(KEY_E,16)
		r.verify(r.area.dining.visible,"차림표")
		if r.area.dining.visible:
			await r.press(KEY_DOWN,8)
			await r.press(KEY_ENTER,22)
			await r.press(KEY_ESCAPE,4)
	if r.area.visible:r.area.close_region()

func courtyard(r,n:int)->void:
	var sign:=n<0
	var p:=Yard.board(0) if sign else Yard.hearth(n)
	mark(r,"오늘의 장날 소식" if sign else "마당의 가마솥")
	r.street(r.farm.day,548 if sign else 706,p+Vector2(-21,16),1.19)
	await r.wait_frames(44)
	var notice=r.area.passing_notice
	r.verify((notice.board==0 if sign else notice.pot==n) and notice.lines(r.farm).size()==2,"길에서 소식 읽기")
	r.area.close_region()

func visit(r,i:int,m:int)->void:
	var room=r.area.porch_visit
	mark(r,Tales.ROOMS[i][0])
	await approach(r,room.door(r.area,i),m)
	r.verify(r.area._porch_site()==i,"마당 "+str(i))
	await r.press(KEY_R if i==15 else KEY_F,14)
	r.verify(room.visible and room.site==i,"방문 "+str(i))
	if room.visible:
		homes[i]=true
		if i in [0,3,7,12,15]:
			await r.press(KEY_T,57)
			r.verify(room.mode=="chat","집주인 "+str(i))
			await r.press(KEY_ENTER,3)
		else:
			await r.press(KEY_V,5)
			await r.walk(KEY_UP,6)
			await r.wait_frames(11)
		await r.press(KEY_ESCAPE,4)
	r.area.close_region()

func play(r,year:int)->void:
	if year==10:return
	var base:=(year-1)*112
	r.date(base+53,520)
	if year==2:await courtyard(r,-1)
	if year==7:await courtyard(r,2)
	for i in WORK[year]:await work(r,i)
	if year!=2:r.date(base+54,494)
	for i in REST[year]:
		if i==3:await courtyard(r,1)
		if i==7:await courtyard(r,3)
		var m:int=870 if year==2 else (730 if year==4 else 628)+REST[year].find(i)*113
		await visit(r,i,m)
	if year in [5,8,9]:
		r.date(base+55,848)
		var id:=1 if year==5 else 2 if year==8 else 5
		mark(r,D.VENUES[id])
		await r.culture.play(r,id)
	r.verify(not r.world._modal_open(),"마실을 마치고 대문 앞으로")
	if year==9:r.verify(workplaces.size()==17 and homes.size()==16,"일터 17곳과 마실 16곳 방문")
