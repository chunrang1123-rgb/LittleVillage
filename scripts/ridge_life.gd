extends RefCounted
## Wayside life on the real two upland maps. Every stop is optional and uses
## existing paths, economy and clock. No new save keys or global timers.
const Scenery = preload("res://scripts/ridge_scenery.gd")
const STOPS := {
	"backmountain": [
		[Vector2(99,180),"산채비빔밥",23],
		[Vector2(178,179),"산나물 좌판",18],
		[Vector2(109,208),"등산용품점",17],
		[Vector2(490,182),"황장금표",22],
		[Vector2(518,290),"탐방 안내소",24],
		[Vector2(320,635),"범종각",22],
		[Vector2(482,643),"솔등사",26],
		[Vector2(520,786),"일주문",21],
		[Vector2(1230,825),"양지바른 묘역",23]
	],
	"range": [
		[Vector2(139,166),"산불감시초소",23],
		[Vector2(324,101),"사다리 고개",23],
		[Vector2(531,291),"산지기 쉼터",24],
		[Vector2(1599,145),"솔마루봉",19]
	]
}
static func _near(c) -> String:
	if c.bank()!="":return ""
	var best:=INF
	var title:=""
	for stop in STOPS.get(c.id,[]):
		var d:float=c.avatar.distance_to(stop[0])
		if d<=stop[2] and d<best:
			best=d
			title=stop[1]
	return title

static func _day(c) -> bool:
	return c._farm.minute_of_day >= 360 and c._farm.minute_of_day < 1080

static func hint(c) -> String:
	var title := _near(c)
	match title:
		"": return ""
		"산채비빔밥":
			if not _day(c): return "E  산채식당 · 문 여는 시간 06시~18시"
			return "E  산채비빔밥 한 그릇  ·  80원  ·  기력 +24  ·  10분"
		"범종각": return "E  범종각에서 귀 기울이기"
		"솔등사": return "E  솔등사 툇마루에서 10분 쉬기 · 기력 +6 · 마나 +4"
		"양지바른 묘역": return "E  묘역에 떨어진 나뭇가지 치우기"
		"솔마루봉": return "E  돌탑 사이로 산 너머 바라보기"
		_: return "E  "+title+" 둘러보기"

static func visit(c) -> bool:
	var title := _near(c)
	if title == "": return false
	var text := _story(c,title)
	if c.listening and c.sound._voice!=null:
		var sound:AudioStreamPlayer=c.sound._voice
		var cue:AudioStreamWAV=null
		if title=="범종각":
			cue=bell() if _bell_hour(c._farm.minute_of_day) else c.sound.sound("bell")
		elif title=="산채비빔밥" and text.ends_with("80원 지출"): cue=c.sound.sound("soup")
		elif title=="솔마루봉" and _day(c) and c._farm.weather_name()=="Clear": cue=c.sound.sound("bird")
		if cue!=null and not sound.playing:
			sound.stream=cue
			sound.volume_db=-11
			sound.pitch_scale=1.0
			sound.play()
	c.chat.close(c)
	c.message = text
	c._last_dialogue = text
	c._speech_left = 4.5
	c.queue_redraw()
	return true

