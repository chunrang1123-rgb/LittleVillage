extends RefCounted
## Transient shopping session. The map rechecks proximity at every settlement.
## Orders, personal stalls and the five-day market keep their own rules.
const Art=preload("res://scripts/minhwa_art.gd")
const Book=preload("res://scripts/farm_book.gd")
const State=preload("res://scripts/game_state.gd")
const SUPPLIES:={"wood":0,"sapling":1,"fruit_sapling":1,"feed":2,"milk":4,"goat_milk":4,
	"egg":5,"duck_egg":5,"silkie_egg":5,"pheasant_egg":5,"wool":6,"angora_wool":6,"alpaca_fiber":6,
	"truffle":11,"copper":12,"iron":13,"quartz":14}
const MINT:=Color("a8e4cd")
const GOLD:=Color("ffdb84")
const INK:=Color("183a36")
const PAPER:=Color("fff3d8")
const BUY:=Rect2(48,65,151,28)
const SELL:=Rect2(202,65,151,28)
const EXIT:=Rect2(519,28,73,27)
const LESS:=Rect2(389,188,32,27)
const PLUS:=Rect2(501,188,32,27)
const MAXIMUM:=Rect2(538,188,42,27)
const ACCEPT:=Rect2(390,245,190,31)
const PREV:=Rect2(48,252,62,24)
const NEXT:=Rect2(291,252,62,24)
const SLOTS:=5
var selling:=false
var index:=0
var count:=1
var _pending:=[]
var _note:=""

func active(c)->bool:
	return c._farm!=null and c._farm.frontier and c._shop in ["feed","seeds"]

func start(c)->void:
	c._keys.clear()
	selling=false
	index=0
	_reset()
	if c._shop=="seeds":
		# Let buyers hear the news before they commit money to a seed.
		var f=c._farm
		var annual:Dictionary=State.Rates.news(f,f.day,true)
		var local:Dictionary=State.Rates.news(f,f.day,false)
		var note:Dictionary=annual if f.day==annual.onset or (f.day<annual.onset and f.day%2==1) else local
		if note.phase=="소문":
			_note="미경의 귀띔   ·   %s에서 %s 주문을 늘릴 거래요. %d일 뒤에 정해져요."%[note.source,note.name,note.onset-f.day]
		else:
			_note="미경의 소식   ·   %s  %s   /   %s   ·   농장에서 F9로 시세 확인"%[note.source,note.name,note.phase]
	else:
		_note="재료를 가져오면 농기구를 더 저렴하게 개량해 드려요."

func _reset()->void:
	_pending.clear()
	_note=""
	count=1

func stock(c)->Array:
	if not active(c):return []
	var f=c._farm
	var list:=[]
	var hardware:bool=c._shop=="feed"
	if selling:
		if not hardware:
			for id in f.sale_prices():
				if f.item_count(id)>0:list.append(id)
		for id in f.buyback_prices():
			if (id in State.VILLAGE_GEAR)==hardware and f.item_count(id)>0:list.append(id)
	elif hardware:
		list=["feed","saw","irrigator","separator"]
		if f.tool_grade<3:list.append_array(["upgrade","new_grade"])
	else:
		list=["carrot_seed","fruit_sapling"]
		for crop in State.CROPS:
			var spec:Dictionary=State.CROPS[crop]
			if spec.source=="shop" and spec.seed not in list:list.append(spec.seed)
		list.append("sapling")
	return list

func _price(f,id:String)->int:
	if selling:
		return f.mart_prices().get(id,f.buyback_prices().get(id,0))
	if id in State.VILLAGE_NURSERY:return State.VILLAGE_NURSERY[id]
	if id in State.VILLAGE_GEAR:return State.VILLAGE_GEAR[id]
	if id=="feed":return 170
	if id.ends_with("_seed"):return State.CROPS[id.trim_suffix("_seed")].seed_price
	return f.grade_cost(id=="new_grade")

