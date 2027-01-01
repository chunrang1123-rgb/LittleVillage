extends RefCounted
## The cast is deliberately closed: only these six adult residents can be
## courted. A child is a household entry and never an index in this cast.
const PathBook = preload("res://scripts/heart_path.gd")
const PEOPLE := [
	{"name":"한서윤","job":"초등학교 교사","age":29,"hobby":"마을 지도를 손으로 그려요.",
	 "likes":["carrot","potato","cook_ongsimi"],"gifts":["당근","감자","감자옹심이"],
	 "hello":"전학 온 아이들한테 마을 길을 그려 줘요. 농장 가는 길도 넣어도 될까요?",
	 "seasons":["산벚꽃이 핀 자리에 색연필로 점을 찍었어요.","계곡물 소리가 교실까지 들려요. 창문 좀 열어 둘까요?","느티나무 아래 낙엽이 꼭 지도 모양이에요.","눈 위에 발자국이 나란히 났네요. 누가 먼저 왔을까요?"],
	 "titles":["지도에 없는 길","우리만의 범례"],
	 "scenes":["학교 뒤 논둑을 따라 걸었다. 서윤 씨가 지도의 빈틈에 오솔길을 그리고 내게 길 이름을 맡겼다.","서윤 씨가 농장 옆에 작은 별을 그렸다. “여긴 길을 잃어도 찾아갈 수 있는 곳이거든요.”"],
	 "dates":["둘이 그린 지도를 들고 골목을 걸었다. 틀린 길엔 웃는 얼굴을 그려 넣었다.","서윤 씨와 제방에 앉아 오늘 걸어온 길을 서로의 손바닥에 그렸다."],
	 "vow":"매년 우리 집 지도를 새로 그려요. 달라진 자리가 많아지면 좋겠어요."},
	{"name":"윤봄","job":"유치원 교사","age":27,"hobby":"조각천으로 손인형을 만들어요.",
	 "likes":["tomato","milk","cook_corn_milk_porridge"],"gifts":["방울토마토","우유","옥수수우유죽"],
	 "hello":"이 토끼 귀 좀 잡아 주실래요? 손인형 귀가 자꾸 한쪽으로만 서요.",
	 "seasons":["올챙이를 보여 주려다 제가 제일 신이 났어요.","돌멩이에 수박을 그렸는데 자꾸 한입 베어 물고 싶네요.","도토리 모자를 주워 손가락 인형한테 씌워 줬어요.","눈사람 목도리를 뜨다가 제 장갑을 잊어버렸지 뭐예요."],
	 "titles":["외짝 양말 극장","토끼의 첫 관객"],
	 "scenes":["돗자리 위에서 외짝 양말이 토끼로 변했다. 봄 씨가 내 손에 작은 당근 인형을 끼워 줬다.","토끼가 내게만 살짝 고개를 숙였다. “오늘은 내 얘기도 들어 줘서 고맙대요.” 봄 씨가 웃었다."],
	 "dates":["빈 평상에서 둘이 인형극을 했다. 봄 씨의 토끼가 내 대사를 자꾸 가로챘다.","봄 씨와 노을을 등지고 손 그림자를 만들었다. 토끼 두 마리가 나란히 뛰었다."],
	 "vow":"기쁜 날도 지친 날도, 우리 집에선 서로의 첫 관객이 되어 줘요."},
	{"name":"정다은","job":"면사무소 주무관","age":31,"hobby":"사라져 가는 가게의 간판을 찍어요.",
	 "likes":["rice_ball","corn","cook_jeonbyeong"],"gifts":["보리주먹밥","찰옥수수","메밀전병"],
	 "hello":"전입 안내문보다 동네 사진 한 장이 더 오래 남더라고요. 마을을 같이 담아 봐요.",
	 "seasons":["개나리 핀 골목 사진이 올해 달력 표지가 됐어요.","선풍기 바람에 사진들이 날아갔어요. 같이 주워 주실래요?","장날 표정은 이맘때가 제일 좋아요. 햇곡식처럼 환하거든요.","눈 덮인 이발소 앞에서 빨간 간판만 또렷하네요."],
	 "titles":["빛바랜 사진관","사진 뒷면에"],
	 "scenes":["다은 씨를 따라 문 닫는 사진관에 갔다. 두 손으로 낡은 간판을 받친 주인과 마지막 사진을 남겼다.","사진 뒷면에 다은 씨 글씨가 보인다. “마을에 남길 사진은 많지만 이건 우리 둘만 간직해요.”"],
	 "dates":["다은 씨와 시장 구석의 즉석사진기를 찾았다. 두 번째 사진부터는 둘 다 눈을 감고 웃었다.","다은 씨가 카메라를 내려놓았다. 둘이 보낸 오후는 기억으로만 남겨 두기로 했다."],
	 "vow":"오늘 사진은 첫 장이에요. 빈 앨범을 오래오래 같이 채워요."},
	{"name":"최연우","job":"수의사","age":32,"hobby":"길에서 만난 동물 소리를 모아요.",
	 "likes":["egg","carrot","cook_steamed_egg"],"gifts":["달걀","당근","달걀찜"],
	 "hello":"왕진 다녀오는 길이에요. 잠깐 조용히 있어 볼래요? 처마 밑에서 새가 울어요.",
	 "seasons":["새끼 염소가 기지개를 켜는 소리까지 녹음됐어요.","부채를 부치면 마당 개가 제 무릎에 턱을 올려요.","낙엽 소리에 귀를 쫑긋하는 강아지라니, 참 예쁘죠?","왕진 가방에 핫팩을 넣어 뒀어요. 제 손도 좀 녹이려고요."],
	 "titles":["한밤의 목장","한숨 돌리는 자리"],
	 "scenes":["왕진을 끝낸 연우 씨와 건초 더미에 기댔다. 녹음기에서 잠든 송아지의 고른 숨소리가 흘렀다.","연우 씨가 처음으로 녹음기를 껐다. “지금은 돌보는 일도 쉬고 싶어요.” 말없이 나란히 앉았다."],
	 "dates":["바람에 흔들리는 방울 소리를 들으며 연우 씨와 강둑을 걸었다. 오늘은 왕진 가방도 쉬는 날이다.","연우 씨와 서로의 웃음소리를 녹음했다. 듣다가 더 크게 웃어서 다시 녹음했다."],
	 "vow":"서로의 안부부터 묻는 집을 만들어요. 나도 당신도 푹 쉴 수 있게."},
	{"name":"강솔","job":"숲해설가","age":30,"hobby":"나뭇잎 모양을 종이에 떠요.",
	 "likes":["springbell","shiitake","cook_kotdeung"],"gifts":["냉이","표고버섯","콧등치기국수"],
	 "hello":"잎사귀 하나로 나무를 맞혀 볼래요? 틀려도 돼요. 저도 아직 헷갈리는걸요.",
	 "seasons":["봄나물을 조금 남겨 둬야 다음 봄에도 만날 수 있어요.","숲의 짙은 그늘엔 한낮에도 이슬이 남아요.","먼저 떨어진 잎 한 장이면 멋진 책갈피가 돼요.","잎이 다 진 나무는 겨울눈을 보고 이름을 맞혀요."],
	 "titles":["솔잎 사이","한 쌍의 책갈피"],
	 "scenes":["솔 씨가 주운 잎을 종이 밑에 넣고 색연필로 문질렀다. 보이지 않던 작은 잎맥까지 드러났다.","첫 산책 때 뜬 잎 무늬가 책갈피 두 장이 되어 돌아왔다. 솔 씨가 한 장을 내 수첩에 끼워 줬다."],
	 "dates":["솔 씨와 솔숲길을 맨 끝까지 걸었다. 길이 끝난 자리에서 둘이 좋아하는 나무를 하나씩 골랐다.","숲 입구에서 솔 씨와 하늘을 올려다봤다. 나뭇가지 틈새로 구름 한 조각이 지나갔다."],
	 "vow":"계절마다 같은 길을 걸어요. 그때마다 새로 보이는 걸 서로 알려 줘요."},
	{"name":"문하진","job":"제빵사","age":28,"hobby":"못난이 채소로 새 빵을 구워요.",
	 "likes":["milk","egg","cook_potato_pancake"],"gifts":["우유","달걀","감자전"],
	 "hello":"새벽부터 반죽을 했더니 소매까지 밀가루투성이네요. 빵 냄새가 여기까지 나죠?",
	 "seasons":["쑥을 한 줌 넣었더니 반죽이 연둣빛으로 물들었어요.","옥수수 알갱이가 톡톡 터지는 빵을 구웠어요.","알이 작은 밤일수록 껍질 벗기다 먼저 먹게 되네요.","빵 굽는 화덕 앞이 마을 고양이들 사랑방이 됐어요."],
	 "titles":["못난이 감자","반쪽짜리 빵"],
	 "scenes":["하진 씨가 굽은 감자를 작게 잘라 반죽에 넣었다. 모양도 크기도 제각각인 빵이 나왔다.","하진 씨가 첫 빵을 둘로 갈랐다. “제일 맛있는 조각을 남겨 두고 싶은 사람이 생겼어요.”"],
	 "dates":["하진 씨와 장터를 한 바퀴 돌며 다음 빵에 넣을 재료를 골랐다. 끝내 같은 바구니를 가리켰다.","하진 씨가 구운 작은 빵을 나눠 먹었다. 입가의 빵가루를 털어 주다 둘이 웃었다."],
	 "vow":"아침마다 빵 굽는 냄새로 깨워 줄게요. 반죽이 늦는 날엔 우리도 늦잠 자요."},
]
const CHILD_NAMES := ["하늘","해봄","나래","온유","마루","바다","누리","이든"]
const MAX_DAY := 4_000_000
const CONFESSION := 40
const ENGAGEMENT := 80
const STORY_NEED := [20,60]
const MIN_DATES := 3
const COURTSHIP := 56
const FIRST_CHILD := 28
const SIBLING_GAP := 84
# Older diaries legitimately contain early engagements and siblings.
# Enforce the longer pace only when initiating a new action.
const LEGACY_COURTSHIP := 14
const LEGACY_FIRST_CHILD := 14
const LEGACY_SIBLING_GAP := 28
const TODDLER := 14
const OLDER := 28
const TEEN := 112
const APPRENTICE := 224
const Party = preload("res://scripts/family_party.gd")
const Dol = preload("res://scripts/doljabi.gd")
const ADULT := Party.ADULT
const HOME_LINES := [
	["아이들이 그린 마을 지도에 우리 밭이 제일 크게 나왔어요.", "빈 공책 한 권을 찾아냈어요. 올해 첫 꽃이 핀 날부터 적어 봐요."],
	["오늘은 손인형 토끼가 제 목소리로 재채기를 했어요. 다들 한참 웃었죠.", "작아진 양말 한 짝만 줘 봐요. 토끼한테 친구를 만들어 주게요."],
	["면사무소 옛 사진첩에서 우리 집을 찾았어요. 저 감나무가 내 키만 했네요.", "다음 장날엔 같은 골목을 다시 찍어 봐요. 달라진 간판을 찾아보게요."],
	["첫 왕진을 갔던 집 송아지가 벌써 어미 소가 됐대요.", "오늘은 녹음기에 우리 집 소리를 담아 볼래요. 마룻장 삐걱대는 소리까지요."],
	["숲길에서 주운 잎을 창가에 붙였어요. 햇살이 비치면 잎맥이 환해져요.", "산새가 딱 두 번 울면 한번 따라 해 봐요. 가끔 대답도 해 준다니까요."],
	["반죽이 부푸는 동안 둘이 먹을 빵에만 깨를 듬뿍 뿌렸어요.", "내일은 빵 한쪽에 당신 손도장도 찍어 볼까요? 구우면 얼마나 커지나 보게요."]
]
const TABLE_LINES := [
	["달래장을 좀 만들까요? 따뜻한 밥에 참기름 한 방울이면 돼요.", "오늘은 쑥버무리 생각이 나네요. 시루에서 김이 오르면 봄 같잖아요."],
	["오이냉국에 얼음 띄우는 소리만 들어도 시원해요.", "옥수수 삶는 냄새가 골목 가득해요. 우리도 한 솥 찔까요?"],
	["가을무 끝을 한 조각 잘랐는데 배처럼 달아요. 저녁은 무밥 어때요?", "묵은 쌀은 잠깐 두고 오늘은 햅쌀로 밥을 지어 봐요."],
	["아랫목에 고구마를 뒀어요. 식기 전에 반씩 나눠 먹어요.", "뜨끈한 감자옹심이 한 그릇이면 손끝까지 녹겠어요."]
]
var partner := -1
var spouse := -1
var dating_day := 0
var proposal_day := 0
var married_day := 0
var proposed: int:
	get: return partner if partner >= 0 and proposal_day > 0 else -1
