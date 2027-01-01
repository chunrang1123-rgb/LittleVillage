extends RefCounted
## The profile runs from the moving tail (column 0) to the mouth (43).
## Each row describes half the width in pixels as seen from the bank.
const KIND := {"fish_crucian":0,"fish_carp":1,"fish_mandarin":2,"fish_catfish":3}
const PROFILE := [
	[7,7,7,6,6,5,5,4,3,3,2, 2,3,3,4,4,5,6,6,7,7,7,
	 8,8,8,8,8,8,8,8,8,7,7, 7,6,6,5,5,4,4,3,3,2,1],
	[8,8,8,7,7,6,6,5,4,4,3, 3,2,2,2,3,3,3,4,4,4,5,
	 5,5,6,6,6,6,6,6,6,6,6, 6,6,5,5,5,4,4,3,2,2,1],
	[3,5,5,6,6,6,5,5,4,3,3, 2,2,2,3,3,4,4,5,5,6,6,
	 6,7,7,7,7,7,7,7,7,7,7, 7,6,6,5,5,4,4,3,3,2,2],
	[1,2,3,3,3,3,3,3,3,2,2, 2,2,2,2,2,3,3,3,3,3,4,
	 4,4,4,5,5,5,6,6,6,7,7, 8,8,8,8,8,8,8,7,7,6,4]
]
const FRAMES := 20
const SIZE := Vector2i(54,40)
const CENTRE := Vector2(26,20)
const FORK := [[5,4,3,2,1],[6,5,4,3,2,2,1],[],[]]
# Outline, soft edge, base, shadow, ridge, scales, gill, iris, reflections
const PALETTES := [
	[Color("091c2a"),Color("142836"),Color("173744"),Color("22474b"),Color("36645c"),Color("517a60"),Color("6a936a"),Color("efc16d"),Color("cbf7c2")],
	[Color("071a2b"),Color("0e293b"),Color("163747"),Color("1b4353"),Color("2b5b63"),Color("467975"),Color("719b89"),Color("f8a351"),Color("bef1df")],
	[Color("101831"),Color("1c2542"),Color("253953"),Color("2b4663"),Color("43587a"),Color("517991"),Color("7497a9"),Color("ffd26e"),Color("a6ecf3")],
	[Color("071429"),Color("101c33"),Color("152640"),Color("19324b"),Color("244766"),Color("326183"),Color("517fa1"),Color("f8c568"),Color("a8def4")],
	[Color("282634"),Color("5c4640"),Color("8e7045"),Color("ad8e50"),Color("c7af68"),Color("e3cb78"),Color("ffd998"),Color("ffe274"),Color("fff4ca")],
	[Color("382238"),Color("763329"),Color("b34124"),Color("d86631"),Color("ea8849"),Color("ffb360"),Color("ffda99"),Color("ffe04f"),Color("fff1c2")],
	[Color("191f38"),Color("3c3f3e"),Color("778359"),Color("98a863"),Color("b1bd6e"),Color("f5cd6e"),Color("ffab60"),Color("ffd73e"),Color("fffcca")],
	[Color("141e32"),Color("2d2a49"),Color("494679"),Color("5f5a8a"),Color("7884aa"),Color("98adc8"),Color("c2c2e3"),Color("ffce87"),Color("eafaff")],
	[Color("673321"),Color("ab4624"),Color("db7822"),Color("f8a21b"),Color("ffc732"),Color("ffe670"),Color("fff6a1"),Color("ffdb3a"),Color("ffffe3")]
]

static func _paint(img:Image,x:int,y:int,col:Color)->void:
	img.set_pixel(x+4,y+20,col)

static func _fins(img:Image,k:int,phase:float,colors:Array)->void:
	for sign_y in [-1,1]:
		var paddle:=sin(phase+sign_y*0.6)
		var reach:float=[11.0,10.0,11.0,12.0][k]+paddle*1.6
		var anchor:int=[34,35,35,34][k]
		for x in range(anchor-11,anchor):
			var t:float=(x-anchor+11)/11.0
			var outer:=roundi(reach*(1.0-pow(t,2)*0.6))
			var inner:=roundi(outer-2-sin(PI*t)*4.0)
			for r in range(inner,outer+1):
				var edge:bool=r in [inner,outer] or x==anchor-11
				var tone:=0 if edge else (4 if r==outer-1 or (r==inner+2 and t<0.65) else 2)
				_paint(img,x,r*sign_y,colors[tone])
		if k==3:continue
		for x in range(13,22):
			var r:=roundi(6.0+sin(phase+1.5)+sin(float(x-13)*0.45))
			if k==0:r+=1
			for y in range(2 if x>14 else r-3,r+1):
				_paint(img,x,y*sign_y,colors[0 if y==r or x==13 else (3 if y==r-1 else 2)])

