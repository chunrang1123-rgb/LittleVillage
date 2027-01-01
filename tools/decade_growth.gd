extends RefCounted
## Continuous farming between filmed chapters. Travel cuts stage the usual
## shop and work sites, but cash, qualifications and dates come from gameplay.
const D=preload("res://scripts/district.gd")
const TITLES:=[
	"","","청년회 첫 모임과 골목 청소","미경의 가게를 인수하다","이장과 주민들이 고른 물길",
	"큰밭의 작물을 한꺼번에 납품하다","동네 마트에 새 동료가 왔다","마지막 일터, 산지기의 광산",
	"마을 사업의 마지막 한 단계","여름밤의 오일장","열 해를 함께한 솔내마을"
]
const PRODUCTS:=["carrot","potato","corn","buckwheat","frostleaf"]
const VISITS:=[Vector2(817,-337),Vector2(895,346),Vector2(3432,621),Vector2(2086,180)]

var upgrades

func prepare(r)->void:
	r.verify(r.farm.day==113 and not r.world._modal_open(),"두 번째 봄에 이어지는 농장")
	# The first recording ends after the invitation on day 113.
	var spirit=r.farm.guardians
	r.verify(spirit.starter=="hyeonmu" and spirit.active==spirit.starter and spirit.stage(spirit.starter)==0 and not spirit.can_care(r.farm.day),"첫 교감을 마친 아기 현무와 이어 하기")
	r.verify(r.farm.pathways.choose(r.farm,"farm"),"두 번째 봄에 농업을 주특기로 정하기")
	await r.wait_frames(1)

func _garden(f)->void:
	# Switch to the larger seven-day field after the starter plot years.
	var crop:="honeybean" if f.day>=141 and f.day<=155 and f.item_count("honeybean_seed")>0 else "carrot"
	f.select_crop(crop)
	for i in 4:
		var target:=int(f.plot_target(i))
		if f.harvest_ready(target):f.perform_action(target)
		if f.contextual_tool(target)=="hoe":f.perform_action(target)
		if f.contextual_tool(target)=="seed" and f.item_count(crop+"_seed")>0:f.perform_action(target)
		if f.contextual_tool(target)=="water":
			if not f.fields.water:f.fields.fill(f)
			f.perform_action(target)

func _stock(f,market)->void:
	if f.day==137:f.buy_seeds("honeybean",8,market)
	var lots:={}
	for id in PRODUCTS:
		var surplus:int=f.item_count(id)-4
		if surplus<=0:continue
		if f.day%5==0:f.stall_sell(id,surplus)
		else:lots[id]=surplus
	if not lots.is_empty():f.sell_goods(lots,market)
	if f.day<302 and f.item_count("carrot_seed")<5 and f.coins>2000:
		f.buy_seeds("carrot",8,market)

func _resources(f)->void:
	if upgrades!=null:upgrades.restock(f)
	if f.item_count("wood")<36 and not f.frontier:
		for t in [8,9]:
			if f.harvest_ready(t):f.perform_action(t)
			if f.contextual_tool(t)=="sapling" and f.item_count("sapling")>0:f.perform_action(t)
	if f.item_count("wood")<(52 if upgrades!=null else 36) and f.fields.wild.size()>2:
		f.fields.chop(f,f.fields.wild.back())
	if f.item_count("iron")<(20 if upgrades!=null else 9) and f.day%7==0:
		f.mine.begin(f)
		for steps in ["ddd","ddssddwwdddd"]:
			for ch in steps:
				f.mine.move({"d":Vector2i.RIGHT,"s":Vector2i.DOWN,"w":Vector2i.UP}[ch])
			f.mine.act(f)
		f.mine.end()

func _service(f)->void:
	var c=f.council
	if not c.joined:return
	if f.day%7==3:
		var n:int=c.week(f.day)%4
		if f.day%5==0:n=2
		if c.info(f).actions[n].reason!="":n=0
		c.act(f,"work"+str(n))
	if posmod(f.day-1,112)==98 and c.info(f).election.reason=="":
		print("ELECTION ",f.day," ",c.act(f,"vote"))
	if c.chief(f.day) and c.direction(f.day)=="":
		print("PRIORITY ",f.day," ",c.act(f,"focus1"))
	if not c.chief(f.day) or c.total()>=12:return
	# Reserve a summer irrigation vote and the final public work for the camera.
	if f.day<834 and c.total()>=11:return
	if c.quarter(f.day) in [c.quarter(386),c.quarter(834)]:return
	if c.last_project>0 and c.quarter(c.last_project)==c.quarter(f.day):return
	var k:int=c.request(f.day)
	if c.funds>=c.cost(k,f.day):print("PROJECT ",f.day," ",c.act(f,"plan"+str(k)))