var children: Array[Dictionary] = []
var help_day := 0
var help_kind := ""
var _current_dates := 0
var _parted := 0
var _bonds: Array[Dictionary] = []

func _init() -> void:
	for i in PEOPLE.size():
		_bonds.append({"talks":0,"gifts":0,"dates":0,"talk":0,"gift":0,"date":0,"stories":0})

func empty() -> bool:
	for row in _bonds:
		if row.talks > 0 or row.gifts > 0: return false
	return true

static func _valid(i: int) -> bool:
	return i >= 0 and i < PEOPLE.size()

static func _points(row: Dictionary) -> int:
	return mini(100, row.talks*2 + row.gifts*3 + row.dates*4 + PathBook.total(row.get("journal",[])))

func points(i: int) -> int:
	return _points(_bonds[i]) if _valid(i) else 0

func stories(i: int) -> int:
	return _bonds[i].stories if _valid(i) else 0

func dates(i: int) -> int:
	return _current_dates if _valid(i) and i in [partner,spouse] else 0

func stage(i: int) -> String:
	if not _valid(i): return ""
	if spouse == i: return "부부"
	if proposed == i: return "약혼"
	if partner == i: return "연인"
	if points(i) >= 40: return "단짝"
	if points(i) >= 20: return "벗"
	return "이웃"

