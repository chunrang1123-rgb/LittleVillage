extends RefCounted
## Film a short visit with normal controls at 15 fps. The ring is a replay aid.
const D = preload("res://scripts/district.gd")
const Park = preload("res://scripts/park.gd")
const NAMES := ["탁구","배드민턴","볼링","당구","오목","자유투","철봉","하늘 자전거"]
class Pointer extends Node2D:
	var held := false
	func _draw()->void:
		var ink := Color("222134ce")
		var front := Color("ffcf4a") if held else Color.WHITE
		var radius := 8.0 if held else 6.0
		draw_arc(Vector2.ZERO,radius,0,TAU,24,ink,4.0,true)
		draw_arc(Vector2.ZERO,radius,0,TAU,24,front,1.7,true)
		draw_circle(Vector2.ZERO,3.3,ink)
		draw_circle(Vector2.ZERO,2.1,front)

var pointer:Pointer
var layer:CanvasLayer

func attach(r)->void:
	layer=CanvasLayer.new()
	layer.layer=99
	r.root.add_child(layer)
	pointer=Pointer.new()
	layer.add_child(pointer)
	pointer.hide()

func detach()->void:
	pointer.hide()
	layer.queue_free()
	pointer=null
	layer=null

func mouse(r,p:Vector2,button:=-1)->void:
	var e:InputEventMouse
	if button<0:
		e=InputEventMouseMotion.new()
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if pointer.held else 0
	else:
		var b:=InputEventMouseButton.new()
		b.button_index=MOUSE_BUTTON_LEFT
		b.pressed=button==1
		pointer.held=b.pressed
		e=b
	e.position=r.area.get_global_transform_with_canvas()*p
	pointer.position=e.position
	pointer.show()
	pointer.queue_redraw()
	r.root.push_input(e,true)

func glide(r,dest:Vector2,frames:int,bow:=0.0)->void:
	var origin:Vector2=r.area.get_global_transform_with_canvas().affine_inverse()*pointer.position if pointer.visible else dest
	for k in frames:
		var t:=float(k+1)/frames
		mouse(r,origin.lerp(dest,t)+Vector2(sin(PI*t)*bow,0))
		await r.wait_frames(1)

func drag(r,start:Vector2,end:Vector2,frames:int,bow:=0.0)->void:
	await glide(r,start,7)
	mouse(r,start,1)
	await glide(r,end,frames,bow)
	mouse(r,end,0)

func play(r,activity:int)->void:
	var a=r.area
	var label:String=NAMES[activity-6]
	if not a.open_region(r.farm,"village"):
		r.verify(false,label+" 마을 진입")
		return
	attach(r)
	if activity<11:
		var site:=6 if activity<=8 else 7
		var floor_no:=activity-(6 if site==6 else 9)+1
		r.place(D.entrance(D.ARTS[site]))
		await r.wait_frames(14)
		if floor_no==1:
			await r.press(KEY_F,14)
		else:
			await r.press(KEY_E,9)
			for j in range(floor_no-1):
				await r.press(KEY_R)
				for k in 54:
					if a.lobby.level==j+2:break
					await r.wait_frames(1)
				await r.wait_frames(5)
			r.verify(a.lobby.level==floor_no and a.lobby.activity==activity,label+" 층 이동")
			await r.press(KEY_T)
			for k in 75:
				if not a.lobby.visible:break
				await r.wait_frames(1)
			await r.wait_frames(12)
		var game=a.courts if activity<=7 else a.club if activity<=9 else a.board
		r.verify(game.visible and game.site==activity,label+" 입장")
		if game.visible and game.site==activity:
			await r.press(KEY_ENTER,5)
			match activity:
				6,7:await racket(r,activity)
				8,9:await club(r,activity)
				10:await omok(r)
	else:
		r.place([Park.COURT.get_center(),Park.BARS+Vector2(0,18),Park.STEPPER+Vector2(0,18)][activity-11])
		await r.wait_frames(19)
		await r.press(KEY_E,15)
		r.verify(a.park.playing and a.park.sport==["basket","bars","step"][activity-11],label+" 시작")
		if a.park.playing:
			await outdoors(r,activity)
			r.verify(a.park.finished and a.park.score>0,label+" 완주")
	pointer.hide()
	await r.wait_frames(18)
	if a.browsing():await r.press(KEY_ESCAPE,6)
	r.verify(not a.browsing(),label+" 종료")
	detach()
	if a.visible:await r.press(KEY_ESCAPE,2)
	r.verify(not a.visible,label+" 귀가")

