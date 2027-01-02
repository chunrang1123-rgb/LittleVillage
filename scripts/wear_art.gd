extends RefCounted
## Composable farmer sprites. A 2:1 ink grid keeps the original feet, hand,
## shoulder and head anchors. Only previously unseen poses are rasterized.
const Art = preload("res://scripts/minhwa_art.gd")
const INK = Color("352630")
const HAIR = Color("543732")
const SKIN = Color("ffd09e")
const GOLD = Color("ffce61")
const MILK = Color("fff0cc")
const SLOTS = ["hat","top","pants","shoes","gloves","accessory"]
const TOP = [
	["453446","97623a","d59a4e","fed283"],
	["63303a","b14646","f1d2ac","ffedcf"],
	["163d38","2e6551","538d56","a4ce79"],
	["742f1c","ce7522","f9b42f","fff18b"],
	["692e4c","b7405d","ef8191","ffd1b5"],
	["20223e","2b4160","3c6080","85b6cf"]]
const LEGS = [
	["252132","38344a","59576a","807f90"],
	["503339","ac745c","e8b783","ffe5ac"],
	["1e2547","303f6a","476798","78a2c6"],
	["363028","575536","858645","c4bf68"],
	["44182f","792241","aa3e55","ef7d74"],
	["172036","173648","21515d","558689"]]
const BOOT = [
	["351e22","543629","805034","bd8751"],
	["6e1b26","af3038","ec5149","ff9882"],
	["142835","213b31","43684a","a8d27c"],
	["633125","a95111","f5a02a","ffe955"],
	["361531","632654","aa4483","f797bd"],
	["331c24","4c2f2a","965a36","efc481"]]
const HAND = [
	["6f3b32","c87958","f8b782","ffdaae"],
	["482937","bd9885","ede1c2","fff8e9"],
	["183635","245544","539f65","aae990"],
	["7e2116","bf3d10","f67422","fec459"],
	["722444","c44173","ff8caf","ffdecb"],
	["172039","254377","4275bf","acdbeb"]]
const GRID := 2
const W = 72
const H = 84
static var _textures := {}
static var _heads := {}
static var _ponies := {}
var offset_y := 0
var img := Image.create_empty(W*GRID,H*GRID,false,Image.FORMAT_RGBA8)
var hat:int
var top:int
var pants:int
var shoe:int
var glove:int
var extra:int
var side:bool
var back:bool
var seated:bool
var coat:Array
var leg:Array
var boot:Array
var hand:Array

static func draw(c,p:Vector2,d:int,cycle:float,running:bool,riding:bool,look:Dictionary)->void:
	var styles := []
	for name in SLOTS:
		styles.append(clampi(int(look.get(name,0)),0,5))
	var stride := signi(roundi(cycle*1.0)) if riding else roundi(cycle*(4 if running else 3))
	var direction := 1 if d==3 else d
	var key := styles+[direction,stride,riding]
	var tex:Texture2D = _textures.get(key)
	var raster:Image
	if tex==null or not c is CanvasItem:
		var sprite = new()
		raster=sprite._compose(styles,direction,stride,riding)
		if c is CanvasItem:
			if _textures.size()>=128:
				_textures.erase(_textures.keys()[0])
			tex=ImageTexture.create_from_image(raster)
			_textures[key]=tex
	var rise := absf(cycle)*(1.45 if running else 0.65)
	if c is CanvasItem:
		var size := tex.get_size()*(0.5/GRID)
		var rect := Rect2(p-Vector2(size.x*0.5,size.y+rise),size)
		if d==3:
			rect.size.x *= -1
		c.draw_texture_rect(tex,rect,false)
	else:
		# Match the point-based QA recorder used by the stock actor.
		raster.resize(roundi(raster.get_width()/float(GRID)),roundi(raster.get_height()/float(GRID)),Image.INTERPOLATE_BILINEAR)
		var width:=raster.get_width()
		for y in range(0,raster.get_height(),2):
			for x in range(0,width,2):
				var color:=raster.get_pixel(x,y)
				if color.a>=0.5:
					var u:=floori((x-width*0.5)*0.5)
					c.draw_rect(Rect2(p+Vector2(-u if d==3 else u,(y-raster.get_height())*0.5-roundi(rise)),Vector2.ONE),color)

