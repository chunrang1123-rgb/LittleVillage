extends "res://scripts/interior_pixels.gd"
## A floor footprint and a separately calculated upright dimension keep
## shelving vertical and shades round when a chair turns on the grid.
const COLOURS:=[
	[0x7c482a,0xb56b3e,0xe0a965,0xe7bb77,0x9e5237,0xffe7ad],
	[0x345853,0x498a7a,0x9dc5a8,0x82bbaa,0x245454,0xe4f3d4],
	[0x773731,0xb84a38,0xe69a65,0xe47a55,0x863331,0xffd099]]
const RISE:={
	"bed":18, "wardrobe":41, "vanity":36, "blanket":0, "bench":7, "chest":10,
	"sofa":20, "armchair":20, "low_table":6, "bookcase":39, "desk":16, "tv":34,
	"sink":23, "island":19, "fridge":43, "dining":17, "stove":17, "cabinet":33,
	"bath":13, "basin":20, "sauna":23, "tea":16, "screen":34, "fireplace":27,
	"lamp":26, "plant":26, "vase":15, "bonsai":23, "rug":0, "gramophone":24}
var w:int
var h:int
var cx:int
var side:bool
var back:bool
var dark:int
var mid:int
var honey:int
var cloth:int
var fold:int
var high:int

func bake(kind:String,width:int,depth:int,turn:int,tone:int)->Image:
	w=width
	h=depth+RISE[kind]
	cx=w/2
	side=turn%2==1
	back=turn==2
	new_image(w,h,tone*275+133)
	var colors:Array=COLOURS[tone]
	dark=colors[0]
	mid=colors[1]
	honey=colors[2]
	cloth=colors[3]
	fold=colors[4]
	high=colors[5]
	oval(cx,h-6,cx-1,5,0x392631,80)
	match kind:
		"bed","blanket","rug":_textile(kind)
		"armchair","sofa":_seat()
		"wardrobe","cabinet","bookcase","screen","fridge","fireplace","tv":_wall(kind)
		"lamp","plant","vase","bonsai","gramophone":_ornament(kind)
		"bath","sauna","basin":_wash(kind)
		_:_table(kind)
	if turn==3 or (turn==2 and kind in ["plant","vase","lamp","gramophone","bonsai"]):im.flip_x()
	return im

func _textile(kind:String)->void:
	var bed:=kind=="bed"
	var rug:=kind=="rug"
	var x:=4
	var y:=14 if bed else 4
	var width:=w-x*2
	var depth:=h-y-(8 if bed else 4)
	if bed:
		panel(2,1,w-4,22,DARK,dark)
		for j in range(6,w-6,6):r(j,4,2,16,mid)
		panel(2,1,w-4,4,INK,honey)
		panel(4,h-14,w-8,10,DARK,mid)
		for k in [5,w-11]:panel(k,h-6,6,4,DARK,dark)
	bevel(x,y,width,depth,DARK)
	bevel(x+1,y+1,width-2,depth-2,fold)
	bevel(x+2,y+2,width-4,depth-5,cloth)
	for dx in [3,width-6]:
		r(x+dx,y+2,3,depth-6,fold)
		r(x+dx+1,y+3,1,depth-8,PEARL)
	for dy in [3,depth-7]:
		r(x+4,y+dy,width-8,3,fold)
		r(x+4,y+dy+1,width-8,1,high)
	for a in range(x+11,w-x-10,11):
		for b in range(y+11,y+depth-8,10):
			r(a,b,3,1,high)
			r(a+1,b-1,1,3,high)
	var center:=y+depth/2+3
	if rug:
		for a in range(5,w-4,5):
			for dy in [0,h-4]:r(a,dy,2,4,honey)
		center-=3
	for j in range(-8,9):
		var n:=8-absi(j)
		r(cx-n-2,center+j,2*n+5,1,fold)
		r(cx-n,center+j,2*n+1,1,high)
	flower(cx,center,mid)
	if not rug:
		for a in [x+5,cx+2]:
			bevel(a,y+1,cx-x-7,11,dark)
			bevel(a,y,cx-x-7,10,0xdcb88f)
			bevel(a+1,y,cx-x-9,8,PEARL)
			r(a+4,y+3,2,2,honey)
		r(x+3,y+11,width-6,3,high)
		r(x+3,y+14,width-6,1,mid)
	if side:im.rotate_90(CLOCKWISE);im.resize(w,h,Image.INTERPOLATE_NEAREST)
	elif back:im.flip_y()

