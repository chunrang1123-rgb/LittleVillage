extends Control
## Household notices kept in a separate ledger. No yield or profit forecasts.
const B=preload("res://scripts/living_costs.gd")
const INK:=Color("#24443b")
const MID:=Color("#68705e")
const RED:=Color("#a54630")
const PAPER:=Color("#fff6dc")
const GOLD:=Color("#f3c96e")
const GREEN:=Color("#366451")
const SEASONS:=["봄","여름","가을","겨울"]
const CLOSE:=Rect2(539,29,53,26)
const OLDER:=Rect2(49,284,43,29)
const NEWER:=Rect2(262,284,43,29)
const PAY:=Rect2(357,277,231,37)
var host:Node
var index:=0
var confirm:=false
var note:=""
var font:=SystemFont.new()

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	hide()

func open_board()->void:
	index=0
	note=""
	confirm=false
	show()
	queue_redraw()

func handle(e:InputEvent)->void:
	var k:=0
	if e is InputEventKey and e.pressed and not e.echo:
		k=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:k=KEY_ESCAPE
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if CLOSE.has_point(e.position):k=KEY_HOME
			elif OLDER.has_point(e.position):k=KEY_LEFT
			elif NEWER.has_point(e.position):k=KEY_RIGHT
			elif PAY.has_point(e.position):k=KEY_ENTER
		elif e.button_index==MOUSE_BUTTON_WHEEL_UP:k=KEY_LEFT
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:k=KEY_RIGHT
	if k==0:return
	var f=host.state
	var b=f.bills
	note=""
	if k==KEY_HOME:hide()
	elif k==KEY_ESCAPE:
		if confirm:confirm=false
		else:hide()
	elif k in [KEY_LEFT,KEY_RIGHT]:
		confirm=false
		index=clampi(index+(1 if k==KEY_LEFT else -1),0,b.receipts.size())
	elif k in [KEY_ENTER,KEY_KP_ENTER] and index==0 and b.arrears>0:
		if f.coins<=B.BUFFER:
			note="생활비 300원은 남겨 두세요."
		elif not confirm:confirm=true
		else:
			note=_won(b.pay(f))+" 납부했어요."
			confirm=false
	queue_redraw()

static func _won(v:int)->String:
	var digits:=str(v)
	var txt:=""
	for i in digits.length():
		if i>0 and (digits.length()-i)%3==0:txt+=","
		txt+=digits[i]
	return txt+"원"

func _box(r:Rect2,c:Color,radius:=4)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _text(x:int,y:int,w:int,s:String,px:=12,c:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>9 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),s,align,w,px,c)

func _stamp(x:int,y:int,season:int)->void:
	var color:Color=[Color("#e57a7c"),Color("#699850"),Color("#d48438"),Color("#54899a")][season]
	var p:=Vector2(x,y)
	for i in 6:
		var v:=Vector2(0,7).rotated(i*PI/3)
		draw_circle(p+v,4,color)
	draw_circle(p,4,GOLD)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var b=f.bills
	var bill:Dictionary=b.quote(f) if index==0 else b.receipts[index-1]
	var period:int=bill.month-1
	draw_rect(Rect2(0,0,640,360),Color("#101b1d9c"))
	_box(Rect2(26,24,588,322),Color("#152d29bd"),17)
	_box(Rect2(26,16,588,321),INK,15)
	for dx in [35,322]:
		_box(Rect2(dx,28,283,301),Color("#cfb789"),10)
		_box(Rect2(dx,24,283,301),PAPER,10)
	_box(Rect2(35,24,570,39),GREEN,8)
	_stamp(62,43,period%4)
	_text(83,50,128,"살림 장부",18,PAPER)
	_text(170,49,125,"%d년 차  %s"%[period/4+1,SEASONS[period%4]],13,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(350,49,178,"지갑   "+_won(f.coins),13,PAPER)
	_text(538,48,58,"닫기  ×",12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 6:
		var y:=88+41*i
		draw_circle(Vector2(311,y),4,INK)
		draw_circle(Vector2(329,y),4,INK)
		_box(Rect2(309,y-2,22,4),Color("#c89d60"))
	_text(53,85,230,"이번 달 고지서" if index==0 else "지난 고지서",14,GREEN)
	var hr:=Color("#dacba9")
	for i in B.KEYS.size():
		var y:=109+i*21
		var due:int=bill[B.KEYS[i]]
		_text(54,y,111,B.LABELS[i],12,MID if due==0 else INK)
		_text(163,y,134,_won(due) if due>0 else "—",12,MID if due==0 else INK,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(54,y+5),Vector2(297,y+5),hr)
	_text(54,265,106,"당월 청구",14)
	_text(143,265,154,_won(bill.total),16,RED,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(OLDER,GREEN if index<b.receipts.size() else hr)
	_box(NEWER,GREEN if index>0 else hr)
	_text(49,304,43,"←",17,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_text(262,304,43,"→",17,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_text(96,303,160,"이번 달" if index==0 else "%d달 전"%index,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_text(349,86,244,"매달 28일 밤 자동 납부" if index==0 else "납부 기록",14,GREEN)
	if index==0:
		_text(349,110,246,"생육등 전기료는 어젯밤까지 쓴 만큼만 적어요." if f.enterprise.tier==f.enterprise.LAST else "전기와 땅은 보유 기간에 따라 달라져요.",11,MID)
		_text(349,128,246,"일손은 오늘까지 끝낸 일만 적었어요.",11,MID)
		_text(349,151,246,"지난 미납금    "+_won(b.arrears),13,RED if b.arrears else INK)
	else:
		_text(349,108,240,"이전 미납    "+_won(bill.past))
		_text(349,129,240,"자동 납부    "+_won(bill.paid),13,GREEN)
		_text(349,151,240,"다음 달로    "+_won(bill.left),13,RED if bill.left else INK)
	_box(Rect2(344,165,246,90),Color("#f2e5bf"))
	_text(356,186,222,"남은 상환 일정",13,GREEN)
	_text(356,207,225,"귀농대출    "+_won(b.principal(period)),12)
	_text(356,227,225,"학자금       "+_won(b.tuition(period)),12)
	_text(356,245,224,"귀농대출 연 2%  ·  첫 네 달은 이자만" if b.principal(period)>0 else "귀농대출 상환 일정 종료",11,MID)
	if not note.is_empty():_text(345,299,248,note,13,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
	elif index==0 and b.arrears>0:
		_box(PAY,RED if confirm else GREEN)
		var amount:=mini(maxi(0,f.coins-B.BUFFER),b.arrears)
		_text(357,300,231,("Enter   "+_won(amount)+" 납부할까요?") if confirm else "Enter   밀린 돈 먼저 내기",13,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(349,281,238,"생활비 300원은 남겨 둬요.",12,INK)
		_text(349,302,238,"모자란 금액은 이자 없이 이월돼요.",11,MID)
