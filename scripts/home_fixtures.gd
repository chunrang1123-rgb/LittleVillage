extends "res://scripts/interior_pixels.gd"
## House fittings use a native pixel canvas per design. Only the stove and
## television animate. Their eight frames live with the viewing panel.
const SIZES:={
	"up":Vector2i(66,52),"down":Vector2i(66,52),
	"tv":Vector2i(50,40),"cook":Vector2i(58,43),
	"exit":Vector2i(66,22),"jars":Vector2i(68,43),
	"cellar":Vector2i(76,48),"study":Vector2i(78,55),
	"window":Vector2i(60,28)}
const WALNUT:=0x83422e
const CHESTNUT:=0xb66a3c
const BEECH:=0xe6a05b
const JADE:=0x31645a

static func paint(c:CanvasItem,kind:String,box:Rect2,t:float)->void:
	if not SIZES.has(kind):return
	if not c.has_meta(&"home_fixtures"):c.set_meta(&"home_fixtures",{})
	var cache:Dictionary=c.get_meta(&"home_fixtures")
	var frame:=posmod(floori(t*5.0),8) if kind in ["tv","cook"] else 0
	var key:=kind+str(frame)
	if not cache.has(key):
		cache[key]=ImageTexture.create_from_image(new().bake(kind,frame))
	c.draw_texture_rect(cache[key],box,false)

func bake(kind:String,frame:=0)->Image:
	var size:Vector2i=SIZES[kind]
	new_image(size.x,size.y,1035)
	match kind:
		"up","down":_stair(kind=="up")
		"tv":_television(frame)
		"cook":_range(frame)
		"exit":_threshold()
		"jars":_onggi()
		"cellar":_pantry()
		"study":_study()
		"window":_window()
	return im

func _stair(ascending:bool)->void:
	# The lower stair sinks into cool shadows, the higher one catches daylight.
	oval(33,47,32,4,0x301824,92)
	panel(5,3,56,45,DARK,INK)
	r(7,4,52,2,BEECH)
	r(8,6,50,40,0x2b202a)
	var treads:=[0x312436,0x483043,0x643d44,0x885040,0xac633d,0xd98b50,0xefaf69]
	var lips:=[0x523545,0x694356,0x8e5852,0xb67252,0xd78f59,0xf6b870,0xffdc94]
	for i in 7:
		var y:=6+6*i
		var x:=15-i
		var band:=6-i/3 if ascending else i
		r(x-1,y,68-2*x,6,DARK)
		r(x,y,66-2*x,4,treads[band])
		r(x,y+3,66-2*x,1,lips[band])
		r(x,y+4,66-2*x,1,WALNUT if ascending else treads[maxi(0,i-2)])
		r(x+1,y+1,3,2,INK)
		r(62-x,y+1,3,2,INK)
		r(x+4+i%3*5,y+1,6,1,lips[band])
		if i%2:r(51-x,y,1,3,INK)
	# Turned newel posts with bronze caps, joined by twin handrails.
	for side in 2:
		for i in 38:
			var a:=9-i/6 if side==0 else 52+i/6
			r(a,3+i,5,1,DARK)
			r(a+1,3+i,3,1,CHESTNUT)
			r(a+1,3+i,1,1,BRASS)
		for j in 3:
			var x:=8-3*j if side==0 else 51+3*j
			var y:=1+16*j
			var h:=11+j*3
			panel(x,y+2,7,h,DARK,WALNUT)
			r(x+1,y+3,2,h-2,BEECH)
			panel(x-1,y+h-2,9,4,DARK,CHESTNUT)
			panel(x-1,y+1,9,5,DARK,CHESTNUT)
			r(x,y+2,7,1,BRASS)
			r(x+1,y,5,2,DARK)
			r(x+2,y+1,3,1,GOLD)
	# A floor inlay remains readable even against pale floorboards.
	var cy:=24
	var dy:=-1 if ascending else 1
	for x in range(-8,9):
		var y:=cy+dy*(9-absi(x))
		r(31+x,y-3,4,8,DARK)
	r(28,cy-8,10,18,DARK)
	var ink:=0xffdd80 if ascending else 0x8ce3d2
	for x in range(-7,8):
		var y:=cy+dy*(9-absi(x))
		r(32+x,y-2,2,5,ink)
	r(30,cy-7,6,15,ink)
	r(31,cy-6,1,12,PEARL)