func _palette(ramp:Array)->Array:
	return [Color(ramp[0]),Color(ramp[1]),Color(ramp[2]),Color(ramp[3])]

func _compose(styles:Array,d:int,stride:int,riding:bool)->Image:
	hat=styles[0]
	top=styles[1]
	pants=styles[2]
	shoe=styles[3]
	glove=styles[4]
	extra=styles[5]
	side=d==1
	back=d==2
	seated=riding
	coat=_palette(TOP[top])
	leg=_palette(LEGS[pants])
	boot=_palette(BOOT[shoe])
	hand=_palette(HAND[glove])
	if side:
		_leg(1,-stride,true)
		_arm(1,-stride)
		_leg(-1,stride,false)
	else:
		_leg(-1,stride,false)
		_leg(1,-stride,false)
		_arm(-1,stride)
		_arm(1,-stride)
	_torso()
	if side:
		_arm(-1,stride)
	_belt()
	_face(d)
	offset_y=(-3 if side else -2) if hat in [1,3,4,5] else (-4 if hat==2 else 0)
	_hats()
	offset_y=0
	_accessory()
	return _ride(d,stride) if riding else img

# Coordinates in half-pixels, origin at the crown, x=0 down the centreline.
func _box(x:int,y:int,w:int,h:int,color:Color)->void:
	img.fill_rect(Rect2i((x+36)*GRID,(y+offset_y)*GRID,w*GRID,h*GRID),color)

func _oval(x:int,y:int,rx:int,ry:int,color:Color)->void:
	var cx:=(x+36)*GRID+1
	var cy:=(y+offset_y)*GRID+1
	for v in range(-ry*GRID,ry*GRID+1):
		var dx:=roundi(rx*GRID*sqrt(maxf(0,1.0-pow(float(v)/(ry*GRID+0.25),2))))
		if cy+v>=0:
			img.fill_rect(Rect2i(cx-dx,cy+v,2*dx+1,1),color)

func _slash(x:int,y:int,dx:int,dy:int,w:int,color:Color)->void:
	var distance:=maxi(absi(dx),absi(dy))*GRID
	for k in range(distance+1):
		var a:=k/float(maxi(1,distance))
		img.fill_rect(Rect2i((x+36)*GRID+roundi(dx*GRID*a),(y+offset_y)*GRID+roundi(dy*GRID*a),w*GRID,w*GRID),color)

func _blossom(x:int,y:int)->void:
	for s in [-1,1]:
		_oval(x+3*s,y,2,2,Color("fff0cd"))
		_oval(x,y+3*s,2,2,Color("ffd6bf"))
	_oval(x,y,2,2,Color("f68a32"))
	_box(x-1,y-1,2,2,GOLD)

