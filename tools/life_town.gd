extends RefCounted
## Visit a five-day market, starting in the morning. Each exterior cut is
## staged like record_year. All interactions use the real keyboard handlers.
const D=preload("res://scripts/district.gd")

func _office(r,i:int)->void:
	var p:=D.entrance(D.public_foot(i))
	r.place(p+Vector2(24,55))
	await r.wait_frames(10)
	r.key(KEY_UP,true)
	for j in 17:
		if r.area.avatar.y<p.y+6:break
		await r.wait_frames(1)
	r.key(KEY_UP,false)
	await r.wait_frames(11)

func _shift(r)->void:
	var f=r.farm
	var room=r.area.workplace
	var wage:int=f.jobs.offer(f,4).wage
	var before:int=f.coins
	await _office(r,4)
	await r.press(KEY_F,16)
	await r.press(KEY_E)
	for i in 65:
		if room.mode=="offer":break
		await r.wait_frames(1)
	r.verify(room.visible and room.mode=="offer" and f.jobs.offer(f,4).enabled,"경찰서 민원실")
	await r.wait_frames(25)
	await r.press(KEY_ENTER)
	r.verify(f.jobs.site==4,"민원 안내 근무 시작")
	var choices=["쪽빛 꽃무늬 목도리","장날 등굣길","접힌 귀와 초록 방울",
			"남쪽 통학로 지도","감자 장식 열쇠 접수","야간 조명 점검 요청",
			"대나무 손잡이와 노란 끈","남쪽 다리 점검 메모","별 달린 토끼"]
	for n in 3:
		var row:Dictionary=f.jobs.card()
		if row.is_empty():break
		await r.wait_frames(37)
		for i in row.choices.size():
			if row.choices[i] in choices:
				await r.press(KEY_1+i,27)
				break
		if n<2:await r.press(KEY_ENTER)
	r.verify(room.mode=="finished" and f.coins==before+wage,"민원 세 건 해결 · 품삯 받기")
	await r.press(KEY_ESCAPE,10)

func _neighbors(r)->void:
	var a=r.area
	var f=r.farm
	var book=r.world.hearts
	var p:Vector2=a.heart_location(f,0).pos
	r.place(p-Vector2(23,0))
	await r.wait_frames(17)
	await r.press(KEY_T,22)
	r.verify(book.visible and book.page=="person" and book.who==0,"서윤 선생님에게 인사")
	if book.visible:
		await r.press(KEY_1,39)
		r.verify(book.page=="scene" and book._choice=="talk","이웃과 안부 나누기")
		await r.press(KEY_F2,9)
	await _office(r,5)
	await r.press(KEY_E,24)
	r.verify(a.counter.visible and a.counter.office==5,"병원 진료실")
	if a.counter.visible:
		if f.civic.status(f,5).enabled:
			await r.press(KEY_ENTER,21)
			r.verify(a.counter.receipt!="","진료 완료")
		await r.press(KEY_ESCAPE,6)
	r.place(D.entrance(D.DINERS[5])+Vector2(20,0))
	await r.wait_frames(17)
	var previous:int=f.coins
	await r.press(KEY_E,23)
	await r.press(KEY_ENTER,28)
	r.verify(a.dining.visible and f.coins==previous-90,"솔바람 카페 · 아이스 아메리카노")
	await r.press(KEY_ENTER,8)