func _television(frame:int)->void:
	oval(25,37,24,2,0x38232a,100)
	for x in [5,39]:panel(x,32,6,6,DARK,WALNUT)
	# Bunny ears, bevelled wooden case and a small interval signal.
	line(16,1,21,6,INK)
	line(31,0,25,6,INK)
	bevel(18,4,10,5,DARK)
	bevel(1,6,48,29,DARK)
	bevel(2,7,46,26,WALNUT)
	r(4,7,42,1,BEECH)
	r(3,9,44,2,CHESTNUT)
	bevel(4,10,33,22,INK)
	bevel(5,11,31,20,0x162d37)
	bevel(6,12,29,17,0x63bbbf)
	r(7,18,27,8,0xf4c380)
	oval(26,18,3,3,0xffea9f)
	var cloud:int=[0,1,2,3,4,3,2,1][frame]
	r(9+cloud,15,8,1,PEARL)
	r(11+cloud,14,3,1,PEARL)
	for x in range(7,34):
		var y:=mini(19+absi(x-15)/2,21+absi(x-31)/2)
		r(x,y,1,27-y,0x417788)
		y=mini(24,20+absi(x-8))
		r(x,y,1,28-y,0x1d4f52)
	r(8,26,25,2,0x74b2b5)
	r(23+cloud/2,26,5,1,PEARL)
	r(8,14,1,4,0xbbebec)
	for y in [14,21]:
		oval(42,y,3,3,DARK)
		oval(42,y,2,2,0xceb587)
		line(42,y,43,y-1,INK)
	for y in [25,27,29]:r(39,y,7,1,DARK)
	r(40,31,2,1,0x99f790)

func _range(frame:int)->void:
	oval(29,39,28,3,0x301824,93)
	panel(3,20,52,20,DARK,WALNUT)
	for x in [5,30]:
		panel(x,26,23,12,DARK,JADE)
		r(x+2,28,19,8,0x488573)
		r(x+2,28,19,1,0x87ae8f)
		r(x+8,29,7,2,INK)
		r(x+8,29,7,1,BRASS)
	panel(1,17,56,10,DARK,0xc29f7b)
	r(2,18,54,5,0xffe5b6)
	r(3,24,52,1,0x87654e)
	panel(4,18,26,7,DARK,0x636775)
	r(6,19,22,2,0x272437)
	for x in [9,23]:
		r(x,22,3,2,INK)
		r(x,22,2,1,PEARL)
	for x in [11,15,19,23]:
		r(x,20,2,1,0x76d2fc if (x+frame)%3 else 0xffb968)
	# Iron cauldron and a wisp of steam curling above its lid.
	bevel(7,11,20,9,DARK)
	r(5,12,24,2,INK)
	r(9,14,16,4,0x484352)
	r(10,14,2,3,0x8c8390)
	oval(17,11,10,2,0x25202d)
	oval(17,10,9,2,0x777785)
	r(11,9,6,1,0xd7cfb6)
	r(15,7,4,3,DARK)
	r(15,7,3,1,0xb4a38e)
	for off in [0,4]:
		var u:int=(frame+off)%8
		var x:int=13+off*2+roundi(sin(u*.9))
		r(x,7-u,2,1,PEARL,220-u*17)
		r(x+1,6-u/2,1,1,PEARL,167)
	for x in [35,42]:
		panel(x,10,5,9,DARK,0xa43830 if x==35 else 0xce8634)
		r(x+1,12,3,3,PEARL)
		r(x+1,8,3,2,INK)
		r(x+1,8,3,1,BRASS)
	oval(46,21,8,2,INK)
	oval(46,20,8,2,PEARL)
	for x in [42,46,49]:
		oval(x,19,2,1,0xe68142)
		line(x,18,x+2,16,JADE)

func _threshold()->void:
	panel(0,0,66,7,DARK,CHESTNUT)
	r(1,1,64,2,BEECH)
	r(3,1,60,1,BRASS)
	for x in [2,33]:
		panel(x,6,31,16,0x584546,0x948579)
		r(x+1,7,29,11,0xbaad99)
		r(x+2,8,27,1,0xe3cfae)
		r(x+4,16,3,1,0x9a8571)
	# Woven rush mat and two pairs of slippers pointing to the garden.
	panel(19,5,28,15,INK,JADE)
	r(22,6,22,13,0xe7be79)
	for x in range(23,44,3):r(x,7,1,11,0xc99862)
	for y in [7,17]:r(22,y,22,1,WALNUT)
	for i in 3:r(27+i*2,10+i*2,12-4*i,2,JADE)
	for x in [5,11,49,55]:
		bevel(x,8,6,10,DARK)
		bevel(x+1,9,4,8,PEARL if x<19 else 0x784437)
		r(x+2,10,2,3,0x806055 if x<19 else DARK)
		r(x+1,13,4,1,BRASS)

func _onggi()->void:
	oval(34,38,33,4,0x362134,95)
	panel(3,30,62,10,INK,WALNUT)
	r(4,31,60,5,0xc6874c)
	for i in 45:
		var x:=rng.randi_range(5,60)
		var y:=rng.randi_range(32,36)
		line(x,y,x+3,y-1,0xf3c87d)
	for spec in [[33,32,14],[14,36,11],[53,37,10]]:
		var x:int=spec[0]
		var w:int=spec[2]
		var y:int=spec[1]-w
		oval(x,y,w,w,DARK)
		oval(x,y-1,w-1,w-2,0x593026)
		oval(x-2,y-2,w-4,w-4,0x79412d)
		r(x-w+3,y-1,2,4,0xb47748)
		r(x-w+4,y-3,2,2,0xffd18b)
		for k in [-3,0,3]:
			line(x+k-1,y+2,x+k,y+3,0xc58b5d)
			line(x+k,y+3,x+k+2,y+1,0xc58b5d)
		var z:=y-w+2
		oval(x,z,w-2,4,DARK)
		oval(x,z-1,w-3,3,0x8d5238)
		oval(x,z-2,w-4,2,0x58352c)
		r(x-w+5,z-3,w-4,1,0xe19b61)