func story_title(i: int) -> String:
	if not _valid(i): return ""
	return PEOPLE[i].titles[stories(i)] if stories(i)<2 else "추억 두 편"

func story_text(i: int, n: int) -> String:
	return PEOPLE[i].scenes[n] if n>=0 and n<stories(i) else ""

func child_stage(farm, index: int) -> String:
	if farm==null or index<0 or index>=children.size(): return ""
	var age:int = farm.day - children[index].born
	if age>=ADULT: return "성인"
	if age>=APPRENTICE: return "견습생"
	if age>=TEEN: return "청소년"
	return "어린이" if age>=OLDER else "유아" if age>=TODDLER else "아기"

func helper_indices(farm) -> Array[int]:
	var available:Array[int]=[]
	for j in children.size():
		if farm.day-children[j].born<OLDER: continue
		if farm.party.busy(farm,j): continue
		available.append(j)
	return available

func helpers(farm) -> int:
	return helper_indices(farm).size()

func _dry(farm) -> Array[int]:
	var plots:Array[int]=[]
	for n in farm.PLOT_COUNT:
		if farm.crop_states[n]==farm.CropState.PLANTED or farm.crop_needs_care(n): plots.append(n)
	return plots

func _help_reason(farm,kind:String) -> String:
	if kind not in ["water","rest","forage"]: return "함께 할 일을 골라 주세요."
	if farm.day<=help_day: return "오늘 함께한 일은 여기까지예요."
	if kind=="water" and _dry(farm).is_empty(): return "물이 필요한 밭이 없어요."
	if kind=="rest" and farm.vitals.stamina>=farm.vitals.max_stamina and farm.vitals.mana>=farm.vitals.max_mana:
		if farm.vitals.health>=farm.vitals.max_health or Dol.total(self,helper_indices(farm),"bow",farm.day)==0:
			return "기력과 마나가 가득해요."
	if kind=="forage":
		var item:String=farm.hillside_id()
		if farm.item_count(item)>=farm.MAX_ITEM_COUNT or (farm.item_count(item)==0 and farm._inventory.size()>=farm.MAX_ITEM_TYPES):
			return "가방에 빈자리를 만들어 주세요."
	return ""

