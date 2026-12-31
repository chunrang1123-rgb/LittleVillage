extends RefCounted
## Winter diary. Visit from day 309 after the winter chapter, before day 325.
## The responses below are selected by their text. Choice
## positions depend on the day. Every shift is completed and paid normally.
const D=preload("res://scripts/district.gd")
const VISITS:=[
	[309,620,16,["토끼","세 장","물 담은 대야"]],
	[310,565,3,["숲에선 불씨 조심","빨간 깃발","세 벌"]],
	[311,745,5,["동쪽 접수대","큰 글씨 안내판","열어서 잡아 드리기"]],
	[312,522,15,["여섯 개","동쪽","당근"]],
	[313,610,0,["농협 모종 나눔","귀농 지원 창구","중앙시장 장터 부엌"]],
	[314,835,1,["남쪽 학교길","깨끗한 완충 종이","오른쪽 소포함"]],
	[315,687,2,["여섯 꾸러미","초록 상자","덩굴 유인끈"]],
	[316,922,13,["작은 호미","장작 도끼","양털 가위"]],
	[317,753,12,["당근","씨감자 둘과 감자 하나","상추 바구니"]],
	[318,1110,8,["파란 그릇","꼬치어묵","여덟 꼬치"]],
	[319,479,14,["아이스크림","계란은 따로 담기","네 병"]],
	[320,1088,6,["치킨무 한 팩","세 개","찰옥수수 닭강정"]],
	[321,730,9,["초당 순두부찌개","돼지고기 김치찌개","네 조각씩"]],
	[322,1040,10,["남쪽 다리","손짜장면","젓가락 둘과 단무지 둘"]],
	[323,635,11,["유자차","아이스 아메리카노","감자빵"]],
	[324,1180,7,["두 장","살얼음 식혜","들기름"]]
]

func _door(a,i:int)->Vector2:
	if i<6:return D.entrance(D.public_foot(i))
	if i<12:return D.entrance(D.DINERS[i-6])
	if i<15:return a.SHOPS[i-12][1]
	return D.entrance(D.SCHOOL_FEET[i-15])

func _work(r,site:int,picks:Array)->void:
	var a=r.area
	var f=r.farm
	var room=a.workplace
	var long_take:=site in [3,5]
	var offer:Dictionary=f.jobs.offer(f,site)
	var cash:int=f.coins
	var p:Vector2=_door(a,site)
	r.place(p+Vector2(18 if site%2 else -18,0))
	await r.wait_frames(14 if long_take else 8)
	await r.press(KEY_F,3)
	r.verify(room.visible and room.site==site and offer.enabled,offer.title+" · 출근")
	if not room.visible:return
	await r.press(KEY_E)
	for j in 55:
		if room.mode=="offer":break
		await r.wait_frames(1)
	await r.wait_frames(16 if long_take else 8)
	await r.press(KEY_ENTER)
	for n in picks.size():
		var card:Dictionary=f.jobs.card()
		if card.is_empty():break
		var pick:int=card.choices.find(picks[n])
		if pick<0:break
		await r.wait_frames((26 if n==0 else 19) if long_take else (18 if n==0 else 14))
		await r.press(KEY_1+pick,(20 if long_take else 13) if n==2 else (12 if long_take else 7))
		if n!=2:await r.press(KEY_ENTER)
	r.verify(room.mode=="finished" and f.coins==cash+offer.wage,offer.title+" · 세 건 완료 후 품삯")
	await r.press(KEY_ESCAPE,3)
	if room.visible and room.mode=="cancel":await r.press(KEY_Y,3)

func _ride(r)->void:
	var a=r.area
	var f=r.farm
	r.place(Vector2(280,181))
	await r.wait_frames(5)
	await r.press(KEY_P,15)
	await r.press(KEY_1,5)
	r.verify(a.transport.kind=="bike","퇴근길 자전거")
	await r.walk(KEY_RIGHT,26)
	await r.press(KEY_X,4)
	r.key(KEY_DOWN,true)
	for i in 15:
		if a.avatar.y>=237:break
		await r.wait_frames(1)
	r.key(KEY_DOWN,false)
	await r.wait_frames(7)
	var time:int=f.minute_of_day
	await r.press(KEY_B,18)
	r.verify(a.pause_seat.sitting and f.minute_of_day>=time+10,"겨울 벤치에서 10분 쉬기")
	await r.press(KEY_ESCAPE,3)

func play(r,short:=false)->void:
	for visit in VISITS:
		if short and visit[2] not in [3,5,15,13,8]:continue
		r.date(visit[0],visit[1])
		if not r.area.open_region(r.farm,"village"):return
		await _work(r,visit[2],visit[3])
		if visit[2]==13:await _ride(r)
		await r.press(KEY_ESCAPE,2)
		r.verify(not r.area.visible,"아르바이트 마치고 귀가")