func _leg(s:int,stride:int,far:bool)->void:
	var x:=s*6 if not side else s*2
	var end:=x+stride*3 if side else x
	var rise:=maxi(0,-stride*(1 if side else 2))
	if seated:
		if far: return
		x=1 if side else s*12
		end=3 if side else s*19
		rise=-1 if side else 0
	var knee:=roundi(lerpf(x,end,0.53))+(3 if side else 0)
	var width:=7 if pants in [1,4] else 6
	var base:=82-rise
	var shade:Color=leg[1] if far else leg[2]
	for y in range(56,base-5):
		var u:=lerpf(x,knee,clampf((y-56)/8.0,0,1))
		if y>64: u=lerpf(knee,end,clampf((y-64)/float(maxi(1,base-70)),0,1))
		var a:=roundi(u)
		var w:=width-(1 if y>base-11 or y<59 else 0)
		_box(a-w,y,w*2+1,1,leg[0])
		_box(a-w+1,y,w*2-2,1,leg[1])
		_box(a-w+2,y,w*2-5,1,shade)
	if far:
		_slash(knee-4,64,-1,4,2,leg[2])
		_slash(end-3,base-10,5,-2,1,leg[2])
	else:
		_slash(knee-4,62,1,5,2,leg[3])
		_slash(knee+1,60,2,2,1,leg[1])
		_slash(knee+1,68,3,-1,1,leg[1])
		_slash(end-4,base-12,3,1,1,leg[1])
		match pants:
			1,4:
				_slash(knee+3,61,-2,7,1,leg[1])
				_slash(knee-1,67,1,3,1,leg[3])
			2:
				_box(knee-4,62,1,7,GOLD)
				_box(end-5,base-10,10,3,leg[3])
			3:
				_box(knee-4,61,9,7,leg[0])
				_box(knee-3,62,7,5,leg[1])
				_box(knee-3,62,7,2,leg[3])
				_box(knee,64,1,1,GOLD)
			5:
				_box(knee-4,65,9,2,leg[1])
				_box(knee-3,65,4,1,leg[3])
	# Calf height and soles differ between sneakers, tall boots and slippers.
	var h:int=[7,7,6,13,6,10][shoe]
	var toe:=end+(3 if side else s)
	var sole:=MILK if shoe in [1,4] else INK
	_box(end-5,base-h,11,h-1,INK)
	_box(end-4,base-h+1,9,h-3,boot[1])
	_box(end-3,base-h+1,6,h-3,boot[2] if not far else boot[1])
	_oval(toe,base-3,7 if side else 6,4,INK)
	_oval(toe,base-3,6 if side else 5,3,boot[1] if far else boot[2])
	_box(toe-5,base-1,11,1,sole)
	if far:
		_slash(toe-4,base-5,5,1,1,boot[2])
		_box(end-4,base-h+1,8,1,boot[2])
	else:
		_box(toe-3,base-5,4,2,boot[3])
		_box(toe-4,base-2,9,1,boot[1])
		if shoe==0:
			_box(end-4,base-8,9,2,Color("e0ae75"))
			_box(end-3,base-7,4,1,MILK)
		if shoe==1:
			_slash(toe-1,base-4,3,-2,2,MILK)
		if shoe==2:
			_box(end-4,base-8,9,2,MILK)
			_slash(toe-4,base-6,5,1,1,boot[3])
			_slash(toe+1,base-5,3,-1,1,boot[3])
		if shoe==3:
			_box(end-5,base-h+1,10,2,boot[3])
			_box(end-3,base-h+3,2,3,boot[3])
		if shoe==4:
			_oval(toe+1,base-5,3,1,Color("ff9eaf"))
			_oval(toe+1,base-5,1,2,Color("ffe5d1"))
			_box(toe+1,base-5,1,1,GOLD)
		if shoe==5:
			_oval(end,base-h+1,6,2,MILK)
			_box(end-6,base-h+2,11,1,boot[3])

func _arm(s:int,stride:int)->void:
	var far:=side and s==1
	var x:=0 if side else s*11
	var fist:=(-stride*3+2 if not far else -stride*3+5) if side else s*14
	var lift:=absi(stride)+maxi(0,-stride) if side else stride
	if seated:
		fist=13 if side else s*14
		lift=5
	var y:=60-lift
	var sleeve:=_palette(TOP[1]) if top==2 else coat
	var elbow:=roundi(lerpf(x,fist,0.65))
	var dx:=elbow-x
	_slash(x-5,43,dx,8-lift,11,INK)
	_slash(x-4,43,dx,8-lift,9,sleeve[1])
	_slash(x-4,43,dx,6-lift,7,sleeve[2])
	_oval(x,45,6,5,INK)
	_oval(x,46,5,5,sleeve[2])
	_oval(x-1,45,3,2,sleeve[3])
	_oval(fist,y,5,5,INK)
	_oval(fist,y,4,4,hand[1] if far else hand[2])
	_oval(fist+(-s*3 if not side else 3),y+1,2,2,hand[1])
	_box(fist-2,y-2,4,2,hand[3])
	var cuff:Color=MILK if top in [0,4,5] else sleeve[3]
	_slash(x-4,46,dx,5-lift,7,sleeve[2])
	_slash(x-4,45,dx,5-lift,2,sleeve[3])
	if top==1:
		_slash(elbow-4,y-9,8,1,1,coat[1])
	if top==4:
		# Saekdong bands follow the sleeve even on the forward arm.
		var stripes:=[Color("399783"),GOLD,Color("a53660"),Color("5475af")]
		for row in 4:
			var mark_x:=roundi(lerpf(x,elbow,(row+1)/4.0))
			var mark_y:=roundi(lerpf(44,y-8,(row+1)/4.0))
			_slash(mark_x-4,mark_y,7,-signi(dx),2,stripes[row])
	if top==5:
		_slash(elbow-4,y-10,8,0,1,coat[0])
		_slash(elbow-3,y-9,6,0,1,coat[3])
	_box(elbow-6,y-6,12,4,INK)
	_box(elbow-5,y-6,10,3,cuff)
	if glove>0:
		_box(fist-4,y-4,9,2,hand[1])
		_box(fist-3,y-4,6,1,hand[3])
		if glove==4:
			_box(fist-1,y-1,3,3,MILK)
			_box(fist,y,1,1,GOLD)
		if glove==5:
			_box(fist-5,y-5,11,3,MILK)
		if glove==2:
			_box(fist-3,y+1,6,2,hand[0])

