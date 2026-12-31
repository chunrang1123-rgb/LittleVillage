extends RefCounted
## A meal is served at the counter. It never occupies a bag slot and does
## not unlock recipes or first-taste bonuses reserved for home cooking.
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
	farm.coins-=dish.price
	farm.vitals.recover(sale.gain.x,sale.gain.y,sale.gain.z)
	sale.message="%s · %d원 지불" % [dish.name,dish.price]
	return sale
