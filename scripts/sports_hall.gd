extends RefCounted
## A per-match entry card. Only settlement writes to Sports.
const League=preload("res://scripts/sports.gd")
const NAVY:=Color("172f40")
const AQUA:=Color("96edd7")
const CREAM:=Color("fff3d1")
const GOLD:=Color("ffcb5d")
const TAB:=Rect2(42,48,556,32)
const CUP_BUTTON:=Rect2(354,224,228,41)
const CLOSE:=Rect2(495,39,100,33)
const GUIDE:=[
	"표시된 곳에서 받으세요. 위아래로 각도를 틀어 빈 곳을 노려요.",
	"발밑 원으로 달려가 Z와 X를 번갈아 골라 상대를 움직이세요.",
	"파란 공을 잡고 앞 핀까지 밀어 놓으세요. 세 프레임 합산이에요.",
	"흰 공 뒤로 큐를 당기세요. 두 색의 공을 모두 맞히면 1점이에요.",
	"검은 돌 다섯 알을 먼저 이어요. 상대가 네 알을 잇기 전에 막아요.",
	"공을 잡아 오른쪽 위로 당겨요. 골대마다 각도를 달리해 보세요.",
	"켜진 손을 번갈아 당겨 세 번 올라요. 손을 놓치면 감점돼요.",
	"초록 구간에서 페달을 밟았다 떼며 제한 시간 안에 5초를 채워요."]
var active:=false
var menu:=false
var cup:=false
var level:=0
var gear:=false
var rival:=""
var badge:=""
var receipt:=""
var target:=0
var _s:League
var _day:=0
var _id:=6
var _locked:=""
var _cheers:=""

func setup(farm,i:int)->void:
	_id=i
	active=farm.frontier
	menu=false
	cup=false
	level=0
	gear=false
	receipt=""
	_locked=""
	_cheers=""
	target=0
	if not active:return
	_day=farm.day
	_s=farm.sports
	gear=_s.golden(i)
	for j in range(6,14):
		if j!=i and _s.golden(j):
			_cheers="솔내 "+League.GAMES[j-6]+" 동호회도 응원하러 왔어요!   ·   "
			break
	choose(_s.rank(i),_s.row(i)[4]>0)

func choose(n:int,compete:=false)->void:
	if not active:return
	_locked=""
	var a:=_s.row(_id)
	if compete and not _s.eligible(_id):
		_locked="모든 대회를 마쳤어요." if gear else League.ZONES[League.QUALIFY[a[3]]]+"에서 참가할 수 있어요."
		return
	if not compete and n>_s.rank(_id):
		_locked="%d점과 %d승이 쌓이면 열려요."%[League.LEVEL_XP[n],League.LEVEL_WINS[n]]
		return
	cup=compete
	level=League.QUALIFY[a[3]] if cup else n
	rival=_s.opponent(_id,level,cup)
	badge=_s.title(_id) if cup else "Lv.%d  "%(level+1)+League.ZONES[level]
	var final:bool=cup and a[4]+1==League.ROUNDS[a[3]]
	match _id:
		8:target=[6,11,16,21,25][level]+(2 if final else 0)
		9:target=[1,1,2,2,3][level]+int(final)
		11:target=[2,2,2,3,3][level]+int(final and level<3)
		12:target=maxi(0,5-level-int(final))
		13:target=[95,87,80,73,66][level]-2*int(final)
		_:target=3

func goal()->String:
	match _id:
		8:return "%d핀 이상"%target
		9:return "%d점 이상"%target
		10:return "다섯 알 먼저"
		11:return "%d골 이상"%target
		12:return "실수 %d회 이하"%target
		13:return "%.1f초 이내"%(target/10.0)
		_:return "3점 먼저"

func finish(win:bool)->void:
	if active and receipt=="":receipt=_s.finish(_id,_day,level,cup,win)

func _box(i:int)->Rect2:
	return Rect2(54,115+31*i,266,27)