func _torso()->void:
	var w:=9 if side else 11
	var front:=7 if side else 0
	var hem:=59 if top in [3,5] else 57
	_oval(0,46,w,9,INK)
	_oval(2 if side else 0,39,7,5,INK)
	_box(-w,45,w*2+1,hem-44,INK)
	_oval(0,46,w-1,8,coat[2])
	_box(-w+1,45,w*2-1,hem-45,coat[1])
	_box(-w+2,45,w*2-5,hem-47,coat[2])
	_slash(-w+3,45,0,6,2,coat[3])
	if not back:
		_slash(front-5,40,5,6,2,coat[0])
		_slash(front+3,40,-4,6,2,coat[0])
		_oval(front,40,3,3,SKIN)
		_slash(front-6,40,5,6,1,MILK)
		_slash(front+4,40,-4,6,1,MILK)
	match top:
		0:
			# Indigo bib, crossed straps and a tie at the waist.
			for s in [-1,1]:
				_slash(s*8-2,40,-s*2,12,4,leg[0])
				_slash(s*8-1,41,-s*2,10,2,leg[3])
			_box(-w+1,48,w*2-1,11,leg[0])
			_box(-w+2,49,w*2-3,9,leg[2])
			_box(-w+2,54,w*2-3,2,leg[0])
			_slash(-7,49,1,3,1,leg[3])
			_slash(6,50,1,2,1,leg[3])
			_oval(front,54,3,2,leg[0])
			_slash(front,54,-4,6,2,leg[1])
			_slash(front,54,3,6,2,leg[1])
			_slash(front-1,54,-3,5,1,leg[3])
			_slash(front,54,3,4,1,leg[3])
		1:
			for dx in range(-8,10,4):
				_box(dx,46,2,8,coat[3])
			for dx in [-6,4]:
				_oval(dx,49,2,2,coat[1])
				_oval(dx+3,50,2,2,Color("da4747"))
				_slash(dx,47,1,-2,1,Color("547a4c"))
				_slash(dx+3,48,-2,-3,1,Color("648b50"))
				_box(dx-1,48,1,1,MILK)
			_box(-w+1,54,w*2-1,3,coat[1])
		2:
			if not back:
				_box(front,45,1,12,coat[0])
				for dx in [-8,2]:
					_box(dx,49,7,6,coat[1])
					_box(dx,49,7,1,coat[3])
					_box(dx+3,50,1,1,GOLD)
			else:
				_box(-7,44,15,3,MILK)
				_slash(-1,49,3,-2,2,coat[3])
				_slash(-1,49,-3,-2,2,coat[3])
		3:
			_box(-w+1,52,w*2-1,2,MILK)
			_oval(0,42,w-1,5,coat[1])
			_oval(0,41,w-1,4,coat[3])
			if not back:
				_box(front,45,2,13,coat[0])
				for y in [47,52,56]:
					_box(front,y,2,1,MILK)
		4:
			_box(-w+1,52,w*2-1,6,Color("20616a"))
			_box(-w+1,52,w*2-1,1,Color("84d0ae"))
			if not back:
				_slash(front-7,40,8,9,3,MILK)
				_slash(front+4,40,-7,9,3,MILK)
				_oval(front,49,4,2,Color("8c2447"))
				_slash(front,49,-2,8,2,Color("8c2447"))
				_box(front,48,2,2,GOLD)
		5:
			for y in [45,50,55]:
				_box(-w+1,y,w*2-1,1,coat[0])
				_box(-w+2,y+1,w+3,1,coat[3])
			if not back: _box(front,42,2,16,coat[0])
	# The old cloth bundle moves with the shoulder, never mirrors the face.
	if back or side:
		var x:=-9 if side else 0
		var r:=6 if side else 9
		_oval(x,48,r,9,INK)
		_oval(x,48,r-1,8,Color("a95b34"))
		_oval(x-1,47,r-2,6,Color("e9a65e"))
		_slash(x-4,42,1,10,1,Color("ffdd93"))
		_slash(x+2,44,2,9,1,Color("b57945"))
		_oval(x,43,4,2,INK)
		_oval(x,42,3,2,Color("fdd693"))
		if back:
			_oval(x-4,43,5,3,Color("763b34"))
			_oval(x+4,43,5,3,Color("763b34"))
			_oval(x-4,43,4,2,Color("ffd385"))
			_oval(x+4,43,4,2,Color("ffd385"))
			for j in [-1,1]:
				_slash(x,44,3*j,6,3,Color("a55e44"))
				_slash(x,44,3*j,6,2,Color("ffe29c"))
			_oval(x,43,2,2,Color("b66230"))