func _market(r)->void:
	var a=r.area
	var m=a.kitchen_day
	r.place(a.SHOPS[3][1])
	await r.wait_frames(15)
	await r.press(KEY_T,26)
	await r.press(KEY_B,21)
	r.verify(m.visible and a.market_day(),"오일장 · 옥분의 장터 부엌")
	if not m.visible:return
	await r.press(KEY_3,15)
	await r.press(KEY_ENTER,21)
	for i in 6:await r.press(KEY_LEFT if i%2==0 else KEY_RIGHT,9 if i<5 else 4)
	r.verify(m.phase==m.FINISH and m._earned,"메밀 반죽 밀기 · 조리법 익히기")
	await r.wait_frames(30)
	await r.press(KEY_ENTER,10)
	await r.press(KEY_5,17)
	await r.press(KEY_ENTER,22)
	var b=m.rhythm
	await r.press(KEY_SPACE,80)
	for k in [KEY_F,KEY_J,KEY_F,KEY_F,KEY_J,KEY_F]:await r.press(k,10)
	await r.wait_frames(5)
	r.verify(b.phase==b.DONE and b.hits==6,"풍물마당 · 장단 여섯 번 맞추기")
	await r.wait_frames(22)
	await r.press(KEY_ESCAPE,13)
	await r.press(KEY_ESCAPE,9)

func _transit(r)->void:
	var a=r.area
	r.place(D.STOPS[0])
	await r.wait_frames(16)
	await r.press(KEY_E,25)
	r.verify(a.transport.page=="bus","마을버스 승차")
	await r.press(KEY_5,72)
	r.verify(a.avatar.distance_to(D.STOPS[4])<5,"정류장 도착")
	await r.press(KEY_P,15)
	await r.press(KEY_6,23)
	await r.press(KEY_6,67)
	r.verify(a.avatar.distance_to(a.park.ENTRY)<2,"공원까지 택시")
	await r.walk(KEY_RIGHT,18)
	await r.wait_frames(12)

func play(r)->void:
	var a=r.area
	var f=r.farm
	if not a.open_region(f,"village"):return
	await _office(r,1)
	await r.press(KEY_E,22)
	r.verify(a.counter.visible and a.counter.office==1,"우체국 소포 수령")
	if a.counter.visible:
		if f.civic.status(f,1).enabled:
			var old:int=f.item_count("rice_ball")
			await r.press(KEY_ENTER,21)
			r.verify(f.item_count("rice_ball")==old+1,"집에서 온 주먹밥")
		await r.press(KEY_ESCAPE,7)
	await _shift(r)
	await _neighbors(r)
	await _market(r)
	await _transit(r)
	await r.press(KEY_ESCAPE,5)
	r.verify(not a.visible,"귀가")

func business(r)->void:
	var a=r.area
	var f=r.farm
	if not a.open_region(f,"westfield"):return
	r.place(D.entrance(D.SITES[4])+Vector2(19,0))
	await r.wait_frames(23)
	await r.press(KEY_E,26)
	var ev=a.estate
	var row:Dictionary=f.coop.rows(f)[4]
	r.verify(ev.visible,"미경의 가게")
	if row.stage==0 and row.can_upgrade:
		var cash:int=f.coins
		await r.press(KEY_U,27)
		await r.press(KEY_ENTER,26)
		r.verify(f.coop.stage(4)>0 and f.coins==cash-row.price,"미경의 가게 인수")
	if f.coop.stage(4)>0 and not f.coop.rows(f)[4].processing:
		var panel=ev.shop_view
		await r.press(KEY_SPACE,26)
		if panel.visible and panel.staffing:
			await r.press(KEY_ENTER,24)
			r.verify(f.coop.shop.staff.size()>0,"가게 직원 고용")
			await r.press(KEY_TAB,12)
		if panel.visible and not panel._goods.is_empty():
			await r.press(KEY_RIGHT,20)
			await r.press(KEY_ENTER,21)
			r.verify(f.coop.rows(f)[4].processing,"수확물 진열")
		if panel.visible:await r.press(KEY_ESCAPE,7)
	elif row.stage==0 and row.can_act:
		await r.press(KEY_SPACE,19)
		await r.press(KEY_SPACE,26)
		r.verify(f.coop.rows(f)[4].worked,"가게 일손 돕기")
	await r.press(KEY_ESCAPE,7)
	await r.press(KEY_ESCAPE,5)
	r.verify(not a.visible,"가게에서 귀가")