func _land(f)->void:
	var coop=f.coop
	if coop.stage(5)<1:return
	if coop.stage(5)<3 and f.day>=coop.opens(f,5) and f.coins>5500:coop.upgrade(f,5)
	coop.act(f,5)
	var large=coop.field
	if large.ready(f):
		if f.day>=491 and f.day<498:return
		large.act(f,large.info(f).can_ship)
	if large.info(f).reason=="":large.act(f)

func _store(f)->void:
	var coop=f.coop
	if coop.stage(4)<1:return
	var store=coop.shop
	if not store.basket.is_empty():coop.act(f,4)
	if coop.stage(4)<3 and f.day>=coop.opens(f,4) and f.coins>5500:coop.upgrade(f,4)
	# Leave an empty counter before the sixth and tenth year interviews.
	if not store.basket.is_empty() or f.day in [609,1106]:return
	for id in PRODUCTS:
		if f.item_count(id)<3:continue
		store.list_goods(f,{id:2})
		break

func _work(f,market)->void:
	var day:int=f.day
	if day<=300:_garden(f)
	_resources(f)
	if f.minute_of_day<600:f.tick((600-f.minute_of_day)/f.GAME_MINUTES_PER_SECOND)
	_service(f)
	# Apprenticeships are only paid once per day at each unowned business.
	for j in 4:
		var i:=(j+day)%6
		if f.coop.stage(i)>0:continue
		f.coop.act(f,i)
		f.tick(30.0/f.GAME_MINUTES_PER_SECOND)
	# The first shop and last title are reserved for the on-screen transaction.
	for item in [[5,225],[0,340],[1,455],[2,568]]:
		if day>=item[1] and not f.coop.stage(item[0]) and f.coins>8000:
			f.coop.upgrade(f,item[0])
	_land(f)
	_store(f)
	_stock(f,market)

func _advance(r,end:int)->void:
	var f=r.farm
	var market=r.area
	r.verify(f.day<=end and not r.world._modal_open(),"다음 계절까지 농사짓기")
	if f.day<end:
		r.next_day()
		market.open_region(f,"village")
		market.avatar=market.SHOPS[0][1]
		market.interact()
		r.verify(market.serves(f,["seeds"]),"거래할 마트 확인")
		while f.day<end:
			var day:int=f.day
			_work(f,market)
			if day!=f.day:
				r.verify(false,"일하는 동안 자정 경과")
				break
			r.next_day()
			if f.day<=day:
				r.verify(false,"취침 실패")
				break
		market.close_region()
	r.date(end,615)
	r.world._refresh_land()

func _enter(r,i:int)->void:
	r.area.open_region(r.farm,"westfield")
	r.place(D.entrance(D.SITES[i])+Vector2(19,0))
	await r.wait_frames(14)
	await r.press(KEY_E,17)
	r.verify(r.area.estate.visible and r.area.estate.index==i,"일터 방문 "+str(i))

func _purchase(r,i:int)->void:
	await _enter(r,i)
	var f=r.farm
	var before:int=f.coins
	var row:Dictionary=f.coop.rows(f)[i]
	await r.press(KEY_U,17)
	await r.press(KEY_ENTER,20 if i==4 else 35)
	r.verify(f.coop.stage(i)>0 and f.coins==before-row.price,"인수 완료 "+row.title+" "+row.upgrade_reason)
	if i==4:
		await r.press(KEY_SPACE,14)
		await r.press(KEY_ENTER,22)
		r.verify(f.coop.shop.staff.size()==1,"채소 담당 채용")
		await r.press(KEY_ESCAPE,3)
	await r.press(KEY_ESCAPE,4)

