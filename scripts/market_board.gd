extends Control
## The notebook never advances the clock or handles an actual sale.
const Rates=preload("res://scripts/market_rates.gd")
const Trade=preload("res://scripts/village_trade.gd")
const PINE:=Color("173d37")
const INK:=Color("1b423b")
const FAINT:=Color("537369")
const PAPER:=Color("fff5d9")
const GOLD:=Color("ffda83")
const ABOVE:=Color("aa382a")
const BELOW:=Color("285697")
const ROWS:=6
const TABS:=["농작물","과일","수산물"]
var host:Node
var trade:=Trade.new()
var tab:=0
var index:=0
var goods:=[]
var reports:=[]
var basis:={}
var prices:={}
var stalls:={}

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func open_board()->void:
	var f=host.state
	reports=[Rates.news(f,f.day,true),Rates.news(f,f.day,false)]
	basis=f.base_prices()
	prices=f.sale_prices()
	stalls=f.stall_prices()
	_show_tab(0)
	show()

func _show_tab(k:int,focus:="")->void:
	tab=posmod(k,TABS.size())
	var f=host.state
	goods=[f.CROPS.keys()+f.SPECIAL_CROPS.keys(),f.FRUIT_PRICES.keys(),f.StreamFishing.FISH.keys()][tab]
	# Put the subject of the latest advance notices within reach, even
	# without a crop in inventory or a fish registered in the album.
	for note in [reports[1],reports[0]]:
		if note.id in goods:
			goods.erase(note.id)
			goods.push_front(note.id)
	index=maxi(0,goods.find(focus))
	queue_redraw()

func _jump(n:int)->void:
	var id:String=reports[n].id
	_show_tab(Rates.group(host.state,id),id)

func _move(d:int)->void:
	index=posmod(index+d,goods.size())
	queue_redraw()

