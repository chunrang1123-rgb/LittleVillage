extends RefCounted
## Read-only pages from a mountain farm. Each date runs from waking to sleep,
## including the hours after midnight. Browsing never advances the simulation.
const Farm = preload("res://scripts/game_state.gd")
const Light = preload("res://scripts/seasonal_light.gd")
const SEASONS := ["봄", "여름", "가을", "겨울"]
const WEEK := 7
const WEEKS_PER_YEAR := 16

# First-year journal, returning farmer's note, and a practical seasonal idea.
# The art keys are atlas coordinates, not items or animals granted to the player.
const PAGES := [
	["문간에 벗어 둔 장화", "이삿짐은 밤에 풀자. 해 들 때 내 밭부터 보고 싶다.", "작년에 얼었던 자리를 안다. 볕 긴 쪽부터 심어야지.", "집 옆 네 칸부터. 첫 당근 하나는 사료 몫으로.", "crops", 3],
	["풀인 줄 알았는데", "풀인 줄 알고 지나쳤다. 손끝에 남은 냄새가 냉이다.", "올해는 고개를 숙이기도 전에 냉이 자리가 보인다.", "서쪽 산나물터에서 냉이 씨앗을 찾아 심어 보자.", "crops", 4],
	["감자 심을 자리", "앞산 그림자가 저기까지 온다. 이제야 볕 길이를 잰다.", "작년 수첩을 펼치니 감자 심을 자리부터 그려 놨다.", "씨앗 상점에서 감자를 사 오면 달걀은 전 부칠 몫.", "crops", 0],
	["그늘 한 평", "혼자 먹는 새참이 길어졌다. 여긴 나무 그늘이 아쉽다.", "올해는 뙤약볕에 쉴 자리부터 골라 두었다.", "남쪽 임업 구역에 묘목을 심어 두면 목재가 생긴다.", "world_objects", 4],
	["옥수수밭 사이로", "강 건너 옥수수 잎이 부딪치는 소리가 소나기 같다.", "건너 밭에 옥수수가 섰다. 나도 심을 때가 됐다.", "찰옥수수는 여름에만 심는다. 우유로 죽도 쑤어 보자.", "crops", 1],
	["장마와 양철 대야", "처마 밑에 대야를 놨다. 빗방울로 집 안이 다 울린다.", "지난 장마에 잠을 설쳤지. 이번엔 대야를 멀찍이 뒀다.", "비 오는 날은 밭에 물이 든다. 오이냉국을 해 먹을까.", "crops", 10],
	["등목 생각", "장화 안까지 땀이 찼다. 물소리만 들어도 등이 서늘하다.", "더위가 오기 전에 낚시터로 난 그늘길부터 살폈다.", "한낮엔 연못으로 가자. 낚싯줄은 해 지기 전에 걷고.", "fishes", 1],
	["반은 남겨 두기", "장터에 다 팔면 저녁에 뭘 먹지. 빈 그릇 보고 웃었다.", "콩을 한꺼번에 팔지 않기로 했다. 내 밥상도 한 자리.", "풋콩 두 개로 풋콩찜을 해 먹고 남으면 주문을 보자.", "crops", 5],
	["고갯길의 흰 꽃", "저만치 누가 소금을 뿌렸나 했다. 다 메밀꽃이다.", "메밀꽃 필 때 이 고개에 오르면 마음부터 환해진다.", "메밀을 심어 달걀과 전을 부치면 가을 새참이 된다.", "crops", 2],
	["잣송이 떨어지는 소리", "발소리를 죽이니 잣나무 위에서도 부스럭거림이 멎는다.", "올해도 잣송이 밑을 지날 땐 걸음이 절로 느려진다.", "맑거나 바람 부는 오전에 북쪽 잣나무 숲을 찾아보자.", "world_objects", 4],
	["내 몫의 단호박", "아랫집 툇마루에 호박이 줄을 섰다. 나도 겨울 몫을 세 본다.", "이맘때면 단호박죽에 띄울 새알심부터 생각난다.", "단호박은 겨울에도 우유와 함께 죽을 쑬 수 있다.", "crops", 6],
	["첫서리 무렵", "양말을 한 겹 더 신었다. 집보다 우사 안이 따뜻하다.", "올해는 찬 기운이 들기 전에 두꺼운 양말을 꺼냈다.", "당근으로 사료를 만들어 두고 겨울배추 씨도 챙겨 두자.", "animals", 0],
	["장화보다 깊은 눈", "뒤돌아보니 내 발자국이 집에서 우사까지 줄을 섰다.", "눈을 밟고 우사로 가는 길은 눈을 감아도 알겠다.", "눈은 비처럼 밭을 적셔 주지 않는다. 물 줄 곳을 보자.", "animals", 0],
	["긴 밤의 부엌", "혼자 먹을 배추를 씻는데 문득 큰 상을 펴고 싶어졌다.", "동지 무렵엔 그릇을 꼭 하나 더 꺼내 놓게 된다.", "겨울배추 한 포기와 달걀 두 알로 국을 끓여 보자.", "crops", 7],
	["손바닥만 한 온기", "손이 곱으면 달걀을 두 손으로 감싸 쥐던 할머니 생각이 난다.", "이젠 닭장 문의 삐걱거리는 소리도 우리 집 소리다.", "닭장과 우사를 돌아 달걀과 우유로 간식을 차려 보자.", "animals", 1],
	["다음 봄의 나에게", "주소를 적다가 처음으로 이 산골을 우리 집이라 불렀다.", "작년 이맘때 그렸던 밭에 올해 심을 것을 다시 적는다.", "감자 씨를 미리 사 둘까. 봄이 오면 집 옆부터 심자.", "world_objects", 0],
]