func handle(c,e:InputEvent)->bool:
	if not active:return false
	var key:=0
	var hit:=Vector2(-10,-10)
	if e is InputEventKey and e.pressed and not e.echo:
		key=e.physical_keycode if e.physical_keycode else e.keycode
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		hit=c.get_global_transform_with_canvas().affine_inverse()*e.position if c is Control else e.position
	if not menu:
		if key!=KEY_L and not TAB.has_point(hit):return false
		_locked=""
		menu=true
	elif key in [KEY_ESCAPE,KEY_L,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or CLOSE.has_point(hit):
		menu=false
	elif key==KEY_C or CUP_BUTTON.has_point(hit):
		choose(0,true)
	else:
		for j in 5:
			if key==KEY_1+j or _box(j).has_point(hit):choose(j)
	if c is Control:
		c.get_viewport().set_input_as_handled()
		c.queue_redraw()
	return true

func _panel(c,r:Rect2,tint:Color)->void:
	c.draw_rect(r.grow(-2),tint)
	c.draw_rect(Rect2(r.position+Vector2(4,0),r.size-Vector2(8,0)),tint)

func _text(c,s:String,x:int,y:int,w:int,size:int,col:Color,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	c.draw_string(c._font,Vector2(x,y),s,align,w,size,col)

func _cup(c,x:int,y:int,lit:bool)->void:
	var gold:=GOLD if lit else Color("6d8789")
	for s in [-1,1]:
		c.draw_arc(Vector2(x+s*8,y-4),6,0,TAU,12,gold,2)
	for i in 7:
		c.draw_rect(Rect2(x-9+i,y-10+2*i,18-2*i,2),gold)
	c.draw_rect(Rect2(x-2,y+3,4,4),gold)
	c.draw_rect(Rect2(x-7,y+7,14,4),gold)
	c.draw_rect(Rect2(x-6,y-9,4,5),CREAM if lit else Color("a4b9b9"))

func draw(c,done:=false)->void:
	if not active:return
	_panel(c,TAB,NAVY)
	_panel(c,Rect2(46,51,128,26),GOLD if done or cup else AQUA)
	if done:
		_text(c,badge,46,69,128,12,NAVY)
		_text(c,receipt,176,69,417,14,GOLD)
		if gear or _s.golden(_id):_cup(c,571,64,true)
		return
	_text(c,"L   등급 · 대회",46,69,128,13,NAVY)
	_text(c,badge+"   /   "+rival+"   ·   "+goal(),176,69,417,13,GOLD if cup else CREAM)
	if gear:_cup(c,573,64,true)
	if not menu:return
	c.draw_rect(Rect2(0,0,640,360),Color("10212dc2"))
	_panel(c,Rect2(35,29,570,302),CREAM)
	_panel(c,Rect2(36,30,568,50),NAVY)
	_text(c,"솔내 생활체육   /   "+League.GAMES[_id-6],56,62,388,19,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
	_panel(c,CLOSE,Color("365365"))
	_text(c,"Enter   적용",495,61,100,13,AQUA)
	var a:=_s.row(_id)
	_text(c,"%d경기   %d승   ·   성장 %d점   ·   오늘 %d판 남음"%[a[0],a[1],a[2],_s.left(_id,_day)],50,106,285,12,NAVY)
	for i in 5:
		var r:=_box(i)
		var unlocked:=i<=_s.rank(_id)
		var pick:=level==i and not cup
		_panel(c,r,Color("21695d") if pick else Color("cce2ce") if unlocked else Color("eadcb9"))
		var tint:=CREAM if pick else NAVY if unlocked else Color("756753")
		_text(c,str(i+1)+"   "+League.ZONES[i],65,134+i*31,132,13,tint,HORIZONTAL_ALIGNMENT_LEFT)
		var req:="%d점  %d승"%[League.LEVEL_XP[i],League.LEVEL_WINS[i]]
		_text(c,"연습 선택" if pick else "연습 가능" if unlocked else req,182,134+i*31,125,12,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(c,"지역 대표 선발전",342,105,240,14,NAVY)
	for j in 3:
		var y:=130+32*j
		_cup(c,366,y,a[3]>j)
		_text(c,League.CUP[j],388,y+4,103,13,NAVY,HORIZONTAL_ALIGNMENT_LEFT)
		var next:String="우승" if a[3]>j else League.STAGE[3-League.ROUNDS[j]+a[4]] if a[3]==j and _s.eligible(_id) else League.ZONES[League.QUALIFY[j]]
		_text(c,next,490,y+4,86,12,Color("21695d") if a[3]>=j else Color("85633f"),HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(c,CUP_BUTTON,Color("a84a35") if cup else NAVY)
	_text(c,("황금 "+League.GEAR[_id-6]+" 장착") if gear else "C   "+("참가 선택" if cup else "대회 참가"),354,249,228,14,GOLD)
	var message:=_locked
	if message=="":
		if cup:message=badge+"   ·   "+rival+"   /   "+goal()+"    패배하면 이번 대회 처음부터"
		elif gear:message="황금 "+League.GEAR[_id-6]+"   ·   "+League.PERKS[_id-6]
		else:message="최고 등급과 대회에서 하루 4판까지 성장   ·   승리 +2   패배 +1   ·   전국 우승 시 황금 "+League.GEAR[_id-6]
	_text(c,message,45,288,550,12,Color("883e30"))
	var foot:String=GUIDE[_id-6]
	if cup and not _cheers.is_empty():foot=_cheers+League.GAMES[_id-6]+" 대표 파이팅!"
	_text(c,foot,45,314,550,13,NAVY)