static func _whiskers(img:Image,k:int,theta:float,colors:Array)->void:
	if k==1:
		for i in range(5):
			for side in [-1,1]:
				_paint(img,43-i,(2+i)*side,colors[1])
	if k!=3:return
	for side in [-1,1]:
		for i in range(12):
			var x:=roundi(43.0-i*.16-.054*i*i+sin(theta*.9+side)*i*.1)
			_paint(img,x,(4+i)*side,colors[0])
			_paint(img,x+1,(4+i)*side,colors[3 if i<8 else 1])
		for i in range(7):
			_paint(img,43+mini(2,i),(1+i)*side,colors[1])

static func _frame(k:int,tone:int,index:int)->ImageTexture:
	var theta:=TAU*index/FRAMES
	var img:=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var pal:Array=PALETTES[tone]
	_fins(img,k,theta,pal)
	_whiskers(img,k,theta,pal)
	var left:=0
	var prev_y:=0
	for x in 44:
		var r:int=PROFILE[k][x]
		var flex:=maxf(0.0,1.0-x/34.0)
		var drift:=roundi((5.0 if k!=3 else 6.3)*flex*flex*sin(theta+x*.17))
		var notch:int=FORK[k][x] if x<FORK[k].size() else 0
		for y in range(-r,r):
			var rim:=y if y>=0 else -1-y
			if rim<notch:continue
			var edge:=r-1-rim
			var i:=3 if y<0 else 2
			if x<11:
				# Narrow alternating rays taper into a flexible caudal fin.
				if (rim*9/r+x/3)%3==0:i=4
				if edge==1 and y<0:i=5
				if rim==notch and notch>0:i=1
			elif x<34:
				if rim<r*.6:i+=1
				var q:=x+absi(y)/2
				if k==2:
					if q%7<2 or (q+rim)%9==0:i=1
					if q%7==2 and edge>1:i=5
				elif k==3:
					if y==-1:i=4
					if (q+rim*5)%12==0:i=2
				else:
					if (x+rim%2*2)%4==1 and rim%2==0:i+=1
					if (x+rim%2*2)%4==0 and rim%2==0:i-=1
				if y==-1 and x>15:i=5 if k!=3 else 4
				if y==0 and x>15:i=1
				if y<0 and edge==1 and x>18:i=4
			else:
				if y<0 and edge>=1:i=4
				if x==34+rim/3:i=1
				if x==35+rim/3:i=6
				if rim<=1 and x in [37,38,40]:i=5
				if x==42 and k==3:i=1
			if edge==0 or x==43 or x==0:i=0
			if x>0 and absi(y+drift-prev_y)>=left and rim>0:i=0
			if x>=38 and x<=40 and rim==(5 if k==3 else 2):i=0
			if x in [38,39] and rim==(5 if k==3 else 2):i=7
			if x in [38,39] and rim==(6 if k==3 else 3):i=0
			if y==-1 and x in [24,25,35]:i=6
			if tone==8 and x>=12 and x<36 and absi(x-index*2)<2 and i>=4:i=8
			_paint(img,x,y+drift,pal[i])
		prev_y=drift
		left=r
	return ImageTexture.create_from_image(img)

static func swim(c,species:String,p:Vector2,heading:float,length_px:float,phase:float,golden:bool,hooked:bool)->void:
	if length_px<=0.0:return
	var k:int=KIND.get(species,0)
	var tone:=8 if golden else (4+k if hooked else k)
	var cycle:=phase*(1.9 if hooked else 1.1)
	var frame:=posmod(floori(cycle*FRAMES),FRAMES)
	var key:=(tone*4+k)*FRAMES+frame
	# Hold textures on their canvas, so closing the scene frees the atlas.
	if not c.has_meta(&"shoal_frames"):c.set_meta(&"shoal_frames",{})
	var cache:Dictionary=c.get_meta(&"shoal_frames")
	if not cache.has(key):cache[key]=_frame(k,tone,frame)
	var tex:Texture2D=cache[key]
	var s:=length_px/44.0
	var scale:=Vector2(s,s)
	c.draw_set_transform(p+Vector2(1.2,clampf(s*3.4,2.8,7.0)),heading,scale)
	c.draw_texture(tex,-CENTRE,Color(0.01,0.06,0.12,0.31))
	c.draw_set_transform(p,heading,scale)
	c.draw_texture(tex,-CENTRE)
	c.draw_set_transform(Vector2.ZERO)
	if golden:
		for i in 5:
			var u:=fposmod(phase*1.25+i*.42,1.0)
			var pt:=p+Vector2((.37-u*.87)*length_px,(1 if i%2 else -1)*(.09+u*.23)*length_px).rotated(heading)
			var radius:float=sin(u*PI)*clampf(length_px/36.0,1.1,3.4)
			var light:=Color(1.0,1.0,.78,sin(u*PI))
			c.draw_rect(Rect2(pt.x-radius,pt.y-.5,radius*2,1),light)
			c.draw_rect(Rect2(pt.x-.5,pt.y-radius,1,radius*2),light)