func _label(id:String)->String:
	if id in State.VILLAGE_GEAR:return State.EQUIPMENT[id].title
	if id in State.StreamFishing.FISH:return State.StreamFishing.FISH[id].label
	if id in State.TrailFood.ITEMS:return State.TrailFood.ITEMS[id][0]
	if id in State.CROPS:return State.CROPS[id].label
	if id.ends_with("_seed"):return State.CROPS[id.trim_suffix("_seed")].label+" 씨앗"
	if id=="new_grade":return "농기구 세트 · 새 상품"
	if id=="upgrade":return "농기구 개량 · 재료 지참"
	return Book.ITEMS.get(id,id)

func _limit(f,id:String)->int:
	if selling:return f.item_count(id)
	if id in State.VILLAGE_GEAR or id in ["new_grade","upgrade"]:return 1
	return maxi(1,mini(99,mini(State.MAX_ITEM_COUNT-f.item_count(id),floori(float(f.coins)/_price(f,id)))))

func _choose(c,i:int)->void:
	index=posmod(i,maxi(1,stock(c).size()))
	_reset()

func _page(c,amount:int)->void:
	var size:=stock(c).size()
	if size<=SLOTS:return
	var pages:=ceili(size/float(SLOTS))
	_choose(c,SLOTS*posmod(floori(index/float(SLOTS))+amount,pages))

func _quantity(c,amount:int)->void:
	var list:=stock(c)
	if list.is_empty():return
	_pending.clear()
	_note=""
	count=clampi(amount,1,_limit(c._farm,list[index]))

func _bid_open()->bool:
	return _pending.size()==9 and _pending[8]=="bid"

func _next_open()->bool:
	return _pending.size()==9 and _pending[8]=="dawn"

func _settle(c,request:="")->void:
	var f=c._farm
	var list:=stock(c)
	if list.is_empty() or index>=list.size() or not c.serves(f,["seeds","feed"]):
		_reset()
		_note="가게 앞에서 다시 골라 주세요."
		return
	var id:String=list[index]
	if count<1 or count>_limit(f,id):
		_reset()
		_note="수량이 바뀌었어요. 다시 확인해 주세요."
		return
	var auction:=request=="bid" or (request=="" and _bid_open())
	var dawn:=request=="dawn" or (request=="" and _next_open())
	if not request.is_empty() and (not selling or c._shop!="seeds"):return
	var bids:Array[int]=[]
	var unit:=_price(f,id)
	if auction:
		if not selling or c._shop!="seeds":return
		bids=State.Rates.bids(f,id)
		if bids.is_empty():
			_pending.clear()
			_note="농작물, 과일, 수산물만 입찰을 받아요."
			return
		unit=bids.max()
	var cost:=unit*count
	var quote:=[id,count,cost,selling,c._shop,f.coins,f.tool_grade,f.day,"dawn" if dawn else ("bid" if auction else "direct")]
	if dawn:
		var why:String=f.auction.reason(f,id,count)
		if not why.is_empty():
			_reset()
			_note=why
			return
		if request=="dawn" or _pending!=quote:
			_pending=quote
			var interval:=State.DawnAuction.bounds(f,id,count)
			_note="오늘 마트 %d원    |    내일 경매 총액 %d~%d원    ·    확정 후 취소 불가"%[cost,interval.x,interval.y]
			return
	if request=="bid" or (auction and _pending!=quote):
		_pending=quote
		_note="%s %d원    %s %d원    %s %d원    |    최고가 %d원 × %d개"%[State.Rates.BUYERS[0],bids[0],State.Rates.BUYERS[1],bids[1],State.Rates.BUYERS[2],bids[2],unit,count]
		return
	if _pending!=quote:
		_pending=quote
		_note="%s %d개를 %d원에 %s"%[_label(id),count,cost,"팔까요?" if selling else "살까요?"]
		return
	var before:int=f.coins
	var qty:=count
	var response:=""
	if dawn:
		response=f.auction.submit(f,c,id,count,_pending[7])
	elif auction:
		response=f.auction_goods(id,count,c,f.day,unit)
	elif selling:
		response=f.trade_in(c,id,count) if id in f.buyback_prices() else f.sell_goods({id:count},c)
	elif id.ends_with("_seed"):
		var crop:=id.trim_suffix("_seed")
		response=f.buy_seeds(crop,count,c)
		if f.coins<before:f.select_crop(crop)
	elif id in ["upgrade","new_grade"]:response=f.upgrade_tools(c,id=="new_grade")
	elif id=="feed":
		if f.coins<cost:response="사료를 구입할 돈이 부족합니다."
		elif not f.add_item(id,count):response="가방에 자리가 없어요."
		else:f.coins-=cost
	else:response=f.buy_supply(c,id,count)
	_reset()
	if before==f.coins:_note=response
	else:
		_note="%s × %d   ·   %s%d원"%[_label(id),qty,"+" if selling else "−",cost]
		if auction:_note+="   ·   "+str(State.Rates.BUYERS[bids.find(unit)])+" 낙찰"
		if not selling and id.ends_with("_seed"):_note+="   ·   파종할 씨앗으로 골랐어요."
		if id in ["upgrade","new_grade"]:_note+="   ·   물조리개 %d칸"%f.can_capacity()
		if id=="irrigator" and selling:_note+="   ·   자동 수확 해제"
	index=clampi(index,0,maxi(0,stock(c).size()-1))