func reason(farm, i:int, action:String, arg:String="") -> String:
	if not _valid(i) or farm==null or farm.day<1 or farm.day>MAX_DAY: return "마을에서 만나 인사해요."
	var today:int=farm.day
	var bond:Dictionary=_bonds[i]
	match action:
		"talk":
			if today<=bond.talk: return "오늘은 이미 안부를 나눴어요."
		"shared":
			if arg not in ["0","1"]: return "함께할 일을 골라 주세요."
			return PathBook.reason(farm,bond,i,int(arg),points(i))
		"gift":
			if bond.has("journal") and today<=bond.journal[-1][0]: return "오늘은 함께한 시간으로 충분해요. 선물은 내일 건네요."
			if today<=bond.gift: return "선물은 하루에 하나면 충분해요."
			if points(i)==100: return "마음만으로도 충분해요."
			var slot:int=PEOPLE[i].likes.find(arg)
			if slot<0: return "좋아하는 선물을 골라 주세요."
			if farm.item_count(arg)<1: return "%s 1개가 필요해요."%PEOPLE[i].gifts[slot]
		"story":
			if bond.stories>=2: return "두 가지 추억을 모두 간직하고 있어요."
			if points(i)<STORY_NEED[bond.stories]: return "호감도 %d부터 들을 수 있어요."%STORY_NEED[bond.stories]
		"confess":
			if spouse!=-1 or partner!=-1: return "이미 맺은 인연이 있어요."
			if today<=_parted: return "오늘은 마음을 추스를게요."
			if points(i)<CONFESSION: return "호감도 %d가 필요해요."%CONFESSION
			if bond.stories<1: return "첫 번째 추억을 함께 만들어요."
			if bond.talks<5: return "서로 안부를 나눈 날이 5일은 돼야 해요."
		"date":
			if i not in [partner,spouse]: return "마음을 고백한 뒤에 함께 걸어요."
			if today<=dating_day: return "첫 데이트는 내일부터예요."
			if today<=bond.date: return "오늘은 이미 나들이를 다녀왔어요."
		"propose":
			if partner!=i or proposed!=-1: return "연인에게 한 번만 청혼할 수 있어요."
			if points(i)<ENGAGEMENT: return "호감도 %d가 필요해요."%ENGAGEMENT
			if bond.stories<2: return "두 번째 추억도 함께 만들어요."
			if dates(i)<MIN_DATES: return "데이트를 %d번 더 해요."%(MIN_DATES-dates(i))
			if today<dating_day+COURTSHIP: return "교제 %d일 뒤 청혼할 수 있어요. %d일 남았어요."%[COURTSHIP,dating_day+COURTSHIP-today]
		"wedding":
			if proposed!=i: return "먼저 청혼해 주세요."
			if today<=proposal_day: return "혼례는 내일부터 올릴 수 있어요."
		"part":
			if partner!=i: return "결혼 전 연인만 관계를 정리할 수 있어요."
		"welcome","help_farm":
			if spouse!=i: return "결혼 후 가족과 함께해요."
			if action=="help_farm": return _help_reason(farm,arg)
			if children.size()>=2: return "우리 집에 아이가 둘 있어요."
			var from_day:int=married_day+FIRST_CHILD if children.is_empty() else children[0].born+SIBLING_GAP
			if today<from_day:
				var rule := "혼례 %d일 뒤부터 첫째"%FIRST_CHILD if children.is_empty() else "첫째를 맞고 %d일 뒤부터 둘째"%SIBLING_GAP
				return "%s를 맞아요. %d일 남았어요."%[rule,from_day-today]
			if arg not in CHILD_NAMES: return "아이 이름을 골라 주세요."
			if not children.is_empty() and children[0].name==arg: return "첫째와 다른 이름을 골라 주세요."
		_: return "할 일을 다시 골라 주세요."
	return ""