func _belt()->void:
	if extra==2:
		_box(-11,54,22,5,Color("4b2523"))
		_box(-10,55,20,2,Color("ae4c25"))
		var buckle:=6 if side else 0
		_box(buckle-2,54,5,5,GOLD)
		_box(buckle-1,55,3,3,Color("854023"))
		var pouch:=-8 if side or back else 8
		_box(pouch-4,54,9,9,INK)
		_box(pouch-3,55,7,7,Color("bf6532"))
		_box(pouch-3,55,7,3,Color("f3ad5f"))
		_box(pouch,57,2,2,GOLD)
		_slash(pouch-2,54,-2,-4,2,Color("a6c8c3"))
	if extra==4:
		var x:=8 if side or back else -8
		_slash(x,52,0,12,2,Color("9b203b"))
		_oval(x,58,4,4,Color("8d4523"))
		_oval(x,57,3,3,GOLD)
		_box(x-1,55,2,2,MILK)
		_box(x-2,60,5,1,Color("973729"))
		_box(x-1,62,3,2,Color("50c7ab"))
		for k in [-2,0,2]:
			_slash(x,64,k,5,2,Color("ef454b") if k!=2 else Color("a42443"))

# Keep the same illustrated face and original straw hat across changes.
# For other hats, cut the face out just under the brim and draw the new crown.
func _face(d:int)->void:
	if not _heads.has(d):
		var sheet:=Art.texture("characters")
		if sheet:
			var image:=sheet.get_image()
			if image.is_compressed(): image.decompress()
			var box:=Art.source_box("characters",d*4)
			var crop:=image.get_region(Rect2i(box))
			var w:=roundi(box.size.x*H/box.size.y)
			crop.resize(w*GRID,H*GRID,Image.INTERPOLATE_LANCZOS)
			_heads[d]=crop
	var src:Image=_heads.get(d)
	if not src:
		_oval(0,27,14,13,HAIR)
		if not back:
			_oval(4 if side else 0,30,11,9,SKIN)
			_oval(10 if side else 5,30,1,2,INK)
			if not side: _oval(-5,30,1,2,INK)
		return
	var origin:=36*GRID-floori(src.get_width()*0.5)
	if hat==0:
		var split:=37 if side else 40
		img.blend_rect(src,Rect2i(0,0,src.get_width(),split*GRID),Vector2i(origin,0))
		return
	_oval(0,24,15,15,INK)
	_oval(0,24,14,14,HAIR)
	if back:
		for x in [-11,-8,-3,2,8,12]:
			_slash(x,26,-signi(x)*2,8,2,Color("452e2e"))
		_oval(0,31,7,5,Color("674335"))
		return
	if side:
		for y in range(13,37):
			var left:=maxi(-8,roundi((24-y)*1.35)+1)
			var right:=16 if y<31 else (15 if y<34 else 12)
			if right>=left:
				img.blend_rect(src,Rect2i((left+36)*GRID-origin,y*GRID,(right-left+1)*GRID,GRID),Vector2i(36+left,y)*GRID)
		_oval(-9,24,4,6,HAIR)
		_oval(-11,22,3,3,Color("704334"))
		_slash(-12,25,2,5,1,Color("402b2f"))
		_slash(-6,23,2,4,1,Color("402b2f"))
	else:
		for y in range(17,40):
			var half:=mini(14,8+(y-17))
			if y>=36: half=11-(y-36)
			img.blend_rect(src,Rect2i((36-half)*GRID-origin,y*GRID,(half*2+1)*GRID,GRID),Vector2i(36-half,y)*GRID)