func _seat()->void:
	for x in [5,w-10]:panel(x,h-8,5,6,DARK,0x884323)
	bevel(2,3,w-4,h-8,DARK)
	bevel(3,2,w-6,h-10,fold)
	var pieces:=3 if maxi(w,h)>55 else 1
	var dx:=0 if side else (w-12)/pieces
	var dy:=(h-16)/pieces if side else 0
	for j in pieces:
		var x:=6+dx*j
		var y:=4+dy*j
		var cw:=w-12 if side else dx
		var ch:=dy if side else h-15
		bevel(x,y,cw-1,ch,mid)
		bevel(x+1,y,cw-3,ch-2,cloth)
		r(x+3,y+2,cw-7,2,high)
		if side:r(x+7,y+4,1,ch-6,fold)
		else:r(x+1,y+16,cw-3,2,fold)
		if j!=1:
			var px:=x+cw/2-6
			bevel(px,y+6,13,13,dark)
			bevel(px+1,y+5,11,12,high)
			flower(px+6,y+11,mid)
	if side:
		for k in [5,h-19]:bevel(3,k,w-6,10,cloth)
		bevel(3,6,8,h-14,fold)
	else:
		for k in [3,w-10]:
			bevel(k,15,7,h-24,cloth)
			r(k+1,17,5,3,high)
	if back:
		bevel(3,8,w-6,h-15,mid)
		r(5,10,w-10,3,cloth)
		for k in range(11,w-5,13):r(k,14,1,h-24,fold)

func _wall(kind:String)->void:
	var cap:=minf(h*.43,27.0) if side else 7.0
	var y:=int(cap)+1
	var bottom:=h-7
	var depth:=bottom-y
	var body:=dark if kind!="fridge" else 0x57565c
	for x in [5,w-10]:panel(x,h-9,5,7,INK,body)
	panel(3,4,w-6,h-7,DARK,body)
	panel(2,1,w-4,y,INK,honey if kind!="fridge" else 0xb8b9b5)
	if back:
		for j in range(8,w-5,8):r(j,y+1,2,depth,mid)
		for j in [y+4,bottom-8]:r(4,j,w-8,3,honey)
		return
	match kind:
		"screen":
			for j in (2 if side else 4):
				var a:=4+j*(w-8)/(2 if side else 4)
				var b:=(w-8)/(2 if side else 4)
				panel(a,y-3,b,depth+5,DARK,honey)
				r(a+2,y,b-4,depth-1,PEARL)
				for n in range(b-5):
					var z:=roundi(depth*.4+5*sin((a+n)*.17))
					r(a+n+2,bottom-z-1,1,z,0x91ad99)
					r(a+n+2,bottom-z/2-1,1,z/2,0x4b7162)
				if j==1:oval(a+b/2,y+9,4,4,0xcb5640)
		"fridge":
			for a in [5,cx]:panel(a,y,cx-5,depth-14,INK,0xd2d6cd if a==5 else cloth)
			panel(5,bottom-14,w-10,15,INK,0x919b9b)
			for k in [-3,1]:r(cx+k,y+7,2,depth-26,0x515965)
			r(7,y+3,5,3,0x45595a)
			r(11,bottom-11,w-22,2,0xebe3ce)
		"tv":
			panel(3,3,w-6,h-14,0x2e2027,0x142939)
			for j in range(5,w-5):
				var hh:=roundi(7+3*sin(.23*j))
				r(j,h-14-hh,1,hh,0x316068)
			line(7,11,21,4,0x2e4557,2)
			oval(w-13,14,4,4,BRASS)
			r(cx,h-12,2,1,0xd17736)
			r(5,h-7,w-10,2,honey)
		"fireplace":
			panel(4,y,w-8,depth,0x403939,0x927966)
			for j in range(0,depth-4,6):
				r(4,y+j,w-8,1,0x574a40)
				r(6+(j%4)*2,y+j,1,6,0x54443a)
			panel(10,y+7,w-20,depth-8,BRASS,0x361e26)
			for i in range(12,w-12,3):
				var q:=rng.randi_range(3,depth-12)
				r(i,bottom-q-2,2,q,0xe95622)
				r(i,bottom-q/2-2,3,q/2,0xffcd43)
			panel(2,y-3,w-4,5,INK,honey)
			r(5,bottom,w-10,3,0xd5c5b5)
		"bookcase","cabinet":
			var rows:=3 if kind=="bookcase" else 2
			for row in rows:
				var b:=y+depth*row/rows
				var z:=depth/rows
				r(6,b+1,w-12,z-2,INK)
				if kind=="bookcase":
					for a in range(8,w-11,5):
						var size:=rng.randi_range(7,z-3)
						if (a+row)%7==0:continue
						r(a,b+z-size-1,4,size,[0x49716b,0xdf9961,0xaf503d,0x7a8582,0xf2d9a5][rng.randi_range(0,4)])
						r(a,b+z-size+1,4,1,BRASS)
				else:
					for a in range(14,w-10,17):jar(a,b+z-2,12,PEARL,0x92aa9d)
				r(5,b+z-1,w-10,1,honey)
			r(cx-1,y,2,depth,mid)
		_:
			for a in [5,cx]:
				panel(a,y,cx-5,depth,INK,mid)
				panel(a+3,y+3,cx-11,depth-7,honey,dark)
			for k in [-4,2]:
				r(cx+k,y+depth/2-3,2,6,BRASS)
				r(cx+k,y+depth/2+2,2,2,GOLD)
			for k in [5,w-12]:
				for b in [y+3,bottom-5]:r(k,b,7,2,GOLD)


