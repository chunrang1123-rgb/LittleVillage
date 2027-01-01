extends "res://scripts/room_plan.gd"
const Tales=preload("res://scripts/porch_stories.gd")

const Tools=preload("res://scripts/household_tools.gd")
# One footpoint determines the host, conversation mark, collision and approach.
# Rice cakes and sewing happen by the work bench, the miller tends the
# mixing bowl, and the photographer sorts film under the central window.
const HOSTS:=[
	Vector2(140,184),Vector2(364,148),Vector2(464,180),Vector2(492,184),
	Vector2(272,148),Vector2(196,192),Vector2(124,184),Vector2(496,188),
	Vector2(376,160),Vector2(256,160),Vector2(480,184),Vector2(368,160),
	Vector2(184,192),Vector2(224,172),Vector2(176,180),Vector2(400,176)]
# The 13 hosts each use a different part of their house for their work.
# Object ids 0..15 refer to the homely atlas. Larger ids are Tools. Every prop shares the room path grid.
const AT_HOME:=[
	[[Tools.RICE,74,145,96],[6,169,139,60],[11,246,130,54],[1,522,144,93],[3,590,159,60],[5,139,279,85],[10,540,275,80]],
	[[6,76,150,86],[11,209,148,79],[4,529,151,87],[14,586,148,62],[11,70,275,61],[10,205,279,88],[0,519,290,81]],
	[[2,98,133,85],[4,549,163,81],[11,456,155,58],[5,213,266,82],[6,85,276,73],[3,527,285,75]],
	[[Tools.BATTER,548,149,91],[6,403,128,59],[Tools.MILL,69,151,88],[14,141,152,60],[5,541,284,83],[11,90,284,69]],
	[[2,95,147,99],[1,173,133,65],[11,455,164,62],[11,578,138,54],[10,151,279,97],[0,477,285,95]],
	[[11,86,152,95],[11,183,143,68],[11,540,141,66],[10,108,268,88],[11,186,280,51],[5,513,286,94]],
	[[14,131,157,91],[11,57,139,60],[6,250,134,59],[3,552,139,75],[10,86,283,75],[11,175,266,56],[5,511,285,81]],
	[[4,67,142,71],[4,136,141,55],[Tools.CUPBOARD,208,147,75],[6,488,141,69],[Tools.CUPBOARD,565,143,80],[4,178,284,59],[5,518,282,86]],
	[[11,84,155,79],[11,171,139,71],[1,420,130,70],[10,500,149,80],[11,588,149,56],[10,111,266,84],[11,166,283,47],[3,546,274,65]],
	[[14,74,150,91],[14,147,150,87],[6,242,143,68],[0,557,148,94],[11,73,268,58],[5,216,274,79],[2,510,263,78]],
	[[15,76,157,91],[15,155,157,91],[15,223,153,68],[6,490,149,81],[1,569,141,83],[4,78,262,67],[11,180,284,65],[5,462,284,92]],
	[[1,92,146,92],[15,230,145,74],[11,481,140,66],[11,585,152,70],[10,100,282,86],[14,505,267,75],[11,581,279,55]],
	[[1,78,145,87],[3,160,153,73],[3,233,154,71],[2,529,137,70],[3,590,156,50],[10,157,280,92],[0,540,289,109]]
]
const SPLIT:=[[209,446],[165,426],[156,398],[185,456],[223,389],[236,428],[195,463],[255,422],[218,459],[190,458],[255,403],[180,405],[269,455]]

func configure(i:int)->void:
	site=i
	ready=false
	talked=false
	guest=HOSTS[i]
	left=184+16*((site*5)%3)
	right=440+16*((site+1)%3)
	shapes.clear()
	furniture.clear()
	if i<13:
		left=SPLIT[i][0]
		right=SPLIT[i][1]
		for x in [left,right]:
			if not Decor.divider(i,x==left):continue
			shapes.append(Rect2(x-16,70,32,117))
			shapes.append(Rect2(x-16,239,32,82))
		for prop in AT_HOME[i]:_add(prop[0],prop[1],prop[2],prop[3])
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
	furniture.append([-1,int(guest.x),int(guest.y),52])
	shapes.append(Rect2(guest-Vector2(20,17),Vector2(40,25)))
	furniture.sort_custom(func(a,b):return a[2]<b[2])

func service_point()->Vector2:
	return guest+Vector2(0,52)

func service_hit(point:Vector2)->bool:
	return Rect2(guest-Vector2(28,78),Vector2(56,84)).has_point(point)

func free_at(p:Vector2)->bool:
	if site<13 and left<p.x and p.x<right and p.y<136:return false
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
	if site<13: Decor.room(c,site,left,right,Color("aa6b3f"),true)
	else: _open_air(c,tone)
	if site<13:
		if site not in [2,4,6]:Art.sprite(c,"homely",8,Rect2(274,40,92,58))
		var cushion:=Rect2(guest-Vector2(33,18),Vector2(66,29))
		var cloth:=Color(["984938","43636a","617444","ab5939"][site%4])
		c.draw_rect(cushion,cloth.darkened(.3))
		c.draw_rect(cushion.grow(-2),Color("e8b479"))
		c.draw_rect(cushion.grow(-4),cloth)
	var placed:=false
	for obj in furniture:
		var w:int=obj[3]
		var x:int=obj[1]
		var y:int=obj[2]
		if not placed and p.y<y-4:
			_person(c,p,d,m,f)
			placed=true
		if obj[0]<0:
			Art.sprite(c,"neighbors",Tales.ROOMS[site][2],Rect2(x-28,y-57,56,57),Color.WHITE,true,p.x<guest.x-28)
			Cue.draw(c,guest-Vector2(0,69),"..." if talked else "?")
		elif site>=13:Art.sprite(c,"homely",obj[0],Rect2(x-w/2,y-w,w,w))
		elif obj[0]>=Tools.RICE:Tools.draw(c,obj[0],x,y,w)
		else:
			Decor.prop(c,32+obj[0],x,y,w,p)
			if obj[0]==10 and site in [5,8,11,12]:Decor.craft(c,site,x,y)
	if not placed: _person(c,p,d,m,f)
	if labels:
		for i in 2:
			var x:int=left/2 if i==0 else (640+right)/2
			c._panel(Rect2(x-64,52,128,22),tone.darkened(0.23))
			c.line(Tales.ROOMS[site][5+i],x-62,68,124,13,PALE,HORIZONTAL_ALIGNMENT_CENTER)