func _pantry()->void:
	oval(38,43,37,4,0x37232a,85)
	for spec in [[6,8,32,0],[39,6,30,1],[20,25,36,2]]:
		var x:int=spec[0]
		var y:int=spec[1]
		var w:int=spec[2]
		var id:int=spec[3]
		panel(x,y,w,21,DARK,WALNUT)
		r(x+2,y+2,w-4,9,INK)
		for j in 2:
			for i in 4:
				var ax:=x+5+i*(w-8)/4+j
				var ay:=y+1+j*6+rng.randi_range(0,2)
				oval(ax,ay,4,4,INK)
				oval(ax,ay,3,3,[0xcd5436,0x679451,0xd48e47][id])
				oval(ax-1,ay-1,2,2,[0xf28142,0xa9bd72,0xf4c277][id])
				r(ax+1,ay,1,1,WALNUT)
				if id!=2:r(ax,ay-4,2,2,JADE)
		for h in [10,15]:
			r(x+1,y+h,w-2,4,CHESTNUT)
			r(x+1,y+h,w-2,1,BEECH)
			r(x+2,y+h+2,6,1,0x985631)
		for a in [x+1,x+w-6]:
			panel(a,y+9,5,12,INK,BEECH)
			r(a+2,y+11,1,1,DARK)
			r(a+2,y+18,1,1,DARK)
		r(x+w/2-5,y+12,10,5,PEARL)
		r(x+w/2-3,y+14,6,1,WALNUT)

func _study()->void:
	oval(39,51,38,3,0x241e26,75)
	panel(2,2,54,50,DARK,WALNUT)
	r(3,3,52,2,BEECH)
	for y in [7,20,33]:
		panel(5,y,48,12,DARK,INK)
		for n in 11:
			var x:=7+n*4
			var h:=rng.randi_range(6,10)
			var top:int=y+11-h
			var tint:int=[0x548a72,0xbc543b,0xac6949,0x5e7793,0xd7ab72][rng.randi_range(0,4)]
			r(x,top,3,h,tint)
			r(x+1,top+1,1,h-3,BRASS)
			r(x,top+2,3,1,PEARL)
		r(5,y+12,48,1,BEECH)
	for x in [6,44]:panel(x,44,6,9,DARK,WALNUT)
	# Reading lamp, open pages and a small celadon cup.
	for x in [33,69]:panel(x,40,5,14,DARK,WALNUT)
	panel(29,34,47,10,DARK,CHESTNUT)
	r(30,35,45,5,BEECH)
	r(31,40,43,1,WALNUT)
	panel(36,32,18,8,WALNUT,PEARL)
	r(45,33,1,6,0xaf7544)
	for x in [38,47]:
		for y in [34,36]:r(x,y,5,1,0xb7936e)
	oval(59,38,4,1,WALNUT)
	panel(56,33,6,5,INK,0xa6c3a9)
	r(57,34,4,1,WALNUT)
	oval(67,35,6,2,INK)
	r(66,22,3,13,INK)
	r(67,22,1,12,BRASS)
	for i in 9:
		var dx:=4+i/2
		r(67-dx,16+i,2*dx+1,1,WALNUT)
		r(68-dx,16+i,2*dx-1,1,0xffd679 if i<7 else PEARL)
	r(59,25,17,1,WALNUT)
	r(66,14,3,2,INK)
	r(72,26,1,4,GOLD)
	r(71,30,3,2,BRASS)

func _window()->void:
	panel(0,0,60,28,0x393037,0x655252)
	for j in 4:
		for i in range(-1,5):
			var x:=i*15+(j%2)*7
			var start:=maxi(1,x+1)
			var w:=mini(59,x+15)-start
			r(start,j*6+1,w,5,0x97857b)
			r(start,j*6+1,w,1,0xbaa38d)
	panel(7,3,46,21,DARK,WALNUT)
	panel(9,5,42,17,INK,0x7bb7c0)
	r(10,10,40,11,0xc2e5d7)
	for x in range(10,50):
		var h:=roundi(5+2*sin(x*.45))
		r(x,21-h,1,h,0x568679)
		r(x,22-h,1,h-1,0x36605a)
	r(14,8,8,1,PEARL)
	r(17,7,3,1,PEARL)
	for x in [21,29,37]:
		r(x,5,2,17,INK)
		r(x,6,1,15,CHESTNUT)
	r(9,11,42,2,INK)
	r(9,11,42,1,BEECH)
	panel(4,22,52,5,DARK,WALNUT)
	r(5,23,50,2,BEECH)
