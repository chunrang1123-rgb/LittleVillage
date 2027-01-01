extends RefCounted
## The two entrances and the low platform are all approached from the path.
## The fishing pier, camping spot and the guide's walking circuit stay clear.
const Art=preload("res://scripts/resort_art.gd")
const LODGE:=0
const KITCHEN:=1
const DECK:=2
const DOORS:=[Vector2(182,119),Vector2(525,135),Vector2(166,282)]
const WALLS:=[Rect2(147,56,111,55),Rect2(464,62,121,65),Rect2(124,253,77,21)]
const NAMES:=["달여울 펜션","솔잎 삼계탕","물가 평상"]
const OPEN:=[480,600,360]
const CLOSE:=[1260,1200,1320]
const PRICE:=[80,140,0]
const MINUTES:=[60,40,10]
const RECOVERY:=[Vector3i(22,0,12),Vector3i(35,8,0),Vector3i(5,1,1)]
const DETAILS:=["마루에서 한숨  ·  80원 / 60분  ·  기력 +22  마나 +12","삼계탕 한 그릇  ·  140원 / 40분  ·  기력 +35  체력 +8","무료로 10분 쉬기  ·  기력 +5  체력 +1  마나 +1"]
var _quote:=""
var _deadline:=-1.0
var _offer:=-1

static func blocked(p:Vector2)->bool:
	for r:Rect2 in WALLS:
		if r.has_point(p):return true
	return false

static func swimming(f)->bool:
	return f.season_name()=="Summer" and f.weather_name()=="Clear" and f.minute_of_day>=540 and f.minute_of_day<1080

static func _open(f,place:int)->bool:
	return f.minute_of_day>=OPEN[place] and f.minute_of_day<CLOSE[place]

static func _near(p:Vector2)->int:
	for i in DOORS.size():
		if p.distance_squared_to(DOORS[i])<289:return i
	return -1

func _confirmed(c,i:int)->bool:
	return i==_offer and _offer!=-1 and c.message==_quote and c._clock<_deadline

func hint(c)->String:
	var i:=_near(c.avatar)
	if i<0:return ""
	if not _open(c._farm,i):
		return "E  %s  ·  이용 시간 %02d시~%02d시"%[NAMES[i],OPEN[i]/60,CLOSE[i]/60]
	if _confirmed(c,i):return "E  %d원 내고 이용하기   ·   이동하면 취소"%PRICE[i]
	return "E  "+NAMES[i]+"  ·  "+DETAILS[i]

func _tell(c,text:String)->void:
	c.chat.close(c)
	c._conversing=""
	c.clue_line=""
	c.message=text
	c._last_dialogue=text
	c._speech_left=5.0
	c.queue_redraw()

func interact(c)->bool:
	var i:=_near(c.avatar)
	var accepted:=_confirmed(c,i)
	_offer=-1
	if i<0:return false
	var f=c._farm
	var v=f.vitals
	var gain:Vector3i=RECOVERY[i]
	if not _open(f,i):
		_tell(c,"%s  ·  %02d시부터 %02d시까지 들러 주세요."%[NAMES[i],OPEN[i]/60,CLOSE[i]/60])
	elif v.stamina>=v.max_stamina and (gain.y==0 or v.health>=v.max_health) and (gain.z==0 or v.mana>=v.max_mana):
		_tell(c,["마루 끝 풍경이 울린다. 잘 쉬었으니 물소리를 따라 걸어 볼까?","솥에서 인삼 향이 난다. 지금은 배가 부르니 이따 다시 오자.","물살에 튜브가 빙글빙글 돈다. 좀 더 놀다 올까?" if swimming(f) else "바위 사이로 흐르는 물을 잠시 바라봤다."][i])
	elif f.coins<PRICE[i]:
		_tell(c,"조금 모자라네요. 다리 건너 평상에서는 공짜로 쉴 수 있어요.")
	elif PRICE[i]>0 and not accepted:
		_offer=i
		_deadline=c._clock+5.0
		_quote=DETAILS[i]+"  ·  E 한 번 더"
		_tell(c,_quote)
	else:
		var before:=Vector3i(v.stamina,v.health,v.mana)
		f.coins-=PRICE[i]
		f.tick(float(MINUTES[i])/f.GAME_MINUTES_PER_SECOND)
		v.recover(gain.x,gain.y,gain.z)
		var result:=Vector3i(v.stamina,v.health,v.mana)-before
		var line:String=["베개에 머리를 대니 물소리가 자장가 같다.","찹쌀까지 싹 비웠다. 온몸이 뜨끈하다.","평상에 앉아 물소리를 들었다."][i]
		if result.x>0:line+="  기력 +%d"%result.x
		if result.y>0:line+="  체력 +%d"%result.y
		if result.z>0:line+="  마나 +%d"%result.z
		_tell(c,line)
	return true

func draw(c)->void:
	if _offer!=-1 and not _confirmed(c,_near(c.avatar)):
		if c.message==_quote:c.message=""
		_offer=-1
	var f=c._farm
	Art.draw(c,swimming(f),_open(f,LODGE),_open(f,KITCHEN))
