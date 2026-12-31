extends "res://scripts/room_plan.gd"
const Tales=preload("res://scripts/porch_stories.gd")

func configure(i:int)->void:
	site=i
	ready=false
	talked=false
	guest=Vector2(320,132)
	left=184+16*((site*5)%3)
	right=440+16*((site+1)%3)
	shapes.clear()
	furniture.clear()
	if i<13:
		for x in [left,right]:
			shapes.append(Rect2(x-16,70,32,117))
			shapes.append(Rect2(x-16,239,32,82))
		_add([7,6,4,2,0,5,1,10,11,3,7,6,15][i],left/2,130,78)
		_add([1,0,8,4,1,2,8,6,3,2,4,1,6][i],(640+right)/2,130,84)
		_add([5,4,11,5,3,4,0,5,10,11,15,4,5][i],left/2-23,286,66)
		_add([10,3,5,11,11,6,4,0,1,3,5,2,0][i],(640+right)/2+20,283,69)
		_add(11,left+46,129,56)
		_add(3,right-48,129,54)
	elif i==15:
		for j in 4: _add(12+j,[80,200,440,560][j],144,102)
		_add(14,116,269,72)
		_add(15,530,265,81)
	else:
		for x in [76,564]:
			_add(9,x,116,76)
			_add(9,x,295,76)
		_add(10 if site==13 else 5,168,149,85)
		_add(5 if site==13 else 10,472,149,85)
		_add(11,191,278,58)
		_add(4,449,278,55)
	furniture.append([-1,320,132,52])
	shapes.append(Rect2(299,115,42,25))
	furniture.sort_custom(func(a,b):return a[2]<b[2])

func free_at(p:Vector2)->bool:
	if site<13: return super.free_at(p)
	if p.x<22 or p.x>618 or p.y<93 or p.y>305: return false
	for r in shapes:
		if r.has_point(p): return false
	return true

func hint(p:Vector2)->String:
	var row:Array=Tales.ROOMS[site]
	if p.x<left: return row[7]
	if p.x>right: return row[8]
	if p.y>285 and absf(p.x-320)<30: return "아래로 걸으면 밖으로 나가요."
	return "양옆을 둘러보거나 이웃에게 인사하세요."

func _open_air(c,tone:Color)->void:
	c.draw_rect(Rect2(5,36,630,276),DARK)
	c.draw_rect(Rect2(9,40,622,269),Color("749250"))
	for x in range(10,630,55):
		Art.sprite(c,"village_life",7,Rect2(x,36,60,56))
	var wood:=site!=15
	var tile:=Color("bf8450") if wood else Color("dcc698")
	c.draw_rect(Rect2(13,84,614,221),tile.darkened(0.32))
	for y in range(85,305,20):
		for x in range(14,626,51):
			c.draw_rect(Rect2(x,y,50,19),tile.lightened(0.023*((x+y)%7)))
			if wood: c.draw_rect(Rect2(x+6,y+5,21,1),Color("f1c985"))
	c.draw_rect(Rect2(264,290,112,20),tone.darkened(0.1))
	c.line("▼   나가는 길",265,305,110,12,PALE,HORIZONTAL_ALIGNMENT_CENTER)

func draw(c,p:Vector2,d:Vector2,m:bool,f:float,labels:bool,tone:Color)->void:
	if site<13: _floor(c,Color("aa6b3f"))
	else: _open_air(c,tone)
	if site<13:
		Art.sprite(c,"homely",8,Rect2(274,40,92,58))
		c.draw_rect(Rect2(253,108,134,52),Color("8d4d3d"))
		c.draw_rect(Rect2(255,110,130,48),Color("dc9e73"))
		c.draw_rect(Rect2(258,113,124,42),Color("984938"))
	var placed:=false
	for obj in furniture:
		var w:int=obj[3]
		var x:int=obj[1]
		var y:int=obj[2]
		if not placed and p.y<y-4:
			_person(c,p,d,m,f)
			placed=true
		if obj[0]<0:
			Art.sprite(c,"neighbors",Tales.ROOMS[site][2],Rect2(292,75,56,57))
			Cue.draw(c,Vector2(320,63),"..." if talked else "?")
		else: Art.sprite(c,"homely",obj[0],Rect2(x-w/2,y-w,w,w))
	if not placed: _person(c,p,d,m,f)
	if labels:
		for i in 2:
			var x:int=left/2 if i==0 else (640+right)/2
			c._panel(Rect2(x-64,149,128,22),tone.darkened(0.23))
			c.line(Tales.ROOMS[site][5+i],x-62,165,124,13,PALE,HORIZONTAL_ALIGNMENT_CENTER)