func _exit(c)->void:
	if not _pending.is_empty():
		_pending.clear()
		_note="취소했습니다."
		return
	c._shop=""
	c.message="마을에 들러 주셔서 고마워요."
	c._keys.clear()

func _switch(c,to_sell:bool)->void:
	selling=to_sell
	_choose(c,0)

func _slot(n:int)->Rect2:
	return Rect2(48,99+30*n,305,28)

func input(c,event:InputEvent)->void:
	if event is InputEventKey:
		if not event.pressed or event.echo:return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		match k:
			KEY_B:_settle(c,"bid")
			KEY_N:_settle(c,"dawn")
			KEY_P:
				if c._shop=="seeds" and not c._farm.paddy.ship_label().is_empty():
					_pending.clear()
					_note=c._farm.paddy.ship(c._farm,c)
			KEY_ESCAPE,KEY_E:_exit(c)
			KEY_TAB:_switch(c,not selling)
			KEY_UP,KEY_W:_choose(c,index-1)
			KEY_DOWN,KEY_S:_choose(c,index+1)
			KEY_LEFT,KEY_A:_quantity(c,count-1)
			KEY_RIGHT,KEY_D:_quantity(c,count+1)
			KEY_PAGEUP:_page(c,-1)
			KEY_PAGEDOWN:_page(c,1)
			KEY_END:_quantity(c,State.MAX_ITEM_COUNT)
			KEY_HOME:_quantity(c,1)
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:_settle(c)
	elif event is InputEventMouseButton and event.pressed and not event.double_click:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_choose(c,index+(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1))
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		var p:Vector2=c.get_global_transform_with_canvas().affine_inverse()*event.position
		if EXIT.has_point(p):_exit(c)
		elif BUY.has_point(p):_switch(c,false)
		elif SELL.has_point(p):_switch(c,true)
		elif LESS.has_point(p):_quantity(c,count-1)
		elif PLUS.has_point(p):_quantity(c,count+1)
		elif MAXIMUM.has_point(p):_quantity(c,State.MAX_ITEM_COUNT)
		elif ACCEPT.has_point(p):_settle(c)
		elif PREV.has_point(p):_page(c,-1)
		elif NEXT.has_point(p):_page(c,1)
		else:
			for n in SLOTS:
				var idx:=index-index%SLOTS+n
				if _slot(n).has_point(p) and idx<stock(c).size():_choose(c,idx)

static func fruit(c,id:String,b:Rect2)->void:
	var color:=Color({"apple":"dc5346","peach":"f19882","pear":"d9973f"}[id])
	var size:=minf(b.size.x,b.size.y)
	var p:=b.get_center()+Vector2(0,size*0.06)
	c.draw_circle(p,size*0.38,Color("713e24"))
	c.draw_circle(p,size*0.34,color)
	c.draw_circle(p+size*Vector2(-0.11,-0.11),size*0.08,color.lightened(0.56))
	c.draw_line(p+size*Vector2(0,-0.20),p+size*Vector2(-0.06,-0.45),Color("683b22"),maxf(1,size*0.07))
	c.draw_line(p+size*Vector2(-0.04,-0.34),p+size*Vector2(0.18,-0.45),Color("5d9236"),maxf(2,size*0.10))

