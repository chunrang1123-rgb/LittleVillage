extends RefCounted
## A seat takes no inventory slot or currency. Getting up never displaces the
## player or spends time. Each active rest spends just ten in-game minutes.
const Art=preload("res://scripts/minhwa_art.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const SEATS:=[Vector2(1018,298),Vector2(2424,439),Vector2(4181,337),Vector2(5088,365),Vector2(1067,-332),Vector2(1980,1325)]
const PARK:=[Vector2(6064,1226),Vector2(6272,1281),Vector2(6486,1289),Vector2(6745,1143)]
const FLOWERS:=preload("res://scripts/avenue.gd").SEATS
const LINES:=["꽃잎이 무릎에 한 장 내려앉았어요.","풀벌레 소리 사이로 버스가 지나가요.","낙엽을 밟는 소리가 골목 끝에서 들려요.","호주머니 속 군밤이 아직 따뜻해요."]
const Rest=preload("res://scripts/rest_timer.gd")
var sitting:=false
var roof:=false
var foot:=Vector2.ZERO
var old:=Vector2.ZERO

func reset()->void:
	sitting=false
	roof=false

func nearest(c)->Vector2:
	if c.id!="village":return Vector2.INF
	for bank in [c.Square.BENCHES,SEATS,PARK,FLOWERS,c.Precinct.benches()]:
		for s in bank:
			if c.avatar.distance_squared_to(s)<1444:return s
	return Vector2.INF

func get_up(c)->void:
	if not sitting:return
	if sitting:c.avatar=old
	reset()
	c.message="자리에서 일어났어요."
	c._keys.clear()

func hint(c)->String:
	if sitting:return "B  10분 더 쉬기   ·   방향키로 일어서기"
	if c.transport.stop(c.avatar):return "B  정류장에서 비 피하기" if c._farm.weather_name()=="Rain" else "B  정류장에서 10분 쉬기"
	if nearest(c)!=Vector2.INF:return "B  벤치에서 10분 쉬기"
	return ""

func sit(c)->bool:
	if c.id!="village":return false
	if not sitting:
		roof=c.transport.stop(c.avatar)
		if not roof:
			foot=nearest(c)
			if foot==Vector2.INF:return false
		else:
			var j:int=c.transport.nearest(c.avatar)
			foot=c.District.STOPS[j]+Vector2(34,-9 if j==3 else 23)
		if c._farm._active_offset()+Rest.MINUTES>=c._farm.ACTIVE_MINUTES:
			c.message=Rest.take(c._farm,"outside")
			return true
		c._farm.rider.dismount()
		c.transport.kind="walk"
		old=c.avatar
		sitting=true
		c._keys.clear()
		c.walking=false
		var sit_at:=foot+Vector2(0,5)
		if not c.blocked(sit_at):c.avatar=sit_at
	c.message=Rest.take(c._farm,"shelter" if roof else "bench")
	return true

func rest(c)->void:
	if sit(c):return
	c.message=Rest.take(c._farm,"outside")

func detail(c)->String:
	if c._farm.weather_name()=="Rain":return "지붕 위로 빗방울이 도도독 떨어져요." if roof else "젖은 흙냄새가 나요. 정류장에서 비를 피할까요?"
	if c._farm.weather_name()=="Snow":return "지붕에 눈이 소복이 쌓여요." if roof else "벤치에 쌓인 눈을 털고 앉았어요."
	return LINES[c._farm._season_index()]

func furniture(c,view:Rect2)->void:
	for s in SEATS:
		if not view.grow(74).has_point(s):continue
		c._ellipse_shadow(s,66,9)
		Art.sprite(c,"park",1,Rect2(s-Vector2(33,43),Vector2(66,43)))
		Art.sprite(c,"park",5,Rect2(s-Vector2(52,26),Vector2(26,28)))
		if c._farm.weather_name()=="Snow":
			c._r(Rect2(s-Vector2(28,39),Vector2(56,3)),"#f3f9ff")

func draw(c)->void:
	var p:Vector2=(foot-c.view.position+c.PLAY.position).round()
	Actor._vertical(c,p+Vector2(0,1),false,0,roundi(0.55*sin(c._clock*1.8)),true)
	if roof:
		var tex=Art.world_texture("pumps")
		var r:=Art.world_source_box("pumps",1)
		r.size.y*=0.28
		c.draw_texture_rect_region(tex,Rect2(p-Vector2(33,43),Vector2(66,12)),r)