func talk(farm,i:int) -> String:
	var no:=reason(farm,i,"talk")
	if no!="": return no
	var row:Dictionary=_bonds[i]
	row.talk=farm.day
	row.talks+=1
	if row.talks==1: return PEOPLE[i].hello
	var callback:=PathBook.echo_line(i,row.get("journal",[]),farm.day,farm.DAYS_PER_YEAR)
	if callback!="" and spouse!=i: return callback
	if spouse==i:
		if (farm.day-married_day)%farm.DAYS_PER_YEAR==0 and farm.day>married_day:
			for kid in children:
				if farm.day>kid.born and (farm.day-kid.born)%farm.DAYS_PER_YEAR==0:
					return "오늘은 우리 결혼기념일이자 %s 생일이에요. 가족사진을 찍을까요?"%kid.name
			return "오늘이 우리 결혼기념일이에요. 처음 손잡고 걸었던 그 길로 가 봐요."
		for kid in children:
			var age:int=farm.day-kid.born
			if age==ADULT and farm.frontier:
				return "오늘 %s 생일이에요. 어른이 됐어요. 농장에서 F4를 열고 함께 산에 가자고 해 봐요."%kid.name
			if age==APPRENTICE: return "오늘 %s 생일이에요. 올해부터 농장에서 일을 배우겠대요. 자기 장갑도 마련했어요."%kid.name
			if age==TEEN: return "오늘 %s 생일이에요. 학교에서 산길 지도를 그렸대요. 물길부터 표시했네요."%kid.name
			if age>0 and age%farm.DAYS_PER_YEAR==0:
				return "오늘은 %s 생일이에요. 작년 키를 표시한 문설주에 금을 하나 더 그어 볼까요?"%kid.name
			if age==TODDLER:
				return "%s, 첫걸음을 뗐어요! 둘이서 손을 잡아 주고 마당을 한 바퀴 돌아요."%kid.name
			if age==OLDER:
				return "%s, 이제 혼자 물뿌리개를 들겠대요. 함께 물 줄 때 한 줄을 맡겨 볼까요?"%kid.name
		if callback!="": return callback
		# Rotate daily details by conversation count, even on a weekly visit.
		# Only calendar milestones above interrupt the rotation.
		var week: int = row.talks / 7
		var topic: int = row.talks % 7
		var season: int = farm._season_index()
		if not children.is_empty() and topic==0:
			var kid := week % children.size()
			match child_stage(farm,kid):
				"아기": return "아기가 당신 발소리만 들리면 눈을 반짝여요. 같이 자장가를 불러 줄까요?"
				"유아": return "작은 장화를 샀어요. 두 발로 뒤뚱뒤뚱 걸어서 마당을 한 바퀴 돌았대요."
				"청소년": return "%s, 하교하는 길에 주운 도토리를 화분에 심었대요."%children[kid].name
				"견습생": return "%s, 발자국만 보고도 어떤 짐승인지 알아맞히던걸요."%children[kid].name
				"성인": return "%s, 우리 산길에 이정표를 세우고 싶대요. 좋은 생각이죠?"%children[kid].name
				"어린이":
					var note: String = ["밭에 꽂을 이름표를 쓰고 있네요.", "키만 한 빗자루로 마당을 쓸었대요.", "동글동글한 돌로 우리 집 모양을 만들었어요."][week%3]
					return "%s 좀 봐요. %s" % [children[kid].name, note]
		match topic:
			1: return PEOPLE[i].seasons[season]
			2: return HOME_LINES[i][week%2]
			3:
				match farm.weather_name():
					"Rain": return "빗소리가 제법 굵어졌어요. 장독 뚜껑을 같이 살펴볼까요?"
					"Snow": return "눈 덮인 마당에 작은 발자국이 있어요. 밤새 누가 다녀갔을까요?"
					"Wind": return "바람에 처마 밑 풍경이 울어요. 창을 조금만 열어 둘게요."
					_: return "해가 잘 드는 자리에 방석을 내다 놨어요. 잠깐만 앉았다 가요."
			4: return TABLE_LINES[season][week%2]
			5:
				if farm.companion.kind=="cat":
					return ["토요일엔 고양이랑 산책해요. 풀숲에 숨은 것도 곧잘 찾더라고요.", "고양이가 바구니를 차지하고 깜빡 잠들었네요. 발끝이 꼬물거려요."][week%2]
				if farm.companion.kind=="dog":
					return ["진돗개가 새벽부터 울타리를 돌고 왔어요. 코끝에 흙 좀 봐요.", "진돗개한테 내 장갑 한 짝을 맡겼더니 신발 옆에 가지런히 뒀네요."][week%2]
				return "오래간만에 둘이서 논둑을 한 바퀴 돌아볼까요?"
			6:
				if week%4==0: return PEOPLE[i].vow
				return ["장날에 살 걸 종이에 적어 뒀어요. 더 필요한 건 없어요?", "다음에 읍내 나가면 가족사진을 한 장 뽑아 와요.", "오늘은 제가 설거지할게요. 당신은 따뜻한 차 한 잔 어때요?"][week%4-1]
		return "장독대 옆에 풀 한 포기를 남겨 뒀어요. 무슨 꽃이 필지 궁금해서요."
	if row.talks%2==0: return PEOPLE[i].seasons[farm._season_index()]
	if proposed==i: return "우리 혼례 날은 둘이 골라요. 손잡고 마주 서면 그걸로 충분해요."
	if farm.weather_name()=="Snow": return "눈 쌓인 비탈이 미끄러워요. 큰길까지 같이 걸을까요?"
	if farm.weather_name()=="Rain": return "소나기가 그칠 때까지 여기 있어요. 처마에 빗방울 떨어지는 소리가 좋아요."
	if partner==i: return "저녁엔 시간이 좀 나요? 둘이서만 걷고 싶어요."
	return "오늘은 밭에서 어떤 하루를 보내셨어요? 잠깐 앉아서 얘기해요." if farm.minute_of_day>=960 else "마을에 익숙해졌나요? 다음엔 제가 좋아하는 곳도 보여 드릴게요."