func _art(c,id:String,b:Rect2)->void:
	if id=="river_shell":
		Book.Shell.icon(c,b)
		return
	var key:=id.trim_suffix("_seed")
	if key in State.Expedition.DEEP_ITEMS:Book.ore_icon(c,key,b)
	elif key in State.FRUIT_PRICES:fruit(c,key,b)
	elif key=="onion":Book.Onion.icon(c,id,b)
	elif key in State.CROPS:Art.sprite(c,"crops",Book.CROP_ART.find(key),b)
	elif key in State.SPECIAL_CROPS:Art.sprite(c,"crops",3,b)
	elif key in State.TrailFood.ITEMS:Art.sprite(c,"wildfoods",State.TrailFood.frame(key),b)
	elif key in Art.OFFSHORE:Art.sprite(c,"bluebay",Art.OFFSHORE.find(key),b)
	elif key in Art.CATCHES:Art.sprite(c,"catches",Art.CATCHES.find(key),b)
	elif key in Book.FISH_ART:Art.sprite(c,"fishes",Book.FISH_ART.find(key),b)
	elif key=="saw":Art.sprite(c,"implements",4,b)
	elif key in ["upgrade","new_grade"]:Art.sprite(c,"market_life",8+c._farm.tool_grade*2,b)
	elif key in ["irrigator","separator","shiitake"]:Art.sprite(c,"market_life",{"irrigator":14,"separator":15,"shiitake":2}[key],b)
	else:Art.sprite(c,"supplies",SUPPLIES.get(id,10),b)

