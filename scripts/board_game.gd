extends "res://scripts/leisure.gd"
## A small free-style omok board. One black stone then one white stone.
const N:=11
const AXES:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(1,-1)]
const ORIGIN:=Vector2(60,65)
const UNIT:=24
var board:=PackedByteArray()
var cursor:=Vector2i(5,5)
var last:=Vector2i(-1,-1)
var waiting:=0.0
var streak:=PackedVector2Array()
var result:=""

var league:=preload("res://scripts/sports_hall.gd").new()

func _finish()->void:
	if mode!="play":return
	super._finish()
	if mode=="done":league.finish(result=="내가 이겼어요!")

func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i!=10:return
	_farm=farm
	site=i
	_listen=sound_on
	_round=0
	_reset()
	show()

func _reset()->void:
	super._reset()
	league.setup(_farm,site)
	board.resize(N*N)
	board.fill(0)
	cursor=Vector2i(5,5)
	last=Vector2i(-1,-1)
	waiting=0
	streak.clear()
	result=""

func _at(p:Vector2i)->int:
	if p.x<0 or p.y<0 or p.x>=N or p.y>=N:return -1
	return board[p.y*N+p.x]

func _run(p:Vector2i,d:Vector2i,color:int)->int:
	var n:=0
	while _at(p+d*(n+1))==color:n+=1
	return n

func _value(p:Vector2i,color:int)->int:
	var total:=0
	for d in AXES:
		var up:=_run(p,d,color)
		var down:=_run(p,-d,color)
		var n:=up+down
		if n>=4:return 100000
		var ends:=int(_at(p+d*(up+1))==0)+int(_at(p-d*(down+1))==0)
		if ends>0:total+=int([0,4,42,380][n])*ends
	return total

func reply()->Vector2i:
	var best:=Vector2i(-1,-1)
	var score:=-1000
	for j in N*N:
		if board[j]:continue
		var p:=Vector2i(j%N,j/N)
		var value:=_value(p,2)*11+_value(p,1)*9+posmod(19*j+13*_day+17*_round,33)
		if league.active:
			var attack:=_value(p,2)
			var guard:=_value(p,1)
			var noise:int=[1500,700,170,33,7][league.level]
			value=attack*11+guard*(5+league.level)+posmod(19*j+13*_day+17*_round,noise)
			if league.level==4 and maxi(attack,guard)<100000:
				value-=absi(p.x-5)+absi(p.y-5)
		if value>score:
			best=p
			score=value
	return best

func _pos(p:Vector2i)->Vector2:
	return ORIGIN+Vector2(p)*UNIT

func _place(p:Vector2i,color:int)->void:
	if mode!="play" or _at(p)!=0 or color!=1+progress%2:return
	board[p.y*N+p.x]=color
	last=p
	_play(0 if color==1 else 1,true)
	progress+=1
	for d in AXES:
		var up:=_run(p,d,color)
		var down:=_run(p,-d,color)
		if up+down>=4:
			streak=PackedVector2Array([_pos(p+d*up),_pos(p-d*down)])
			result="내가 이겼어요!" if color==1 else "이웃의 승리!"
			break
	if result=="" and progress==N*N:result="빈자리가 없네요. 무승부!"
	if result!="":_finish()
	elif color==1: waiting=0.48
	queue_redraw()

func _process(delta:float)->void:
	if not visible or _away or mode!="play" or waiting<=0:return
	waiting=maxf(0,waiting-delta)
	if waiting<=0:_place(reply(),2)

func _main()->void:
	if mode=="ready":mode="play"
	elif mode!="play":close_view()
	elif waiting<=0:_place(cursor,1)
	queue_redraw()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or _away:return
	if mode=="ready" and league.handle(self,e):return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed:return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if mode=="play" and k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:
			cursor+=Vector2i(int(k in [KEY_RIGHT,KEY_D])-int(k in [KEY_LEFT,KEY_A]),int(k in [KEY_DOWN,KEY_S])-int(k in [KEY_UP,KEY_W]))
			cursor=cursor.clamp(Vector2i.ZERO,Vector2i(N-1,N-1))
			queue_redraw()
			return
	elif e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
		var q:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		var stone:=Vector2i(((q-ORIGIN)/UNIT).round())
		if mode=="play" and _at(stone)>=0:
			get_viewport().set_input_as_handled()
			cursor=stone
			if e is InputEventMouseButton:_main()
			queue_redraw()
			return
	super._input(e)