# Each seven-line stanza follows the farm's deterministic weekly weather.
const DAWN := [
	"이삿짐 위로 산마루가 보인다. 여기가 내 집이다.",
	"빗소리에 깼다. 흙내가 문턱까지 올라왔다.",
	"먼 산 응달엔 아직 눈이 한 줌 남았다.",
	"첫 빨래가 울타리까지 날아갔다.",
	"젖은 장화를 신으니 발끝이 찡하다.",
	"아침 볕에 마루 한 칸이 금세 말랐다.",
	"산바람에 빈 이삿짐 상자가 덜컹거린다.",
	"담 밑 민들레와 눈을 맞췄다.",
	"빗물에 씻긴 돌이 어제보다 까맣다.",
	"산나물 캐는 등이 능선에 점점이 박혔다.",
	"산벚꽃 한 장이 밥상에 내려앉았다.",
	"처마 끝에서 똑똑, 된장독에서 통통.",
	"웅덩이에 비친 산이 뒤집혀 있다.",
	"춘분 바람에 할머니 목소리가 그립다.",
	"건너 밭 감자 골이 어쩜 저리 곧을까.",
	"우산 끝에 밭흙이 한 덩이 따라왔다.",
	"창문을 여니 뻐꾸기 소리가 쏟아진다.",
	"바람 한 번에 송홧가루가 고개를 넘는다.",
	"산허리에 구름이 젖은 수건처럼 걸렸다.",
	"산 아래부터 차례로 안개가 걷힌다.",
	"대문 여는 소리에 제비 한 쌍이 떴다.",
	"솥에서 김이 나는 동안 산빛이 짙어졌다.",
	"새벽비에 잣나무 냄새가 더 진하다.",
	"볕을 따라 밥상을 마당까지 끌어냈다.",
	"새잎이 뒤집힐 때마다 뒷산이 반짝인다.",
	"기왓골에서 가느다란 폭포가 쏟아진다.",
	"개구리 울음이 이제 창 밑까지 왔다.",
	"바람 끝이 미지근하다. 내일이면 여름이다.",
	"여섯 시인데 해가 벌써 담장 위다.",
	"외양간 지붕에 이른 매미가 붙었다.",
	"소나기에 흙먼지가 한꺼번에 가라앉는다.",
	"옥수수 잎이 바람과 한바탕 씨름한다.",
	"산 그늘이 걷히자마자 이마에 땀이 난다.",
	"빗물이 고랑을 찾아 저절로 줄을 선다.",
	"젖은 빨래가 해 뜨기 무섭게 마른다.",
	"장마 전에 이불부터 볕에 널었다.",
	"골짜기 너머로 먹구름이 모여든다.",
	"장맛비에 먼 산이 통째로 사라졌다.",
	"젖은 바람에 빨랫줄이 길게 처졌다.",
	"구름이 걷힌 틈에 신발을 뒤집어 뒀다.",
	"양철 대야가 가득 차서 잠이 깼다.",
	"하지 아침, 골짜기 물소리가 유난히 크다.",
	"여울마다 흰 물거품이 일었다.",
	"참새들이 일찌감치 흙목욕을 한다.",
	"빗줄기 뒤로 뻐꾸기 소리가 또렷하다.",
	"문을 활짝 여니 부채가 필요 없다.",
	"계곡물에 발을 담그고 싶은 아침이다.",
	"비를 맞고 고추밭 흙이 검게 젖었다.",
	"새벽부터 매미 소리로 지붕이 들썩인다.",
	"새벽 이슬이 걷히기 전에 밥을 먹었다.",
	"대서라더니 우물가 돌도 벌써 따뜻하다.",
	"젖은 콩잎에 물방울이 구슬처럼 맺혔다.",
	"한 줄기 바람에 모깃장 자락이 부푼다.",
	"고추 말릴 멍석이 마당마다 펼쳐졌다.",
	"여름비에 골짜기 돌들이 또 자리를 바꿨다.",
	"첫 새벽 찬 기운에 이불을 끌어당겼다.",
	"바람 한 번에 가을이 고개를 넘어왔다.",
	"메밀밭 위로 흰 나비가 가득하다.",
	"처마 밖으로 손을 내밀었다. 비가 차다.",
	"마른 풀에서 고소한 냄새가 올라온다.",
	"처서 아침, 골짜기에 귀뚜라미가 운다.",
	"바람에 억새가 한쪽으로 눕는다.",
	"젖은 솔잎이 장화 밑창에 붙었다.",
	"잣송이 하나가 지붕에 툭 떨어졌다.",
	"먼 봉우리 바위의 금까지 보인다.",
	"가을비에 고갯길이 한 뼘 좁아졌다.",
	"빈 밤송이가 마당을 긁으며 굴러간다.",
	"산새들이 감나무에 모여 회의를 한다.",
	"낙엽을 한 번 쓸면 두 번 날아든다.",
	"추분 비에 마당 가득 도토리가 떨어졌다.",
	"밭둑 위로 고추잠자리가 바람을 탄다.",
	"아랫집 호박에 노란 볕이 들었다.",
	"창호지 너머로 빗소리가 가늘다.",
	"아침마다 건너 산에 붉은 점이 늘어난다.",
	"햇볕에 마르는 무청 냄새가 달다.",
	"산 그림자가 벌써 마당을 반이나 덮었다.",
	"비에 젖은 단풍이 돌담에 달라붙었다.",
	"바람이 매섭다. 밤새 서리가 올까.",
	"첫서리다. 내 장화 자국만 검다.",
	"찬비에 손등부터 시리다.",
	"배추 묶는 짚이 바람에 풀풀 날린다.",
	"굴뚝 연기가 낮게 산허리를 감는다.",
	"콩 타작하는 도리깨 소리가 바람에 실렸다.",
	"비 너머 높은 봉우리에 흰 줄이 생겼다.",
	"첫눈이다. 닭장 지붕부터 하얘졌다.",
	"눈부셔서 두 눈을 다 뜨지 못했다.",
	"눈송이가 소 콧등에 닿자마자 녹는다.",
	"문풍지 우는 소리에 목도리를 찾았다.",
	"아침에 낸 길이 벌써 반이나 묻혔다.",
	"고드름 끝에 앞산이 거꾸로 매달렸다.",
	"눈 내리는 소리가 이렇게 작았구나.",
	"우사 문을 여니 더운 김이 피어오른다.",
	"배추 속처럼 노란 햇살이 방에 들었다.",
	"솥에서 오르는 김과 눈발이 섞인다.",
	"아궁이 앞이 이 집에서 제일 따뜻하다.",
	"눈 쌓인 장독들이 어깨를 맞댔다.",
	"햇살 좋은 자리마다 참새 발자국이다.",
	"동짓날, 눈송이가 새알심처럼 굵다.",
	"처마 아래 눈을 털다 닭과 눈이 마주쳤다.",
	"얼어붙은 여울 한가운데 물길이 열렸다.",
	"눈밭에 낯선 작은 발자국이 한 줄 났다.",
	"골바람을 등지고 두 손에 입김을 불었다.",
	"이른 새벽 눈 무게에 솔가지가 휘었다.",
	"한낮을 기다리기도 전에 처마가 녹는다.",
	"솜이불을 덮은 듯 산골이 고요하다.",
	"눈 속에서 버들강아지가 고개를 내밀었다.",
	"마당 한쪽에 손바닥만 한 흙이 보인다.",
	"봄눈 같은 함박눈이 소리 없이 쌓인다.",
	"바람 끝에 젖은 흙냄새가 묻었다.",
	"눈 아래서 물 흐르는 소리가 들린다.",
	"봄에 신을 장화를 툇마루에 내놓았다.",
	"마지막 눈을 턴다. 내일이면 두 번째 봄이다.",
]