func journal(i:int) -> Array:
	return _bonds[i].get("journal",[]).duplicate(true) if _valid(i) else []

func share(farm,i:int,pick:int) -> String:
	var no:=reason(farm,i,"shared",str(pick))
	if no!="": return no
	var row:Dictionary=_bonds[i]
	var pages:Array=row.get("journal",[])
	var activity:=PathBook.offer(farm,i,pages.size(),pick)
	if activity.item!="" and not farm.remove_item(activity.item,1): return "가방을 다시 확인해 주세요."
	pages.append([farm.day,pick])
	row.journal=pages
	farm.tick(float(activity.time)/farm.GAME_MINUTES_PER_SECOND)
	return activity.text

func gift(farm,i:int,item_id:String) -> String:
	var no:=reason(farm,i,"gift",item_id)
	if no!="": return no
	if not farm.remove_item(item_id,1): return "가방을 확인해 주세요."
	var row:Dictionary=_bonds[i]
	row.gift=farm.day
	row.gifts+=1
	var slot:int=PEOPLE[i].likes.find(item_id)
	var label:String=PEOPLE[i].gifts[slot]
	if slot==2: return "%s! 제가 좋아하는 음식을 기억해 주셨네요. 같이 먹어요."%label
	return "%s! 잘 먹을게요. 제 생각도 해 주셔서 고마워요."%label

func story(farm,i:int) -> String:
	var no:=reason(farm,i,"story")
	if no!="": return no
	_bonds[i].stories+=1
	return story_text(i,stories(i)-1)

func confess(farm,i:int) -> String:
	var no:=reason(farm,i,"confess")
	if no!="": return no
	partner=i
	dating_day=farm.day
	return "나도 같은 마음이에요. 내일은 우리, 연인으로 만나 걸을까요?"

func date(farm,i:int) -> String:
	var no:=reason(farm,i,"date")
	if no!="": return no
	var row:Dictionary=_bonds[i]
	row.date=farm.day
	row.dates+=1
	_current_dates+=1
	if _current_dates%3==0:
		match farm.weather_name():
			"Rain": return "한 우산을 쓰고 집까지 걸었다. 나란히 젖은 한쪽 어깨를 보며 웃었다."
			"Snow": return "하얀 둔덕에 둘이 작은 눈사람을 만들었다. 커플 목도리를 반씩 둘러 줬다."
		return ["두 사람 어깨에 산벚꽃이 내려앉았다. 꽃잎을 털어 주다가 손이 닿았다.",
			"계곡에 발을 담그고 참외 한 알을 갈라 먹었다. 해가 기울도록 이야기가 끝나지 않았다.",
			"붉게 물든 산 아래서 서로 닮은 단풍잎 두 장을 고르고 수첩에 끼워 뒀다.",
			"종이봉투에 든 군고구마를 나눠 먹었다. 시린 손끝도 마음도 따뜻해졌다."][farm._season_index()]
	return PEOPLE[i].dates[(_current_dates-1)%2]