func _draw()->void:
	if not visible or _farm==null:return
	_paint_match()
	if mode in ["ready","done"]:league.draw(self,mode=="done")

func _paint_match()->void:
	if not visible or not _farm:return
	draw_rect(Rect2(0,0,640,360),Color("222733"))
	_box(Rect2(22,30,316,305),Color("854731"),9)
	_box(Rect2(29,34,302,296),Color("edbb71"),7)
	for y in range(43,322,9):
		draw_line(Vector2(37,y),Vector2(321,y+sin(y)*4),Color("773d1619"),1.5)
	for a in N:
		draw_line(_pos(Vector2i(a,0)),_pos(Vector2i(a,N-1)),Color("714327"))
		draw_line(_pos(Vector2i(0,a)),_pos(Vector2i(N-1,a)),Color("714327"))
	for dot in [Vector2i(2,2),Vector2i(2,8),Vector2i(8,2),Vector2i(8,8),Vector2i(5,5)]:
		draw_circle(_pos(dot),2.5,Color("5a3826"))
	for j in N*N:
		var value:=board[j]
		if not value:continue
		var pt:=Vector2i(j%N,j/N)
		var center:=_pos(pt)
		draw_circle(center+Vector2(1,2),11,Color("472914a9"))
		draw_circle(center,10.8,Color("14181d") if value==1 else Color("e2ddce"))
		draw_circle(center-Vector2(1,1),9.1,GOLD if value==1 and league.gear else Color("2a3040") if value==1 else Color("fffbed"))
		draw_circle(center-Vector2(3,4),2.7,Color("ffffff45"))
		if pt==last:draw_circle(center,3,Color("fc6140"))
	if mode=="play" and league.gear and waiting<=0:
		var best:=-1000
		var move:=Vector2i(5,5)
		for k in N*N:
			var p:=Vector2i(k%N,k/N)
			if _at(p)!=0:continue
			var choice:=_value(p,1)*11+_value(p,2)*9-absi(5-p.x)-absi(5-p.y)
			if choice>best:
				best=choice
				move=p
		draw_arc(_pos(move),8,0,TAU,24,Color("ce3d3a"),3)
	if mode=="play":draw_arc(_pos(cursor),11,0,TAU,28,Color("098682"),2)
	if streak.size()==2:draw_line(streak[0],streak[1],Color("eb5733"),3)
	if mode=="play":_text(league.rival+"   /   "+league.badge if league.active else "한판 당구장   /   2층 보드게임방",355,64,258,13,GOLD)
	_text("동네 오목 한 판",350,101,268,24,CREAM)
	_box(Rect2(365,122,238,38),Color("305b55"))
	var status:="먼저 다섯 알을 이으세요."
	if mode=="play":status="이웃이 생각 중이에요." if waiting>0 else "내 차례   ·   황금 돌" if league.gear else "내 차례   ·   검은 돌"
	if mode=="late":status="내일 다시 만나요."
	if mode=="done":status=result
	_text(status,365,147,238,15,CREAM)
	_text("가로, 세로, 대각선 모두 좋아요.",350,191,268,14,CREAM)
	_text("빨간 점은 마지막에 놓은 돌이에요.",350,215,268,13,CREAM)
	_text("클릭 또는 방향키와 Space",350,246,268,14,GOLD)
	_text("%d수  ·  "%progress+("20분 경과   기력 +%d   R 한 판 더"%recovery if mode=="done" else "끝까지 두면 20분 경과"),350,286,268,12,CREAM)
	_button(EXIT,"Esc 나가기",Color("764749"),CREAM)
	_button(PLAY,"Enter  시작" if mode=="ready" else "Space  돌 놓기" if mode=="play" else "Enter  마치기",GOLD,INK)