static func morning(state) -> String:
	return dawn_on(state.day)

static func dawn_on(day: int) -> String:
	var date := Light.year_day(day)
	if day > Farm.DAYS_PER_YEAR:
		if date == 1:
			return "작년엔 이삿짐뿐이던 마당에 내 발길이 났다." if day == Farm.DAYS_PER_YEAR + 1 else "봄이 또 찾아왔다. 낯익은 산이 문 앞에 있다."
		if date <= WEEK:
			return ["빗물마다 작년 봄 흙내가 난다.", "묵은 눈이 남는 자리를 이제는 안다.", "빨래를 널기 전에 바람부터 짚었다.", "장화는 미리 처마 밑에 들여뒀다.", "지난봄과 같은 자리에서 볕을 쬐었다.", "비워 둔 문간으로 봄바람이 드나든다."][date - 2]
		if date == Farm.DAYS_PER_YEAR:
			return "한 해를 덮는다. 내일은 또 봄이다."
	return DAWN[date - 1]

static func week_index(day: int) -> int:
	return floori(float(day - 1) / WEEK)

static func page(week: int) -> Dictionary:
	var number := week % WEEKS_PER_YEAR
	var year := floori(float(week) / WEEKS_PER_YEAR) + 1
	var first_day := number % 4 * WEEK + 1
	var entry: Array = PAGES[number]
	var season := floori(float(number) / 4)
	var year_text := "귀농 첫해" if year == 1 else "귀농 %d년째" % year
	return {
		"date":"%s   ·   %s %d~%d일" % [year_text, SEASONS[season], first_day, first_day + 6],
		"title":entry[0], "note":entry[1 if year == 1 else 2], "plan":entry[3],
		"sheet":entry[4], "index":entry[5], "season":season,
	}

