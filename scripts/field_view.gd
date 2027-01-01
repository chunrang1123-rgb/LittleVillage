extends RefCounted
const Art=preload("res://scripts/minhwa_art.gd")
const Plan=preload("res://scripts/field_plan.gd")
const Yard=preload("res://scripts/courtyard.gd")
const MODES:=["밭 개간","사과","복숭아","배","빈 밭 옮기기"]
var mode:=-1
var moving:=-1
var hover:=Vector2.ZERO
var mouse:=false

func close()->void:
	mode=-1
	moving=-1
	mouse=false

func _bed(c,p:Vector2)->int:
	for i in c.state.fields.beds.size():
		if c.state.fields.snap(c._site("plot"+str(4+i)))==p:return i
	return -1

func destination(c)->Vector2:
	return c.state.fields.snap(hover if mouse and hover.distance_to(c.player)<108 else c.player)

func hint(c)->String:
	var msg:String=MODES[mode]
	if mode==4 and moving<0:msg="옮길 빈 밭 선택"
	elif mode>0 and mode<4:msg+=" 묘목 %d · 울타리 밖에 심기"%c.state.item_count("fruit_sapling")
	return "%s    F3 전환   Enter/클릭 확정   Esc 닫기"%msg

func apply(c,p:Vector2,kind:int)->void:
	if Plan.safe(c.player)!=Plan.safe(p):
		c._notify("울타리 너머예요. 남쪽 대문을 지나 가까이 가세요.")
		return
	var f=c.state
	var before:Dictionary=f.fields.snapshot()
	var sites:Dictionary=f.site_plan.snapshot()
	var text:=""
	if kind==4:
		if moving<0:
			moving=_bed(c,p)
			if moving<0 or f.crop_states[4+moving]!=0:
				moving=-1
				c._notify("개간한 밭 중 비어 있는 칸을 먼저 선택하세요.")
			else:c._notify("새 위치로 가서 Enter를 누르세요.")
			return
		text=f.fields.move_bed(f,moving,p)
	else:text=f.fields.plant(f,p,kind)
	c._notify(text)
	if f.fields.snapshot()!=before or sites!=f.site_plan.snapshot():
		c.impact.strike(p,"hoe" if kind in [0,4] else "sapling")
		close()

func input(c,event:InputEvent)->bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_F3:
			if not c.state.fields.expanded:
				c._notify("텃밭에서 첫 수확을 마치면 개간과 과수 심기가 열려요.")
				return true
			mode=(mode+1)%MODES.size()
			moving=-1
			mouse=false
			c.message_time=0
			return true
		if mode<0:return false
		match k:
			KEY_ESCAPE:close()
			KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:mouse=false
			KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_R:apply(c,destination(c),mode)
			_:close();return false
		return true
	if mode<0:return false
	if event is InputEventMouse:
		hover=c.get_global_transform_with_canvas().affine_inverse()*event.position
		mouse=true
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:close()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if hover.distance_to(c.player)>=108 or event.position.y<=60 or event.position.y>=276:c._notify("심을 자리 가까이 다가가세요.")
				else:apply(c,destination(c),mode)
		return true
	return false

func at(c,i:int)->Vector2:
	if i==39:return c._site("well")
	if i==40:return closest_shore(c.player)
	if i>=51:return c.state.fields.wild[i-51]
	return c._site("tree"+str(i-41))

func closest_shore(p:Vector2)->Vector2:
	return p.clamp(Plan.POND.position,Plan.POND.end)

func nearest(c,p:Vector2,base:int,distance:float)->int:
	var land=c.state.fields
	var inside := Yard.BASE_YARD.has_point(p)
	if inside and p.distance_to(c._site("well"))<distance:
		base=39
		distance=p.distance_to(c._site("well"))
	for i in land.trees.size():
		var pos:Vector2=c._site("tree"+str(i))
		var d:float=p.distance_to(pos)
		if d<distance and inside==Yard.BASE_YARD.has_point(pos):
			base=41+i
			distance=d
	if inside:return base
	for j in land.wild.size():
		var d:float=p.distance_to(land.wild[j])
		if d<distance:
			base=51+j
			distance=d
	if base<0 and p.distance_to(closest_shore(p))<32:return 40
	return base