func _drawer(x:int,y:int,width:int,depth:int)->void:
	panel(x,y,width,depth,INK,mid)
	r(x+2,y+1,width-4,1,honey)
	r(x+width/2-2,y+depth/2,6,2,INK)
	r(x+width/2-3,y+depth/2-1,6,2,BRASS)

func _tap(x:int,y:int)->void:
	r(x-1,y-9,4,11,0x414247)
	r(x-5,y-11,7,4,0x414247)
	r(x-6,y-10,3,5,0x414247)
	r(x,y-9,2,10,0xb6d9d3)
	r(x-4,y-10,5,2,0xfff4d6)
	r(x-5,y-9,1,4,0xc2d2cf)

func _table(kind:String)->void:
	var stone:=kind in ["sink","island","stove"]
	var kitchen:=stone or kind=="chest"
	var y:int={"vanity":28,"tea":11,"desk":8,"stove":7,"island":9,"dining":10,"sink":12,"low_table":5}.get(kind,3)
	var edge:=h-(19 if kitchen else (21 if kind=="dining" else 14))
	if kind=="bench":edge=h-16
	if kind=="chest":edge=12
	var top:=0xe8dfc9 if stone else honey
	var hi:=0xfff8e1 if stone else high
	var stain:=0xc7bca8 if stone else mid
	for x in [5,w-11]:
		panel(x,edge-2,6,h-edge-1,DARK,dark)
		r(x+1,edge,1,h-edge-4,honey)
	if kitchen or kind=="vanity":
		panel(4,edge,w-8,h-edge-4,DARK,dark)
		var count:=maxi(1,(w-5)/21)
		var dw:=(w-10)/count
		for n in count:_drawer(5+dw*n,edge+1,dw,h-edge-6)
	elif kind=="desk":
		_drawer(w-22,edge,17,10)
	if kind=="vanity":
		panel(cx-10,6,20,26,INK,dark)
		oval(cx,16,15,16,DARK)
		oval(cx,16,14,15,BRASS)
		oval(cx,16,12,13,0x6b6356)
		oval(cx,15,11,12,0x91b7ba)
		line(cx-7,15,cx+2,6,0xfdf4dd,2)
		line(cx-7,20,cx+5,8,0xd7e3d5)
		if not side:
			for x in [13,w-15]:
				panel(x-2,20,5,12,INK,dark)
				oval(x,17,6,5,0x955837)
				oval(x,17,5,4,BRASS)
				oval(x,16,4,3,PEARL)
	if kind=="dining":
		for a in [12,w-26]:
			panel(a,3,14,16,INK,dark)
			r(a+2,6,10,4,cloth)
	panel(2,y,w-4,edge-y+4,DARK,stain)
	panel(2,y,w-4,edge-y+1,INK,top)
	r(4,y+1,w-8,1,hi)
	for j in range(3,edge-y-1,5):
		var p:=rng.randi_range(5,w-16)
		r(p,y+j,10,1,stain)
		r(p+4,y+j-1,6,1,hi)
	if kind=="chest":
		if side:
			panel(6,2,22,8,INK,mid)
			r(8,3,18,2,honey)
		for k in [5,w-8]:
			panel(k,5,4,22,DARK,0x674134)
			for ty in [7,22]:r(k+1,ty,2,2,GOLD)
		panel(cx-3,edge,7,8,DARK,GOLD)
		r(cx,edge+2,1,4,INK)
	elif kind=="sink":
		panel(6,y+3,w-12 if side else 34,edge-y-4,0x69605a,0xafbabb)
		r(7,y+5,(w-14 if side else 32),3,0x7c8d8d)
		oval(14,edge-6,2,1,0x52493f)
		_tap(20,y+4)
		if not side:
			for x in range(45,w-6,4):r(x,y+4,2,10,0xabaaa5)
	elif kind=="stove":
		panel(5,y+2,w-10,edge-y-3,DARK,0x45464c)
		for a in ([cx] if side else [17,w-18]):
			oval(a,y+9,10,6,0x232a35)
			oval(a,y+9,7,4,0x73869c)
			oval(a,y+9,5,3,0x34353b)
		var ax:=cx if side else 17
		r(ax-12,y+6,25,2,DARK)
		bevel(ax-8,y+4,17,8,DARK)
		r(ax-7,y+5,14,4,0x746964)
		oval(ax,y+4,8,3,0xaaa198)
		panel(ax-2,y,5,4,DARK,0x73645b)
	elif kind=="island":
		var px:=cx if side else 25
		oval(px,y+9,11,5,0x74513b)
		for j in 5:
			oval(px+j*4-8,y+4+j%2*3,3,3,[0xd45f3d,0xb3bd47,0xf5aa37][j%3])
			r(px+j*4-9,y+2+j%2*3,2,1,PEARL)
		if not side:
			r(w-39,y+3,27,11,0xc4956b)
			jar(w-20,y+11,15,0x8fbbac,0x39675a)
	elif kind=="dining":
		r(cx-6,y+1,12,edge-y-1,fold)
		r(cx-4,y+1,8,edge-y-1,cloth)
		for a in [19,w-20]:
			oval(a,y+14,8,5,INK)
			oval(a,y+13,7,5,PEARL)
			oval(a,y+13,5,3,0xe8c48d)
			for k in [0,2]:r(a+9+k,y+9,1,11,dark)
			bevel(a-10,edge+3,21,11,dark)
			bevel(a-8,edge+4,17,9,cloth)
			panel(a-10,edge+10,21,5,INK,mid)
		if side:
			panel(5,y+5,11,24,INK,mid)
			panel(w-15,y+5,11,24,INK,mid)
			r(6,y+7,7,20,cloth)
			r(w-14,y+7,7,20,cloth)
		jar(cx,y+16,12,0xc15840,0x8a3529)
		for j in 3:flower(cx-4+4*j,y+j%2*3,PEARL)
	elif kind=="tea":
		var py:=y+9
		oval(cx,py,10,6,dark)
		oval(cx,py-2,8,5,0x4a7e70)
		oval(cx,py-5,7,4,0x98bca5)
		oval(cx,py-7,2,1,GOLD)
		line(cx-8,py-3,cx-12,py-6,0x426d66,2)
		for px in ([cx] if side else [14,w-14]):
			var ty:=py+16 if side else py
			r(px-4,ty-2,8,5,PEARL)
			oval(px,ty-3,4,2,PEARL)
			oval(px,ty-3,3,1,0xad6723)
	elif kind=="desk":
		panel(7,y+3,20,14,0x976642,PEARL)
		r(16,y+4,1,12,stain)
		for a in 3:r(9,y+6+a*3,5,1,stain)
		if not side:
			for a in 4:r(w-26,y+12-3*a,17,3,[mid,fold,0x45665d,0xb35a35][a])
	elif kind=="bench":
		for a in range(4,edge-y-2,5):r(4,y+a,w-8,1,mid)
		r(6,edge+7,w-12,3,dark)
	elif kind=="vanity":
		for i in 2:
			panel(6+i*7,y+1-3*i,6,9+3*i,DARK,0xab6152 if i==0 else 0x699b90)
			r(7+i*7,y-3*i,4,3,BRASS)
	if back:
		r(5,edge+3,w-10,3,dark)
		r(5,edge+3,w-10,1,BRASS)
		im.flip_x()