# Respect per-head feeding and processing. A player can afford to care for
# one individual even when there is not enough feed for a whole species.
static func _animals(state) -> String:
	var food: int = state.item_count("feed")
	var hungry := false
	var meal := ""
	for target in Farm.Housing.NAMES:
		var group: String = Farm.Housing.group_for(target)
		var house: String = Farm.Housing.SPECS[group].label
		var group_only := group in ["rabbit","pig"]
		var empties := 0
		for member in state.animal_members(target):
			if member.state == Farm.CowState.READY:
				return "%s 앞에서 E. %s 한 번 거둬 오자." % [house, Farm.HOUSING_PRODUCTS[target]]
			if member.state == Farm.CowState.HUNGRY: empties += 1
		if empties==0: continue
		hungry = true
		var cost: int = 1 if target == 7 else Farm.LIVESTOCK[target].feed
		if group_only: cost *= empties
		if food >= cost and meal.is_empty():
			if group_only:
				meal = "%s 앞에서 E. 사료 %d개로 %d마리를 먹이자." % [house,cost,empties]
			else:
				meal = "%s 안에서 %s 한 마리에게 사료 %d개를 주자." % [house, Farm.Housing.NAMES[target], cost]
	if hungry and meal.is_empty() and state.item_count("carrot") > 0:
		return "사료 작업대에서 E. 당근 하나로 사료 %d개를 만들자." % (2 + state.item_count("separator"))
	return meal

static func _plot_count(state) -> int:
	return Farm.LEGACY_PLOT_COUNT + state.fields.beds.size() if state.frontier else Farm.PLOT_COUNT

static func _first_plot(state, status: int) -> int:
	for i in range(_plot_count(state)):
		if state.crop_states[i] == status:
			return i
	return -1