func _button(c,b:Rect2,label:String,on:=false)->void:
	c._box(b,"#ffdb84" if on else "#2e5851","#ebca89" if on else "#588075")
	c._t(label,b.position+Vector2(0,b.size.y*0.5+4),b.size.x,12,INK if on else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

func _info(f,id:String)->String:
	if id in State.Expedition.DEEP_ITEMS:return Book.ore_source(id)
	if id in State.VILLAGE_GEAR:return "판매 시 자동 수확 해제" if id=="irrigator" and selling else State.EQUIPMENT[id].effect
	if id=="fruit_sapling":return "열매가 열리는 과수를 심어요."
	if id=="sapling":return "장작용 나무를 키워요."
	if id=="feed":return "동물에게 먹일 사료예요."
	if id.ends_with("_seed"):
		var key:=id.trim_suffix("_seed")
		var risk:String=State.Rates.TIERS[State.Rates.tier(f,key)]
		return ("%d일 후 수확 · %s · "%[State.CROPS[key].grow_days,risk])+("파종 가능" if f.can_plant(key) else "다른 계절")
	if id=="new_grade":return "재료비 포함   ·   물조리개 %d칸"%(12 if f.tool_grade==1 else 24)
	if id=="upgrade":return "목재 2  ·  철 2   ·   물조리개 12칸" if f.tool_grade==1 else "목재 4  ·  철 4  ·  구리 3   ·   24칸"
	if selling and not _bid_open() and f.improvements.fresh(f,id):
		return "저장고 직판 +%d%% 적용  ·  시세 %d원"%[f.improvements.level("larder")*4,f.sale_prices()[id]]
	if selling and State.Rates.group(f,id)>=0:
		var normal:int=f.mart_prices()[id]
		if _bid_open():return "마트 %d원  ·  최고 입찰가 %d원"%[normal,_pending[2]/count]
		var prev:int=State.Rates.quote(f,id,f.day-1,f.base_prices()[id]).unit
		var delta:="전일비 %+d원"%(normal-prev) if f.day>1 else "첫 거래일"
		return delta+(" · 좌판 %d원"%f.stall_prices()[id] if f.day%5==0 else " · B 입찰 비교")
	if f.stall_prices().has(id):return "오늘 좌판에서 개당 %d원"%f.stall_prices()[id]
	return "팔 만큼만 골라 주세요."

func draw(c)->void:
	var f=c._farm
	c._r(Rect2(0,0,640,360),"#0b211ba8")
	c._box(Rect2(31,15,578,331),"#193b37","#eac47f")
	c._r(Rect2(36,19,568,41),"#244c45")
	c._t("솔내 철물점   ·   연장과 사료" if c._shop=="feed" else "솔내 마트   ·   종묘와 수확물",Vector2(49,47),302,17,GOLD)
	c._t("보유금   %d원"%f.coins,Vector2(333,46),173,14,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(c,EXIT,"취소" if not _pending.is_empty() else "Esc 닫기")
	_button(c,BUY,"구입",not selling)
	_button(c,SELL,"판매",selling)
	var list:=stock(c)
	if list.is_empty():
		c._t("되팔 수 있는 장비가 없어요." if c._shop=="feed" else "팔 수 있는 물건이 없어요.",Vector2(100,178),440,16,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		index=clampi(index,0,list.size()-1)
		var page:=floori(index/float(SLOTS))
		for n in SLOTS:
			var at:=page*SLOTS+n
			if at>=list.size():break
			var row:String=list[at]
			var b:=_slot(n)
			var hot:=index==at
			c._box(b,"#fff1c8" if hot else "#29504a","#f3c270" if hot else "#3e655e")
			_art(c,row,Rect2(b.position+Vector2(6,2),Vector2(24,24)))
			c._t(_label(row),b.position+Vector2(38,19),166,13,INK if hot else PAPER)
			c._t("%d원"%_price(f,row),b.position+Vector2(213,19),80,12,INK if hot else GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		_button(c,PREV,"◀ 이전")
		_button(c,NEXT,"다음 ▶")
		c._t("%d  /  %d"%[page+1,ceili(list.size()/float(SLOTS))],Vector2(118,268),169,12,MINT,HORIZONTAL_ALIGNMENT_CENTER)
		var id:String=list[index]
		c._box(Rect2(373,65,220,219),"#102f2e","#4f7564")
		c.draw_circle(Vector2(483,103),32,Color("34594a"))
		_art(c,id,Rect2(453,73,60,60))
		var label:=_label(id)+"   × %d"%f.item_count(id)
		if id in ["upgrade","new_grade"]:label="농기구 %d단계 → %d단계"%[f.tool_grade,f.tool_grade+1]
		c._t(label,Vector2(377,153),212,13,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		c._t(_info(f,id),Vector2(377,174),212,11,MINT,HORIZONTAL_ALIGNMENT_CENTER)
		_button(c,LESS,"−")
		c._t(str(count),Vector2(422,206),78,14,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		_button(c,PLUS,"+")
		_button(c,MAXIMUM,"최대")
		var total:=("받을 돈    " if selling else "낼 돈    ")+"%d원"%(_pending[2] if _bid_open() else count*_price(f,id))
		if _next_open():total="내일 새벽   ·   %d개 위탁"%count
		c._t(total,Vector2(377,234),212,13,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		_button(c,ACCEPT,"Enter   위탁 확정" if _next_open() else "Enter   최고가에 판매" if _bid_open() else "Enter   거래 확정" if not _pending.is_empty() else "Enter   "+("판매" if selling else "구입"),true)
	c._t(_note,Vector2(46,305),548,13,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	var help:="Tab  구입·판매    ↑ ↓  품목    ← →  수량    End  최대    Enter  선택·확정"
	if c._shop=="seeds" and not f.paddy.ship_label().is_empty():
		help="P  쌀 출하  "+f.paddy.ship_label()+"    ·    Tab 거래 전환   Enter 선택·확정"
	if selling and not list.is_empty() and State.Rates.group(f,list[index])>=0:
		help="세 곳의 오늘 입찰가   ·   Enter  낙찰 확정    Esc  거절" if _bid_open() else "↑↓ 품목   ←→ 수량   Enter 판매   B 즉시 입찰   N 새벽 경매   Esc 닫기"
		if _next_open():help="시세가 떨어져도 최고 입찰가에 팔려요.   Enter  출하 확정    Esc  취소"
	c._t(help,Vector2(45,330),550,12,MINT,HORIZONTAL_ALIGNMENT_CENTER)