static func _story(c, title:String) -> String:
	var farm = c._farm
	var season:int = farm._season_index()
	var sunny:bool = farm.weather_name()=="Clear"
	var v = farm.vitals
	match title:
		"산채비빔밥":
			if not _day(c): return "불이 꺼졌다. 유리문에 내일 아침 여섯 시부터 밥을 짓는다는 쪽지가 붙어 있다."
			if v.stamina == v.max_stamina: return "아직 배가 든든하다. 주인이 들기름 병을 채우고 있다."
			if farm.coins < 80: return "한 그릇에 80원. 주머니를 뒤져 보니 밥값이 모자란다."
			farm.coins -= 80
			farm.tick(10.0 / farm.GAME_MINUTES_PER_SECOND)
			v.recover(24,0,0)
			return "%s에 들기름 한 방울. 밥알 하나까지 싹 비웠다.  ·  80원 지출"%["참나물","곤드레","표고볶음","묵나물"][season]
		"산나물 좌판":
			if not _day(c): return "빈 소쿠리들이 엎어져 있다. 잔돈 통도 거두어 갔다."
			return ["아주머니가 달래 뿌리에 묻은 흙을 톡톡 턴다. “아침 이슬 마르기 전에 캤어.”","“장마철엔 널어 둔 나물 거두느라 바빠.” 처마에 곤드레가 매달려 있다.","소쿠리 아래 솔잎이 깔렸다. 그 위로 송이 향이 올라온다.","아주머니가 말린 취나물을 두 손으로 꼭꼭 눌러 담는다."][season]
		"등산용품점":
			if not _day(c): return "문에 걸린 빛바랜 리본에 ‘해 지기 전에 내려오세요’라고 적혀 있다."
			return "주인이 등산화 끈을 다시 매 준다. “동쪽 계곡을 건너면 돌길이에요.”" if sunny else "빗물받이 밑에 젖은 우비가 줄지어 걸려 있다. 스틱 끝의 진흙을 털었다."
		"황장금표": return "황장금표. 궁궐에 쓸 소나무를 지키려 함부로 베지 말라고 새긴 표식이다."
		"탐방 안내소": return "남쪽 갈림길에서 외바위 오른쪽으로 내려가면 솔등사. 절 동쪽엔 연못이 있다."
		"일주문": return "등을 올려다보니 작은 용 아홉 마리가 기둥 사이를 누비고 있다."
		"범종각":
			if _bell_hour(farm.minute_of_day):
				return "두웅…… 골짜기를 돌아온 종소리가 발밑 돌계단까지 울린다."
			return "처마 끝 풍경에 매달린 쇠물고기 한 마리가 바람에 딸랑거린다."
		"솔등사":
			if farm.minute_of_day >= 110 and farm.minute_of_day < 360: return "절 마당에 새벽안개가 내린다. 이제 집에 돌아갈 시간이다."
			if v.stamina == v.max_stamina and v.mana == v.max_mana: return "마루에 손을 짚으니 오래된 나뭇결이 느껴진다. 몸도 마음도 가볍다."
			farm.tick(10.0 / farm.GAME_MINUTES_PER_SECOND)
			v.recover(6,0,4)
			return "마루에 앉아 %s  ·  10분 휴식"%["꽃잎 내려앉는 소리를 들었다.","대숲의 매미 소리를 들었다.","돌담 옆 국화 향을 맡았다.","소나무에 쌓인 눈을 바라봤다."][season]
		"양지바른 묘역": return "잔가지를 치우고 조용히 고개를 숙였다. %s"%["무덤가에 연보라 제비꽃이 피었다.","풀을 벤 지 얼마 안 됐는지 풋내가 난다.","누군가 놓고 간 햇밤 세 알이 반짝인다.","눈 위로 고라니 발자국이 이어진다."][season]
		"산불감시초소":
			if not _day(c): return "불씨 조심. 감시 일지엔 오늘 마지막 순찰 시간이 적혀 있다."
			return "감시원이 무전기에 대고 외친다. “바람이 세졌어요. 능선 쪽 한 번 더 돌아볼게요.”" if season in [0,2] else "감시원이 쌍안경을 닦고 있다. 계곡 쪽에서 무전 소리가 들린다."
		"사다리 고개": return "절벽에 붙인 계단이 사다리처럼 가파르다. 정상 가는 길은 오른쪽 멀리, 광산 앞까지 이어진다."
		"산지기 쉼터": return "산지기가 흙 묻은 장화를 벗는다. “폭포 보려거든 동쪽으로 한참 가서 남쪽 물길을 따라가.”" if _day(c) else "장작을 켜켜이 쌓아 두었다. 틈새로 산다람쥐가 쏙 들어간다."
		"솔마루봉":
			if not _day(c):return "산자락에 마을 불빛이 하나둘 반짝인다. 세 돌탑 옆에 바람만 남았다."
			if not sunny:return "구름이 바위 끝까지 밀려온다. 세 돌탑 중 가장 먼 탑이 잠깐씩 사라진다."
			return "세 돌탑 사이로 %s 저 아래 절 마당이 손톱만 하다."%["연둣빛 능선이 겹친다.","뭉게구름이 솟는다.","단풍 든 골이 이어진다.","눈 덮인 봉우리들이 빛난다."][season]
	return ""

static func paint(c, view: Rect2) -> void:
	Scenery.paint(c,view,_day(c))


# A single unlooped bronze strike. The existing region voice stops on exit,
# pause and mute so a temple bell never follows the player back to the farm.
static var _resonance: AudioStreamWAV
static func _bell_hour(minute:int)->bool:
	return (minute>=360 and minute<420) or (minute>=1020 and minute<1140)

static func bell()->AudioStreamWAV:
	if _resonance!=null: return _resonance
	var hz:=16000
	var pcm:=PackedByteArray()
	pcm.resize(hz*6)
	for i in range(hz*3):
		var t:=float(i)/hz
		var damp:=exp(-t*1.5)*minf(1.0,t*275)*minf(1.0,(3.0-t)*8)
		var low:=sin(TAU*153*t)+0.64*sin(TAU*154.2*t)
		var upper:=0.42*sin(TAU*346*t)+0.26*sin(TAU*486*t)+0.19*sin(TAU*749*t)
		pcm.encode_s16(i*2,roundi(8800*damp*(low+upper*exp(-t*3))))
	_resonance=AudioStreamWAV.new()
	_resonance.mix_rate=hz
	_resonance.format=AudioStreamWAV.FORMAT_16_BITS
	_resonance.data=pcm
	return _resonance