static func _sow(state) -> String:
	var plot := _first_plot(state, Farm.CropState.EMPTY)
	if plot < 0:
		return ""
	var id: String = state.selected_crop
	if not state.can_plant(id) or state.item_count(Farm.CROPS[id].seed) == 0:
		for crop in Farm.CROPS:
			if state.can_plant(crop) and state.item_count(Farm.CROPS[crop].seed) > 0:
				return "씨앗 탭에서 갖고 있는 %s 씨앗을 골라 심자." % Farm.CROPS[crop].label
		return ""
	if not state.tilled[plot]:
		return "%d번 밭을 E로 갈고 %s 씨앗을 심어 보자." % [plot + 1, Farm.CROPS[id].label]
	var first := "%d번 밭에 E로 %s 씨앗을 심자." % [plot + 1, Farm.CROPS[id].label]
	if state.weather_name() == "Rain":
		return first + " 물은 비가 준다."
	if state.item_count("irrigator") > 0:
		return first + " 물길이 있으니 됐다."
	return first + " 다시 E로 물 주기."

static func chore(state) -> String:
	if state.minute_of_day < Farm.WAKE_MINUTE or state.minute_of_day >= 1380:
		return "어느새 이 시간이다. 집 앞에서 E로 잠을 청하자."
	if state.vitals.stamina < 8:
		return "보관함에 보리주먹밥이 있다. 하나 먹고 쉬자." if state.item_count("rice_ball") > 0 else "잠깐 멈춰 C로 쉬자. 집 앞까지 가면 더 좋겠다."
	var letter: Dictionary = state.letter.details(state)
	if not letter.is_empty() and not letter.claimed:
		return "할머니가 보내신 %s. 오늘 안에 T로 전화하자." % letter.label
	var ripe := _first_plot(state, Farm.CropState.RIPE)
	if ripe >= 0:
		var crop: String = Farm.CROPS[state.crop_ids[ripe]].label
		return "%d번 밭의 %s, E로 수확할 때다." % [ripe + 1, crop]
	for i in range(_plot_count(state)):
		if state.crop_states[i] == Farm.CropState.PLANTED or state.crop_needs_care(i):
			if state.frontier and state.fields.water == 0:
				return "우물이나 연못에서 E로 물을 떠서 %d번 밭에 주자." % (i + 1)
			return "%d번 밭 %s에 E로 물을 주고 나가자." % [i + 1, Farm.CROPS[state.crop_ids[i]].label]
	var ranch := _animals(state)
	if not ranch.is_empty():
		return ranch
	for i in range(state.seasonal_orders().size()):
		if state.seasonal_order_available(i):
			return "주문 탭에서 ‘%s’에 낼 몫을 보내자." % state.seasonal_orders()[i].title
	for dish in Farm.Kitchen.recipe_ids(state.day):
		if state.can_cook_meal(dish):
			return "집 앞에서 수첩의 요리 탭을 열자. %s 어때?" % Farm.Kitchen.RECIPES[dish].label
	if state.squirrel.eligible(state):
		return "정오 전에 북쪽 잣나무 숲에 가서 Q로 다람쥐를 불러 보자."
	var seed := _sow(state)
	if not seed.is_empty():
		return seed
	if state.forage_available(2):
		return "북쪽 잣나무 숲에서 E로 산더덕 씨앗을 찾아보자."
	if state.forage_available(0) or state.forage_available(1):
		return "서쪽 산나물터에 가서 E로 냉이 씨앗을 모으자."
	if _first_plot(state, Farm.CropState.EMPTY) >= 0 and (state.weather_name() == "Clear" or state.season_name() == "Winter"):
		var seasonal: String = ["potato", "corn", "ember_pumpkin", "frostleaf"][Farm.SEASONS.find(state.season_name())]
		if state.coins >= Farm.CROPS[seasonal].seed_price:
			return "씨앗 상점에 들러 %s 씨앗을 한 봉지 사 올까." % Farm.CROPS[seasonal].label
	if state.tree_states.has(Farm.TreeState.MATURE):
		return "남쪽 임업 구역에 다 자란 나무가 있다. E로 목재를 얻자."
	if state.item_count("sapling") > 0 and state.tree_states.has(Farm.TreeState.EMPTY):
		return "남쪽 임업 구역 빈자리에 E로 묘목 한 그루를 심자."
	if state.fishing.remaining(state.day) > 0:
		return "G 지도로 낚시터를 찾아가자. 오늘은 %d번 더 던질 수 있다." % state.fishing.remaining(state.day)
	return "여기까지 해도 좋겠다. 집 앞에서 E로 푹 자자."