func context(c,i:int)->String:
	if i==40:return "F5 낚시   ·   E 물 뜨기   ·   물조리개 %d / %d"%[c.state.fields.water,c.state.can_capacity()]
	if i==39:return "E  %s에서 물 뜨기  ·  물조리개 %d / %d"%["우물" if i==39 else "연못",c.state.fields.water,c.state.can_capacity()]
	if i>=51:return "E  장작나무 베기  ·  도끼 또는 톱"
	return c.state.fields.fruit_hint(c.state,i-41)

func use(c,i:int,tool:String)->bool:
	if i==38 and tool=="water":i=40
	if i<39:return false
	var p:=at(c,i)
	var f=c.state
	var before:Dictionary=f.fields.snapshot()
	var sites:Dictionary=f.site_plan.snapshot()
	var result:=""
	if i in [39,40]:
		if tool not in ["hand","water"]:result="물조리개를 들고 R 또는 E로 물을 뜨세요."
		else:result=f.fields.fill(f)
		tool="water"
	elif i>=51:
		if tool=="saw" and f.item_count("saw")==0:result="철물점에서 톱을 구매하세요."
		elif tool not in ["hand","axe","saw"]:result="장작나무는 도끼나 톱으로 벨 수 있어요."
		else:result=f.fields.chop(f,p)
		tool="axe"
	elif tool in ["hand","basket","sickle"]:
		result=f.fields.harvest(f,i-41)
		tool="basket"
	else:result="E로 과일을 따세요."
	c._notify(result)
	if f.fields.snapshot()!=before or sites!=f.site_plan.snapshot():
		c.facing=(p-c.player).normalized() if p!=c.player else Vector2.DOWN
		c.impact.strike(p,tool)
		if tool!="water":c.impact.pickup(p,result.get_slice(".",0))
	return true

func queue(c,entities:Array[Dictionary])->void:
	var land=c.state.fields
	for i in land.trees.size():
		var row:Dictionary=land.trees[i]
		var young:bool=row.planted>0 and c.state.day<row.planted+7
		var frame:=4 if young else (5 if c.state._season_index()==3 else (int(row.fruit) if land.ready(c.state,row) else 3))
		var pos:Vector2=c._site("tree"+str(i))
		entities.append({"player":false,"y":pos.y,"position":pos,"orchard":frame})
	for p in land.wild:entities.append({"player":false,"y":p.y,"position":p,"orchard":6})

func draw_tree(c,p:Vector2,i:int)->void:
	var size:=Vector2(48,56) if i==4 else (Vector2(76,87) if i==6 else Vector2(78,84))
	var area:=Rect2(p-Vector2(size.x/2,size.y-3),size)
	c._shadow(p,size.x*0.56)
	var tint:=Color.WHITE
	if area.has_point(c.player) and c.player.y<p.y:tint.a=0.54
	if i==6 and c.state._season_index()==3:tint=Color("c4e3ee",tint.a)
	Art.sprite(c,"orchard",i,area,tint)

func overlay(c)->void:
	if mode<0:return
	var f=c.state.fields
	var target:=destination(c)
	for x in range(-2,3):
		for y in range(-2,3):
			var p:Vector2=f.snap(c.player)+Vector2(x*48,y*48)
			if p.distance_to(c.player)>128:continue
			var ok:bool=(f.error(p,mode,c.state)=="") if mode<4 else ((_bed(c,p)>=0 and c.state.crop_states[4+_bed(c,p)]==0) if moving<0 else f.empty_for_move(c.state,moving,p))
			var beyond:=Plan.safe(p)!=Plan.safe(c.player)
			if beyond:ok=false
			var col:=Color("b6ffaf") if ok else Color("ffad96")
			var box:=Rect2(p-Vector2(21,21),Vector2(42,42))
			c.draw_rect(box,Color(col,0.34 if p==target else 0.09))
			c.draw_rect(box,Color(col,0.99 if p==target else 0.34),2 if p==target else 1)
			if p==target:
				Art.sprite(c,"orchard",10 if mode in [0,4] else mode-1,Rect2(p-Vector2(18,35),Vector2(36,36)),Color.WHITE if ok else Color("f89990aa"))
				var label:="자리 확인"
				if beyond:label="남쪽 대문으로"
				elif ok:label=MODES[mode]+(" · 안전한 마당" if Plan.safe(p) else " · 울타리 밖")
				elif mode in [1,2,3] and Plan.safe(p):label="울타리 밖에 심기"
				c._station_label(p-Vector2(0,49),label,"#"+col.to_html(),0.0)