func _hats()->void:
	match hat:
		0:
			pass
		1:
			# A checkered cotton scarf tied behind the ear.
			var red:=Color("bb3039")
			var check:=Color("fa8260")
			var x:=-16 if side else (0 if back else 15)
			_oval(0,15,18,12,INK)
			_oval(0,15,17,11,red)
			_oval(-3,12,13,7,Color("e44940"))
			for dx in range(-12,15,6):
				_slash(dx,8,3,12,1,check)
			for y in [11,16,21]:
				_box(-15,y,30,1,check)
			_slash(x,22,-5,7,4,INK)
			_slash(x,22,-5,7,3,red)
			_slash(x,22,3,8,4,INK)
			_slash(x,22,3,8,3,red)
			_oval(x,22,4,3,check)
			_oval(x,21,3,2,red)
		2:
			var blue:=Color("255792")
			_oval(0,15,18,11,INK)
			_oval(0,15,17,10,blue)
			_oval(-5,14,9,8,Color("397bc3"))
			_slash(-10,8,-3,7,1,Color("90bae6"))
			_oval(0,6,3,2,Color("143958"))
			if back:
				_oval(0,24,6,4,HAIR)
				_box(-6,24,13,2,Color("9fbbcc"))
			else:
				var x:=12 if side else 0
				_oval(x,21,15,4,INK)
				_oval(x,20,15,3,Color("183e74"))
				_box(x-11,20,22,1,Color("568acf"))
				_slash(x-5,13,2,2,2,MILK)
				_slash(x-2,14,3,-4,2,Color("c9f37e"))
		3:
			# Wide summer shade and a draped cotton neck cover.
			var cotton:=Color("ffdcb8")
			if side or back:
				var x:=-13 if side else 0
				var width:=7 if side else 16
				_box(x-width,21,width*2+1,23,INK)
				_box(x-width+1,22,width*2-1,21,cotton)
				for dx in range(x-width+3,x+width,5):
					_slash(dx,26,-2,14,2,Color("e1ab89"))
				_box(x-width+1,41,width*2-1,2,Color("528575"))
			_oval(0,15,17,12,INK)
			_oval(0,15,16,11,Color("e1a54a"))
			_oval(-2,13,13,8,Color("ffe29a"))
			for dx in [-10,-6,-2,2,6,10]:
				_slash(dx,9,signi(dx)*2,6,1,Color("c5903d"))
			_box(-17,16,35,4,Color("347364"))
			_oval(0,22,30,5,INK)
			_oval(0,22,29,4,Color("c68246"))
			_oval(0,21,28,3,Color("ffe296"))
			for dx in range(-23,24,4):
				_box(dx,22,2,1,Color("ce9654"))
			_slash(-22,21,13,0,1,MILK)
		4:
			_oval(-2,14,20,12,INK)
			_oval(-2,14,19,11,Color("a22c56"))
			_oval(-3,12,18,9,Color("eb5e88"))
			_oval(-7,10,10,6,Color("fa94ae"))
			_slash(-9,7,6,-2,2,Color("ffcfb5"))
			_oval(-4,5,3,2,Color("9b3456"))
			_box(-16,21,32,3,Color("8c2449"))
			var x:=-11 if side or back else 12
			_slash(x-1,20,-6,3,3,Color("4b9274"))
			_blossom(x,19)
		5:
			_oval(0,16,19,13,INK)
			_oval(0,16,18,11,Color("1f5b61"))
			_oval(-3,14,14,10,Color("2e8483"))
			for x in [-12,-8,-4,0,4,8,12]:
				_slash(x,9,0,7,1,Color("5bbab4"))
			_oval(0,20,18,5,Color("daa368"))
			_oval(0,19,18,4,MILK)
			for x in ([-8] if side else [-15,15]):
				_oval(x,28,5,9,INK)
				_oval(x,28,4,8,MILK)
				_oval(x,28,3,6,Color("396875"))
				_oval(x-1,26,2,3,Color("5bb5aa"))