func _ship(r)->void:
	await _enter(r,5)
	var field=r.farm.coop.field
	var before:int=field.cycles
	await r.press(KEY_TAB,18)
	await r.press(KEY_F,18)
	await r.press(KEY_ENTER,30)
	r.verify(field.cycles>before,"기계화 농장 일괄 납품")
	await r.press(KEY_ESCAPE,4)
	await r.press(KEY_ESCAPE,3)

func _hire(r,candidate:int)->void:
	await _enter(r,4)
	await r.press(KEY_SPACE,11)
	await r.press(KEY_TAB,12)
	for i in candidate:await r.press(KEY_DOWN,7)
	await r.press(KEY_ENTER,26)
	var store=r.farm.coop.shop
	r.verify(candidate in store.staff and store.staff.size()==candidate+1,store.PEOPLE[candidate].name+" 합류")
	await r.press(KEY_ESCAPE,4)
	await r.press(KEY_ESCAPE,3)

func _decide(r,tab:int,k:int,hold:int)->void:
	await r.press(KEY_1+tab,9)
	for j in k:await r.press(KEY_DOWN,5)
	await r.press(KEY_ENTER,11)
	r.verify(r.area.council_view.confirming,"회의 안건 확인")
	await r.press(KEY_ENTER,hold)
	r.verify(r.area.council_view.receipt!="","회의록 "+r.area.council_view.receipt)

func _civic(r,year:int)->void:
	var c=r.farm.council
	var k:int=c.request(r.farm.day) if year==8 else (1 if year==9 else 0)
	r.area.open_region(r.farm,"village")
	r.place(VISITS[k]-Vector2(26,0))
	await r.walk(KEY_RIGHT,7)
	await r.wait_frames(7)
	await r.press(KEY_F4,13)
	r.verify(r.area.council_view.visible,"마을 회관")
	if year==2:
		await _decide(r,0,0,18)
		await _decide(r,1,0,22)
		r.verify(c.joined>0 and c.service()==1,"청년회 가입과 봉사")
	elif year==10:
		await r.press(KEY_5,26)
		await r.press(KEY_3,24)
		await r.press(KEY_4,26)
		r.verify(c.wins==4 and c.total()==12 and c.honors>0,"열두 사업 단계와 명예 이장")
	else:
		var before:int=c.total()+c.events
		await _decide(r,3,k,30)
		r.verify(c.total()+c.events==before+1,"사업 집행")
	await r.press(KEY_ESCAPE,6)
	await r.wait_frames(8)

func play(r,year:int)->void:
	var f=r.farm
	_advance(r,(year-1)*112+(99 if year==10 else 50))
	print("MARK ",Engine.get_process_frames()," ",year,"년 차  ·  ",TITLES[year])
	match year:
		3:await _purchase(r,4)
		5:await _ship(r)
		6:await _hire(r,1)
		7:await _purchase(r,3)
		10:
			await _hire(r,2)
			if r.area.visible:await r.press(KEY_ESCAPE,4)
			await _civic(r,year)
		_:await _civic(r,year)
	if r.area.visible:await r.press(KEY_ESCAPE,4)
	r.place(r.world.START_POSITION)
	r.verify(not r.world._modal_open(),"농장으로 귀가")
	var stage:=3 if year>=10 else (2 if year>=5 else (1 if year>=3 else 0))
	r.verify(f.coop.stage(5)==stage and f.coop.stage(4)==stage,"큰밭과 가게 단계 "+str(stage))
	r.verify(f.pathways.focus=="farm" and f.pathways.grade()>=2,"농업 전문성 유지")
	if f.council.chief(f.day):r.verify(f.council.direction(f.day)=="land","농업·축산 육성 유지")
	if year==10:r.verify(f.coop.owned()==6 and f.coop.shop.capacity(f)==18 and f.coop.field.area(f)==192,"기업농과 산지 직판장 완성")
	print("STOCK ",f.item_count("wood")," iron=",f.item_count("iron")," honey=",f.item_count("honeybean")," carrot=",f.item_count("carrot"))
	print("PROGRESS ",year," day=",f.day," coins=",f.coins," lv=",f.career.level()," titles=",f.coop.owned()," store=",f.coop.stage(4)," field=",f.coop.stage(5)," cycles=",f.coop.field.cycles," service=",f.council.service()," wins=",f.council.wins," works=",f.council.levels," funds=",f.council.funds," honors=",f.council.honors)