func _wash(kind:String)->void:
	var warm:=kind=="sauna"
	var y:=5 if warm else 11
	var high_edge:=h-13
	var lower:=dark if warm else (0x865d40 if kind=="bath" else 0x87796c)
	var facing:=honey if warm else (0xe8bf80 if kind=="bath" else 0xe9e4d5)
	if kind=="basin":
		panel(7,20,w-14,h-23,INK,mid)
		_drawer(8,24,w-16,14)
	else:
		bevel(3,y,w-6,h-y-3,INK)
		bevel(4,y,w-8,h-y-5,lower)
		if warm:
			for j in range(6,w-6,6):r(j,high_edge,4,9,mid)
			r(4,high_edge+4,w-8,2,INK)
		else:
			r(7,high_edge,w-14,7,0xc2b6a5)
			r(7,high_edge+1,w-15,2,cloth)
	bevel(2,y,w-4,high_edge-y+1,DARK)
	bevel(3,y+1,w-6,high_edge-y-1,facing)
	bevel(6,y+3,w-12,high_edge-y-5,lower)
	bevel(7,y+5,w-14,high_edge-y-8,0x619991)
	r(9,y+5,w-18,2,0x427d80)
	for j in (5 if kind=="basin" else 15):
		r(rng.randi_range(8,w-16),rng.randi_range(y+8,high_edge-4),5,1,0xc2e1cc)
	if warm:
		for x in [11,18,25]:r(x,y+2,5,high_edge-y-3,honey)
		oval(18,y+21,6,5,INK)
		oval(18,y+19,6,5,mid)
		oval(18,y+19,4,3,dark)
		for x in [37,50]:
			for j in 13:r(x+roundi(sin(j*.52)),y+9-j,2,1,PEARL)
	else:
		_tap(11,y+3)
		if kind=="bath":
			for j in 4:flower(21+j*9,y+10+(j*7)%20,0xffecd9 if j%2 else 0xea9c9c)
			bevel(w-21,y+1,13,high_edge-y-2,cloth)
			r(w-19,y+4,9,3,PEARL)
	if side:
		if warm:
			panel(12,high_edge-12,w-24,9,DARK,mid)
			r(15,high_edge-10,w-30,2,honey)
		else:_tap(w-7,high_edge-2)
	if back:im.flip_x()