func racket(r,activity:int)->void:
	var g=r.area.courts
	var chosen:=-1
	var left:=false
	var right:=false
	for k in 168:
		if g.mode=="done":break
		if g.mode=="point":
			await r.wait_frames(10)
			if k>=105:break
			chosen=-1
			await r.press(KEY_ENTER)
		elif g.mode=="play" and g.receiving==0:
			var dx:float=g._goal-g._runner[0]
			if activity==6:
				if chosen!=g.rally:
					chosen=g.rally
					await glide(r,Vector2(320+151*g._goal,170 if g._runner[1]>0 else 270),4)
			else:
				if left!=(dx< -0.10):
					left=not left
					r.key(KEY_LEFT,left)
				if right!=(dx>0.10):
					right=not right
					r.key(KEY_RIGHT,right)
				if chosen!=g.rally and g.progress>0.32:
					chosen=g.rally
					await r.press(KEY_Z if g.rally==2 else KEY_X)
		elif left or right:
			r.key(KEY_LEFT,false)
			r.key(KEY_RIGHT,false)
			left=false
			right=false
		await r.wait_frames(1)
	r.key(KEY_LEFT,false)
	r.key(KEY_RIGHT,false)
	r.verify(g.score[0]>0,NAMES[activity-6]+" 득점")

func club(r,activity:int)->void:
	var g=r.area.club
	for i in (3 if activity==8 else 2):
		if g.mode=="done":break
		if activity==8:
			await drag(r,g._project(g.bodies[0]),Vector2(320,128),9,[22.0,-22.0,0.0][i])
		else:
			var flip:=1 if g.bodies[1].y>182 else -1
			if i==0:
				var aim:=Vector2(405,182-4*flip)
				await drag(r,aim,aim-Vector2(80,0),16)
			else:
				await drag(r,g.bodies[0],g.bodies[0]-Vector2(80,-4.0/3*flip),14)
		for k in 75:
			if not g.rolling:break
			await r.wait_frames(1)
		await r.wait_frames(8)
	r.verify(g.mode=="done" and g.points>=20 if activity==8 else g.points>=1,NAMES[activity-6]+" 득점")

func omok(r)->void:
	var g=r.area.board
	for i in 8:
		if g.mode=="done":break
		var best:=-1
		var move:=Vector2i(5,5)
		for j in 121:
			var cell:=Vector2i(j%11,j/11)
			if g._at(cell)!=0:continue
			var value:int=g._value(cell,1)*11+g._value(cell,2)*9-abs(cell.x-5)-abs(cell.y-5)
			if value>best:
				best=value
				move=cell
		var p:Vector2=g._pos(move)
		await glide(r,p,6)
		mouse(r,p,1)
		await r.wait_frames(2)
		mouse(r,p,0)
		await r.wait_frames(10)
	r.verify(g.progress>=7,"오목 수읽기")

func outdoors(r,activity:int)->void:
	var g=r.area.park
	match activity:
		11:
			for i in 3:
				await drag(r,Park.START,Park.START+g.assist(),13)
				await r.wait_frames(23)
		12:
			for lap in 3:
				for grip in 4:await r.press(KEY_LEFT if (grip+lap)%2==0 else KEY_RIGHT,6)
				await r.wait_frames(11)
		13:
			var pumping:=false
			for k in 150:
				if g.finished:break
				if (pumping and g.cadence>=0.64) or (not pumping and g.cadence<=0.46):
					pumping=not pumping
					r.key(KEY_UP,pumping)
				await r.wait_frames(1)
			r.key(KEY_UP,false)