func handle(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		match k:
			KEY_1,KEY_2,KEY_3:_show_tab(k-KEY_1)
			KEY_LEFT,KEY_A:_show_tab(tab-1)
			KEY_RIGHT,KEY_D,KEY_TAB:_show_tab(tab+1)
			KEY_UP,KEY_W:_move(-1)
			KEY_DOWN,KEY_S:_move(1)
			KEY_PAGEUP:_move(-ROWS)
			KEY_PAGEDOWN:_move(ROWS)
			KEY_Q:_jump(0)
			KEY_R:host.state.auction.settle(host.state)
			KEY_E:_jump(1)
			KEY_ESCAPE,KEY_F9:hide()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:_move(-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_move(1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
			for i in 3:
				if _tab_rect(i).has_point(p):_show_tab(i)
			for i in 2:
				if _report_rect(i).has_point(p):_jump(i)
			for i in ROWS:
				var j:=index/ROWS*ROWS+i
				if j<goods.size() and _row(i).has_point(p):
					index=j
					queue_redraw()
			if Rect2(554,13,68,34).has_point(p):hide()

func _tab_rect(i:int)->Rect2:
	return Rect2(271+i*92,17,86,26)
func _report_rect(i:int)->Rect2:
	return Rect2(24+i*299,51,294,49)
func _row(i:int)->Rect2:
	return Rect2(25,126+i*30,295,29)
func _box(r:Rect2,c:Color,radius:=5)->void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(radius)
	style.bg_color=c
	draw_style_box(style,r)
func _text(x:int,y:int,w:int,t:String,px:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,align,w,px,c)

func _report(n:int)->void:
	var r:=_report_rect(n)
	var note:Dictionary=reports[n]
	var forecast:bool=note.phase=="소문"
	_box(r,Color("fff2c9") if forecast else Color("daebd1"))
	var x:=int(r.position.x)+10
	var key:="Q   올해" if n==0 else "E   이번 장"
	var head:=key+"   ·   "+str(note.source)+"   /   "+str(note.name)
	_text(x,70,193,head,12,INK)
	var status:="소문" if forecast else str(note.phase)
	_text(x+193,70,80,status,12,ABOVE if forecast or note.bonus<0 else INK,HORIZONTAL_ALIGNMENT_RIGHT)
	var summary:=("급식 재료를 더 산대요. %d일 뒤 결정돼요." if n==0 else "단체 주문 얘기가 돌아요. %d일 뒤 결정돼요.")%(note.onset-host.state.day)
	if not forecast:
		summary={ "주문 확정":"주문이 늘었어요. 출하량도 살펴봐요.", "주문 축소":"주문량이 기대만큼 늘진 않았어요.", "계약 무산":"계약이 깨져 준비한 물량이 남았어요." }[note.phase]
	_text(x,90,275,summary,12,FAINT)

func _chart(f,id:String)->void:
	var band:=Rates.tier(f,id)
	var today:int=prices[id]
	var base:int=basis[id]
	var current:=Rates.quote(f,id,f.day,base,reports)
	_box(Rect2(328,107,288,201),PAPER)
	trade._art(self,id,Rect2(339,115,35,35))
	_text(382,129,107,trade._label(id),15,INK)
	_text(382,147,105,"보유 %d개"%f.item_count(id),11,FAINT)
	_text(475,134,128,"%d원"%today,20,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(460,150,143,"기준 %d원   %+d%%"%[base,current.rate-100],11,FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(340,160),Vector2(604,160),Color("d8ccab"),1)
	_text(341,177,114,"최근 7일 · 마트",11,FAINT)
	_text(445,177,158,"%s   %d~%d%%"%[Rates.TIERS[band],Rates.RANGES[band][0],Rates.RANGES[band][1]],11,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	var values:Array[int]=[]
	for d in range(maxi(1,f.day-6),f.day+1):values.append(Rates.quote(f,id,d,base).unit)
	var low:=mini(int(values.min()),roundi(base*0.92))
	var high:=maxi(int(values.max()),roundi(base*1.08))
	_box(Rect2(340,184,264,61),Color("eee8ce"),3)
	var axis:=237.0-45*(base-low)/float(high-low)
	if values.size()>1:draw_dashed_line(Vector2(345,axis),Vector2(599,axis),Color("9f9e81"),1,4)
	var prev:=Vector2.ZERO
	for i in values.size():
		var p:=Vector2(595-(values.size()-1-i)*41,237.0-45*(values[i]-low)/float(high-low))
		if i>0:draw_line(prev,p,INK,2,true)
		draw_circle(p,3.6 if i==values.size()-1 else 2.5,ABOVE if values[i]>base else (BELOW if values[i]<base else INK))
		prev=p
	if values.size()==1:_text(352,218,205,"오늘부터 시세를 기록해요.",12,INK)
	_text(340,262,264,"최저 %d원    최고 %d원    ┄ 기준가"%[values.min(),values.max()],11,FAINT)
	_text(340,282,262,current.why,13,INK)
	var detail:="좌판  %d원"%stalls[id] if stalls.has(id) else "마트  ·  B 입찰"
	var color:=FAINT
	if id in f.CROPS:
		var spec:Dictionary=f.CROPS[id]
		var cost:="채집 씨앗" if not spec.seed_price else "씨앗 %d원"%spec.seed_price
		detail="%s   ·   %d일   ·   %s"%[cost,spec.grow_days,detail]
		if today<spec.seed_price:color=ABOVE
	elif id in f.FRUIT_PRICES:
		detail=("여름 수확" if id=="peach" else "가을 수확")+"   ·   "+detail
	elif id in f.StreamFishing.FISH:
		var site:String=f.StreamFishing.FISH[id].get("site","creek")
		detail=f.StreamFishing.SPOTS.get(site,"물가")+"   ·   "+detail
	_text(340,299,258,detail,11,color)

func _draw()->void:
	if not visible or goods.is_empty():return
	var f=host.state
	draw_rect(Rect2(0,0,640,360),Color("10241bc2"))
	_box(Rect2(14,8,612,344),Color("d5b578"),10)
	_box(Rect2(16,10,608,340),PINE,9)
	_text(27,37,121,"솔내 시세표",18,GOLD)
	_text(145,36,118,"%d년 %s %d일"%[(f.day-1)/112+1,["봄","여름","가을","겨울"][f._season_index()],f.season_day()],12,PAPER)
	for i in TABS.size():
		var b:=_tab_rect(i)
		_box(b,GOLD if i==tab else Color("30594e"))
		_text(int(b.position.x),35,int(b.size.x),"%d  %s"%[i+1,TABS[i]],12,INK if i==tab else PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_text(558,35,58,"Esc 닫기",11,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_report(0)
	_report(1)
	_text(32,119,116,"품목   %d / %d"%[index+1,goods.size()],11,PAPER)
	_text(146,119,70,"변동성",11,PAPER)
	_text(189,119,55,"오늘",11,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(242,119,68,"전일비",11,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	for n in ROWS:
		var j:=index/ROWS*ROWS+n
		if j>=goods.size():break
		var id:String=goods[j]
		var b:=_row(n)
		var y:=int(b.position.y)+19
		_box(b,GOLD if index==j else (PAPER if n%2==0 else Color("f2e6c7")),4)
		trade._art(self,id,Rect2(b.position+Vector2(5,2),Vector2(24,24)))
		_text(59,y,83,trade._label(id),12,INK)
		_text(146,y,45,Rates.TIERS[Rates.tier(f,id)],11,FAINT)
		_text(182,y,62,"%d원"%prices[id],12,INK,HORIZONTAL_ALIGNMENT_RIGHT)
		var change:int=prices[id]-Rates.quote(f,id,f.day-1,basis[id]).unit
		_text(244,y,66,"%+d"%change if f.day>1 else "—",12,FAINT if f.day==1 or change==0 else (ABOVE if change>0 else BELOW),HORIZONTAL_ALIGNMENT_RIGHT)
	_chart(f,goods[index])
	var footer:="↑ ↓   품목     PgUp / PgDn   쪽 넘김     Q · E   소문 품목     F9   닫기"
	var receipt=f.auction
	if receipt.placed and (not receipt.paid or receipt.placed+1==f.day):
		footer="새벽 경매    %s × %d    ·    "%[trade._label(receipt.item),receipt.qty]
		if f.day==receipt.placed:footer+="내일 아침 정산 예정"
		elif not receipt.paid:footer+="지갑을 비운 뒤 R로 %d원 받기"%receipt.amount(f)
		else:
			var yesterday:int=receipt.qty*Rates.quote(f,receipt.item,receipt.placed,basis[receipt.item]).unit
			footer+="%d원 입금    ·    어제 마트보다 %+d원"%[receipt.amount(f),receipt.amount(f)-yesterday]
	_text(28,331,584,footer,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