func _ornament(kind:String)->void:
	var y:=h-6
	match kind:
		"lamp":
			oval(cx,y,10,3,DARK)
			oval(cx,y-1,8,2,mid)
			panel(cx-2,23,5,y-23,INK,honey)
			for i in 4:oval(cx,17,16-i,16-i,0xffb047,22+i*16)
			bevel(7,4,22,26,DARK)
			bevel(8,5,20,24,0xf8b758)
			bevel(10,6,16,22,0xffe694)
			r(12,8,12,17,0xfffbd7)
			for dx in [8,14,21,27]:r(dx,5,1,24,dark)
			for dy in [5,27]:r(7,dy,22,2,mid)
			r(11,3,14,2,dark)
			r(20,30,2,7,BRASS)
			r(19,35,4,3,mid)
		"vase":
			oval(cx,y,13,3,dark)
			jar(cx,y,32,0xfff7ed,0xc4bead)
			r(cx-10,y-8,19,2,mid)
			line(cx-5,y-9,cx+4,y-17,0x37665b)
			flower(cx+4,y-17,fold)
		"bonsai":
			panel(5,y-8,26,8,INK,dark)
			r(6,y-7,24,2,honey)
			oval(cx,y-8,13,3,INK)
			line(16,y-9,22,24,INK,4)
			line(22,24,13,15,dark,4)
			line(14,15,20,7,INK,3)
			line(17,24,8,21,INK,2)
			for pos in [Vector2i(18,7),Vector2i(26,17),Vector2i(9,21),Vector2i(12,12)]:
				oval(pos.x,pos.y,8,4,0x194735)
				oval(pos.x-1,pos.y-2,7,3,0x37754b)
				oval(pos.x-2,pos.y-4,4,1,0x86a353)
		"plant":
			for j in 7:
				var x:=5+j*4
				var top:=7+absi(3-j)*4+4*(j%2)
				line(cx-1,30,x,top,0x28533b,2)
				oval(x,top,4,6,0x28533b)
				oval(x,top-2,4,5,0x649543 if j%2 else 0x387447)
				r(x-2,top-4,2,4,0x9cb659)
			panel(10,29,16,y-28,INK,mid)
			r(12,31,4,11,honey)
			panel(8,28,20,5,dark,cloth)
		"gramophone":
			panel(4,30,28,13,DARK,dark)
			_drawer(6,32,24,9)
			oval(cx,30,14,4,INK)
			oval(cx,29,6,2,honey)
			line(24,29,30,21,GOLD,4)
			line(30,21,19,12,GOLD,5)
			oval(14,14,12,12,INK)
			oval(14,14,11,11,BRASS)
			oval(15,15,8,9,GOLD)
			oval(19,17,4,5,0xa45d2b)
			oval(21,17,2,3,INK)
	if side:
		# Oblique pedestal, the narrow face of the stand is visible.
		im.resize(27,h,Image.INTERPOLATE_NEAREST)
		var compact:=im
		im=Image.create(w,h,false,Image.FORMAT_RGBA8)
		oval(cx,h-5,13,4,DARK)
		oval(cx,h-6,12,3,honey)
		im.blend_rect(compact,compact.get_used_rect(),compact.get_used_rect().position+Vector2i(3,0))