func _accessory()->void:
	if extra==1:
		if back:
			_box(-15,28,31,2,Color("3e2426"))
			_box(-3,28,5,2,GOLD)
			return
		for x in ([11] if side else [-5,5]):
			var y:=27 if side else 30
			_oval(x,y,5,5,Color("472224"))
			_oval(x,y,4,4,Color("ffdfb7"))
			_oval(x,y,1,2,INK)
			_box(x-2,y-3,2,2,Color.WHITE)
		if side:
			_box(-2,26,10,2,INK)
			_box(-2,26,3,1,GOLD)
		else:
			_box(-2,29,5,1,INK)
	elif extra in [3,5]:
		var bright:=Color("81e4ef") if extra==3 else Color("ff6041")
		var mid:=Color("3995be") if extra==3 else Color("ce282f")
		var dark:=Color("194d76") if extra==3 else Color("782032")
		if side or extra==5:
			var x:=-9 if side else (-7 if not back else 7)
			_slash(x,41,-6,11,6,dark)
			_slash(x+1,41,-6,10,4,mid)
			_box(x-4,51,4,1,bright)
		else:
			for x in [-8,5]:
				_box(x,40,5,13,dark)
				_box(x,40,4,12,mid)
				_box(x,41,2,11,bright)
				_box(x,50,4,1,MILK)
		_oval(0,41,12,4,dark)
		_oval(0,40,11,3,mid)
		_slash(-7,40,8,1,2,bright)

func _ride(d:int,stride:int)->Image:
	# Retain the original pony's art, including the animated tail and hooves.
	# The rider sits behind the ears in front view and in front of the saddle
	# from the side. The crop never modifies the source artwork.
	var frame:=d*2+absi(stride)
	if not _ponies.has(frame):
		var tex:=Art.texture("mounts")
		if not tex: return img
		var source:=tex.get_image()
		if source.is_compressed(): source.decompress()
		var box:=Art.source_box("mounts",frame)
		var horse:=source.get_region(Rect2i(box))
		horse.resize(roundi(box.size.x*124/box.size.y)*GRID,124*GRID,Image.INTERPOLATE_LANCZOS)
		_ponies[frame]=horse
	var pony:Image=_ponies[frame]
	var result:=Image.create_empty(144*GRID,124*GRID,false,Image.FORMAT_RGBA8)
	var base:=72*GRID-floori(pony.get_width()*0.5)
	var seat:=68 if side else 72
	if side:
		# Preserve the bridle and the overlapping mane.
		result.blit_rect(pony,Rect2i(0,66*GRID,pony.get_width(),58*GRID),Vector2i(base,66*GRID))
		result.blit_rect(pony,Rect2i(82*GRID-base,36*GRID,pony.get_width()+base-82*GRID,30*GRID),Vector2i(82,36)*GRID)
		result.fill_rect(Rect2i(Vector2i(56,65)*GRID,Vector2i(27,25)*GRID),Color("724226"))
		result.fill_rect(Rect2i(Vector2i(57,65)*GRID,Vector2i(25,24)*GRID),Color("f5cd87"))
		result.fill_rect(Rect2i(Vector2i(59,65)*GRID,Vector2i(21,22)*GRID),Color("8d8d56"))
		result.fill_rect(Rect2i(Vector2i(61,66)*GRID,Vector2i(16,18)*GRID),Color("757342"))
	else:
		# Remove old rider's toe tips outside the new legs.
		result.blit_rect(pony,Rect2i(0,60*GRID,pony.get_width(),64*GRID),Vector2i(base,60*GRID))
		if stride<0: result.flip_x()
		for y in range(60,91):
			var half:=19 if y<73 else 18
			for x in [0,72+half]:
				result.fill_rect(Rect2i(x*GRID,y*GRID,(72-half)*GRID,GRID),Color.TRANSPARENT)
	result.blend_rect(img,Rect2i(0,0,W*GRID,H*GRID),Vector2i(seat-36,5)*GRID)
	if d==0:
		for y in range(50,85):
			var half:=mini(14,5+(y-50))
			result.blend_rect(pony,Rect2i((72-half)*GRID-base,y*GRID,(half*2+1)*GRID,GRID),Vector2i(72-half,y)*GRID)
	return result
