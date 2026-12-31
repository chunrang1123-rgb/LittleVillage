extends RefCounted
## A meal is served at the counter. It never occupies a bag slot and does
## not unlock recipes or first-taste bonuses reserved for home cooking.
const Kitchen=preload("res://scripts/seasonal_kitchen.gd")
const CAFE:=5
const CAFE_PAID:=8
const PLACES := [
	{
		"title":"솔내치킨","host":"도윤","start":660,"end":1380,"hours":"11:00–23:00",
		"greeting":"갓 튀겨야 맛있죠.\n무도 곁들여 드릴게요.",
		"wet":"비 그칠 때까지 앉아요.\n닭은 따끈할 때 드시고요.",
		"menu":[
			{"name":"옛날통닭 반 마리","price":220,"gain":Vector3i(48,8,4),"icon":"chicken"},
			{"name":"찰옥수수 닭강정","price":150,"gain":Vector3i(28,3,10),"icon":"glazed"},
			{"name":"통감자튀김","price":80,"gain":Vector3i(21,2,0),"icon":"fries"}
		]
	},
	{
		"title":"달빛호프","host":"은정","start":960,"end":1440,"hours":"16:00–24:00",
		"greeting":"창가가 비어 있어요.\n저녁 노을이 잘 보이죠.",
		"wet":"조금 더 쉬었다 가요.\n외투는 여기 걸어 두고요.",
		"menu":[
			{"name":"들기름 두부김치","price":170,"gain":Vector3i(28,12,6),"icon":"tofu"},
			{"name":"강판 감자전","price":110,"gain":Vector3i(25,5,3),"icon":"pancake"},
			{"name":"살얼음 식혜","price":60,"gain":Vector3i(9,0,13),"icon":"sikhye"}
		]
	},
	{
		"title":"개울포차","host":"복순","start":900,"end":1440,"hours":"15:00–24:00",
		"greeting":"국물은 더 줄 테니\n한 그릇 하고 가.",
		"wet":"천막 안쪽으로 들어와.\n따순 국물부터 마시고.",
		"menu":[
			{"name":"가래떡 떡볶이","price":110,"gain":Vector3i(24,2,6),"icon":"tteok"},
			{"name":"꼬치어묵","price":60,"gain":Vector3i(10,5,3),"icon":"skewers"},
			{"name":"김 주먹밥","price":80,"gain":Vector3i(20,3,1),"icon":"rice"}
		]
	},
	{
		"title":"돌담찌개","host":"정희","start":360,"end":1200,"hours":"06:00–20:00",
		"greeting":"한겨울에 담근 김치가\n이제 아주 잘 익었어.",
		"wet":"아랫목에 자리 펴 놨어.\n찌개는 한소끔 더 끓일게.",
		"menu":[
			{"name":"돼지고기 김치찌개","price":190,"gain":Vector3i(36,13,5),"icon":"kimchi"},
			{"name":"초당 순두부찌개","price":150,"gain":Vector3i(23,15,5),"icon":"stew"},
			{"name":"쪽파 달걀말이","price":90,"gain":Vector3i(15,8,2),"icon":"omelette"}
		]
	},
	{
		"title":"산골반점","host":"해준","start":600,"end":1260,"hours":"10:00–21:00",
		"greeting":"주문하면 바로 뽑아요.\n불기 전에 쓱쓱 비벼요.",
		"wet":"오늘 같은 날엔 다들\n짬뽕 국물을 찾으시네요.",
		"menu":[
			{"name":"손짜장면","price":120,"gain":Vector3i(30,3,2),"icon":"noodles"},
			{"name":"홍합짬뽕","price":160,"gain":Vector3i(25,7,14),"icon":"seafood"},
			{"name":"찹쌀탕수육","price":210,"gain":Vector3i(39,9,7),"icon":"sweet"}
		]
	},
	{
		"title":"솔바람 카페","host":"다온","start":420,"end":1260,"hours":"07:00–21:00",
		"greeting":"오늘도 일찍 나오셨네요.\n솔숲 보이는 자리가 비었어요.",
		"wet":"젖은 옷은 여기 걸어요.\n따뜻한 차 한 잔 드릴까요?",
		"menu":[
			{"name":"아이스 아메리카노","price":90,"gain":Vector3i(32,0,5),"icon":1,"note":"얼음 위에 갓 내린 커피를 부어요."},
			{"name":"쌍화차","price":135,"gain":Vector3i(24,14,5),"icon":2,"note":"대추와 잣을 넉넉하게 띄웠어요."},
			{"name":"녹차","price":75,"gain":Vector3i(9,2,18),"icon":3,"note":"한 김 식힌 물에 여린 잎을 우려요."},
			{"name":"생강차","price":85,"gain":Vector3i(15,9,8),"icon":4,"note":"알싸한 생강청이 잔 바닥에 녹아요."},
			{"name":"감자빵","price":115,"gain":Vector3i(29,7,2),"icon":5,"note":"포슬포슬한 감자소가 가득해요."},
			{"name":"옥수수빵","price":110,"gain":Vector3i(26,6,5),"icon":6,"note":"톡톡 씹히는 찰옥수수 알갱이."},
			{"name":"인절미","price":85,"gain":Vector3i(23,4,4),"icon":7,"note":"방앗간에서 갓 묻힌 노란 콩고물."},
			{"name":"생강강정","price":70,"gain":Vector3i(12,6,6),"icon":11,"note":"생강 조청으로 버무려 바삭해요."},
			{"name":"단호박차","price":0,"gain":Vector3i(46,14,8),"icon":8,"tea":"cook_pumpkin_tea","ingredient":"단호박","note":"창가에서 가을빛을 한 모금."},
			{"name":"옥수수차","price":0,"gain":Vector3i(29,6,22),"icon":9,"tea":"cook_corn_tea","ingredient":"옥수수","note":"밭에서 온 여름을 구수하게 볶아요."},
			{"name":"백년산삼차","price":0,"gain":Vector3i(85,25,35),"icon":10,"tea":"cook_ginseng_tea","ingredient":"백년산삼","note":"희귀 재료 한 뿌리를 전부 써요."}
		]
	}
]