func propose(farm,i:int) -> String:
	var no:=reason(farm,i,"propose")
	if no!="": return no
	proposal_day=farm.day
	return "좋아요. 날이 밝으면 함께 혼례를 준비해요. 내일도, 그다음 날도 함께하고 싶어요."

func part(farm,i:int) -> String:
	var no:=reason(farm,i,"part")
	if no!="": return no
	partner=-1
	proposal_day=0
	dating_day=0
	_current_dates=0
	_parted=farm.day
	return "함께한 시간은 소중히 간직할게요. 다시 이웃으로 만나요."

func wedding(farm,i:int) -> String:
	var no:=reason(farm,i,"wedding")
	if no!="": return no
	spouse=i
	partner=-1
	married_day=farm.day
	return PEOPLE[i].vow

func welcome(farm,child_name:String) -> String:
	var no:=reason(farm,spouse,"welcome",child_name)
	if no!="": return no
	children.append({"name":child_name,"born":farm.day})
	return "둘이 정한 이름을 불렀다. %s, 우리 집에 와 줘서 고마워. 작은 손이 내 손가락을 꼭 쥐었다."%child_name

func cat_forages(farm) -> bool:
	return farm.companion.kind=="cat" and farm.day%7==6 and farm.item_count(farm.hillside_id())<=farm.MAX_ITEM_COUNT-2

func help_farm(farm,kind:String) -> String:
	var no:=reason(farm,spouse,"help_farm",kind)
	if no!="": return no
	var able:=helper_indices(farm)
	var count:=able.size()
	var result:=""
	match kind:
		"water":
			var plots:=_dry(farm)
			var n:=mini(plots.size(),3+count+Dol.total(self,able,"rice",farm.day))
			for j in n:
				var plot:int=plots[j]
				if farm.crop_states[plot]==farm.CropState.PLANTED: farm._initial_water(plot)
				else: farm.crop_care.water(plot,farm.day)
			var helper_line:="둘이 물동이를 나눠 들었다."
			if count==1: helper_line="%s, 물뿌리개를 들고 나란히!"%children[able[0]].name
			if count==2: helper_line="%s, %s 둘이 물뿌리개를 들고 따라왔다."%[children[0].name,children[1].name]
			result="%s 밭 %d칸에 물을 주었다."%[helper_line,n]
		"rest":
			var before_stamina:int=farm.vitals.stamina
			var before_mana:int=farm.vitals.mana
			var before_health:int=farm.vitals.health
			farm.vitals.recover(15+5*count+8*Dol.total(self,able,"thread",farm.day),
				4*Dol.total(self,able,"bow",farm.day),5+5*Dol.total(self,able,"thread",farm.day,APPRENTICE))
			var scene:="둘이 마루에 앉아 쉬었다."
			if count>0: scene="%s 덕분에 마루에 방석을 깔고 앉았다."%children[able[0]].name if count==1 else "온 가족이 마루에 모여 부채질을 했다."
			elif not children.is_empty() and child_stage(farm,children.size()-1) in ["아기","유아"]: scene="마루에 누워 막내의 옹알이를 들었다."
			result="%s 기력 +%d · 마나 +%d"%[scene,farm.vitals.stamina-before_stamina,farm.vitals.mana-before_mana]
			if farm.vitals.health>before_health:result+=" · 체력 +%d"%(farm.vitals.health-before_health)
		"forage":
			var item:String=farm.hillside_id()
			var bonus:=cat_forages(farm)
			var extra:=Dol.total(self,able,"book",farm.day)+Dol.total(self,able,"book",farm.day,APPRENTICE)
			var amount:=mini(1+int(bonus)+extra,farm.MAX_ITEM_COUNT-farm.item_count(item))
			if not farm.add_item(item,amount): return "가방에 빈자리를 만들어 주세요."
			var scene:="둘이 농장 둘레를 천천히 걸었다."
			if count>0: scene="%s 손에 들린 바구니에 나물을 담았다."%children[able[0]].name if count==1 else "온 가족이 농장 둘레에서 바구니를 함께 들었다."
			if bonus:scene+=" 고양이가 풀숲에서 하나 더 찾아냈다!"
			if amount>1+int(bonus):scene+=" 도감에서 본 나물도 찾았다."
			result="%s %s +%d"%[scene,farm.HILLSIDE_NAMES[item],amount]
	help_day=farm.day
	help_kind=kind
	if farm.frontier and count>0:
		var mask:=0
		for j in able: mask|=1<<j
		farm.household.manual(farm,mask)
	return result

func snapshot() -> Dictionary:
	return {"bonds":_bonds.duplicate(true),"partner":partner,"spouse":spouse,
		"dating_day":dating_day,"proposal_day":proposal_day,"married_day":married_day,
		"dates":_current_dates,"parted":_parted,"children":children.duplicate(true),"help_day":help_day,"help_kind":help_kind}

static func _whole(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=low and value<=high and float(value)==floorf(float(value))

static func _read_bond(raw:Variant, day:int) -> Dictionary:
	if not raw is Dictionary or raw.size()!=7+int(raw.has("journal")): return {}
	var row:Dictionary={}
	for key in ["talk","gift","date"]:
		if not _whole(raw.get(key),0,day) or not _whole(raw.get(key+"s"),0,int(raw[key])): return {}
		row[key]=int(raw[key])
		row[key+"s"]=int(raw[key+"s"])
		if (row[key]==0)!=(row[key+"s"]==0): return {}
	if not _whole(raw.get("stories"),0,2): return {}
	row.stories=int(raw.stories)
	if raw.has("journal"):
		row.journal=PathBook.load_entries(raw.journal,day,row)
		if row.journal.is_empty(): return {}
	if row.stories>0 and _points(row)<STORY_NEED[row.stories-1]: return {}
	# A first relationship requires at least eight distinct days and 5 chats.
	if row.dates>0 and (row.talks<5 or row.stories<1 or row.talks*2+row.gifts*3+PathBook.total(row.get("journal",[]))<CONFESSION or row.date<8+row.dates):
		return {}
	return row

func restore(data:Variant,day:int) -> bool:
	if day<1 or day>MAX_DAY or not data is Dictionary or data.size()!=11: return false
	if not data.get("help_kind") is String or data.help_kind not in ["","water","rest","forage","chores"]: return false
	if (data.help_kind=="")!=(data.get("help_day")==0): return false
	if not data.get("bonds") is Array or data.bonds.size()!=PEOPLE.size(): return false
	if not data.get("children") is Array or data.children.size()>2: return false
	var rows:Array[Dictionary]=[]
	for raw in data.bonds:
		var row:=_read_bond(raw,day)
		if row.is_empty(): return false
		rows.append(row)
	for key in ["partner","spouse"]:
		if not _whole(data.get(key),-1,PEOPLE.size()-1): return false
	for key in ["dating_day","proposal_day","married_day","parted","dates","help_day"]:
		if not _whole(data.get(key),0,day): return false
	var love:=int(data.partner)
	var married:=int(data.spouse)
	if love!=-1 and married!=-1: return false
	var i:=maxi(love,married)
	if (i!=-1)!=(data.dating_day>0) or (married!=-1)!=(data.married_day>0): return false
	if data.parted>0 and data.parted<8: return false
	if data.parted>0 and not rows.any(func(row):return row.stories>0 and row.talks>=5 and _points(row)>=CONFESSION): return false
	for j in rows.size():
		if j!=i and rows[j].date>data.parted: return false
	if i==-1:
		if data.dates!=0 or data.proposal_day!=0: return false
	else:
		var bond:Dictionary=rows[i]
		if data.dating_day<8 or data.dating_day<=data.parted or bond.talks<5 or bond.stories<1 or _points(bond)<CONFESSION: return false
		if data.dates>bond.dates or data.dates>day-data.dating_day: return false
		if data.dates==0 and bond.date>data.parted: return false
		if data.dates>0 and bond.date<data.dating_day+data.dates: return false
		if bond.dates>data.dates and data.parted==0: return false
		if data.proposal_day!=0:
			if data.proposal_day<data.dating_day+LEGACY_COURTSHIP or _points(bond)<ENGAGEMENT or bond.stories!=2 or data.dates<MIN_DATES: return false
			if data.dates==MIN_DATES and bond.date>data.proposal_day: return false
	if married==-1:
		if data.help_day!=0 or not data.children.is_empty(): return false
	elif data.proposal_day==0 or data.married_day<=data.proposal_day or (data.help_day!=0 and data.help_day<data.married_day):
		return false
	var kids:Array[Dictionary]=[]
	var earliest:=int(data.married_day)+LEGACY_FIRST_CHILD
	for kid in data.children:
		if not kid is Dictionary or kid.size()!=2+2*int(kid.has("dol")) or not kid.get("name") is String or kid.name not in CHILD_NAMES: return false
		if not _whole(kid.get("born"),earliest,day) or (not kids.is_empty() and kid.name==kids[0].name): return false
		var child:={"name":kid.name,"born":int(kid.born)}
		if kid.has("dol"):
			if not kid.dol is String or kid.dol not in Dol.ITEMS: return false
			if not _whole(kid.get("dol_day"),child.born+Dol.FIRST_BIRTHDAY,day): return false
			child.dol=kid.dol
			child.dol_day=int(kid.dol_day)
		kids.append(child)
		earliest=int(kid.born)+LEGACY_SIBLING_GAP
	_bonds=rows
	partner=love
	spouse=married
	dating_day=int(data.dating_day)
	proposal_day=int(data.proposal_day)
	married_day=int(data.married_day)
	_current_dates=int(data.dates)
	_parted=int(data.parted)
	help_day=int(data.help_day)
	help_kind=data.help_kind
	children=kids
	return true