static func is_open(idx:int, farm)->bool:
	if not is_instance_valid(farm) or idx<0 or idx>=PLACES.size(): return false
	var place:Dictionary=PLACES[idx]
	return farm.minute_of_day>=place.start and farm.minute_of_day<place.end

static func _gain(farm,dish:Dictionary)->Vector3i:
	var v=farm.vitals
	return dish.gain.min(Vector3i(v.max_stamina-v.stamina,v.max_health-v.health,v.max_mana-v.mana))

static func preview(idx:int, meal:int, farm)->Dictionary:
	var quote:={"ok":false,"message":"주문할 음식을 골라 주세요.","gain":Vector3i.ZERO}
	if not is_instance_valid(farm) or idx<0 or idx>=PLACES.size(): return quote
	var place:Dictionary=PLACES[idx]
	if meal<0 or meal>=place.menu.size(): return quote
	var dish:Dictionary=place.menu[meal]
	quote.gain=_gain(farm,dish)
	if not is_open(idx,farm):
		quote.message="문이 닫혔어요. 영업시간은 %s입니다." % place.hours
	elif quote.gain==Vector3i.ZERO:
		quote.message="지금은 이 음식을 먹어도 회복할 게 없어요."
	elif dish.has("tea"):
		quote.ok=Kitchen.has_ingredients(dish.tea,farm._inventory)
		quote.message="내 %s 1개로 바로 마셔요. 집에서도 끓일 수 있어요."%dish.ingredient if quote.ok else "%s 1개를 가져오면 무료로 끓여 드릴게요."%dish.ingredient
	elif farm.coins<dish.price:
		quote.message="%d원이 더 필요해요." % (dish.price-farm.coins)
	else:
		quote.ok=true
		quote.message="가게에서 바로 먹어요."
	return quote

static func order(idx:int, meal:int, farm)->Dictionary:
	# Re-evaluate at the moment of payment, including the current time.
	var sale:=preview(idx,meal,farm)
	if not sale.ok: return sale
	var dish:Dictionary=PLACES[idx].menu[meal]
	if dish.has("tea") and not farm._exchange(Kitchen.RECIPES[dish.tea].needs,{}):
		return {"ok":false,"message":"재료를 다시 확인해 주세요.","gain":Vector3i.ZERO}
	farm.coins-=dish.price
	farm.vitals.recover(sale.gain.x,sale.gain.y,sale.gain.z)
	sale.message="%s · %s 1개 사용"%[dish.name,dish.ingredient] if dish.has("tea") else "%s · %d원 지불" % [dish.name,dish.price]
	return sale
