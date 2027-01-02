extends "res://scripts/interior_pixels.gd"
## Cutaway rooms. The old window art is kept at the top of the screen, but
## the usable floor now extends in all four directions, around the furniture.
const Shell=preload("res://scripts/interior_shell.gd")
const Art=preload("res://scripts/interior_art.gd")
const Fixtures=preload("res://scripts/home_fixtures.gd")
const World=preload("res://scripts/minhwa_art.gd")
const Player=preload("res://scripts/rural_actor.gd")
const TRIM:=[0x4b3026,0x692f20,0x422c2f,0x37242b]
const BEAM:=[0x905335,0x985231,0x603e38,0x623d36]
const PALE:=[0xd09255,0xdea767,0xbf8463,0xdeab66]
var wood:int
var edge:int
var light:int

func _deck(x:int,y:int,w:int,h:int,finish:int,stone:bool,dim:bool)->void:
	var tones:=[0xb87c4e,0xd89c61,0xb57655,0xe2b885]
	var tone:int=tones[finish]
	var step:=11+finish
	if stone:
		step=20
		tone=0x897767 if dim else 0xe4d4bc
	r(x,y,w,h,tone-(0x261d16 if not stone else 0x1c1512))
	for v in range(0,h,step):
		var off:=0
		while off<w:
			var span:=40 if stone else rng.randi_range(51,82)
			if off==0:span-=rng.randi_range(0,34)
			span=mini(w-off,span)
			var colr:int=tone+[0,-0x030402,0x050303,-0x070503][rng.randi_range(0,3)]
			r(x+off,y+v,span-1,mini(step-1,h-v),colr)
			r(x+off,y+v,span-1,1,colr+0x0f0d09)
			if span>19 and v+step<h:
				for z in 4:
					r(x+off+rng.randi_range(1,span-13),y+v+rng.randi_range(2,step-2),rng.randi_range(3,11),1,colr-0x0e0904 if z%2==0 else colr+0x090806)
			off+=span
	for i in 5:
		r(x+i,y+i,w-i*2,1,tone-(5-i)*0x080807)
		r(x+i,y+i,1,h-i*2,tone-(5-i)*0x080807)
		r(x+w-i-1,y+i,1,h-i*2,tone-(5-i)*0x080807)

func _beam(x:int,y:int,w:int,h:int)->void:
	panel(x,y,w,h,DARK,edge)
	r(x+2,y+2,w-4,h-5,wood)
	if w>h:r(x+2,y+1,w-4,1,light)
	else:r(x+1,y+2,1,h-4,light)

func _post(x:int,y:int)->void:
	panel(x,y,12,14,DARK,wood)
	panel(x+1,y+1,10,9,edge,light)
	r(x+4,y+3,4,4,wood)
	r(x+5,y+4,1,2,BRASS)

func _bake(w:int,h:int,finish:int,id:int,season:int,phase:int,below:bool,south:bool)->Image:
	new_image(w,h,446+id*77+finish)
	edge=TRIM[finish]
	wood=BEAM[finish]
	light=PALE[finish]
	var center:=w/2
	var entry:=id==-1
	var y:=9 if entry else 42
	r(0,0,w,h,DARK)
	_deck(7,y,w-14,h-y-9,finish,below or (finish==3 and id in [2,3,7]),below)
	if not entry:
		if below:
			for j in 4:
				for x in range(-14 if j%2 else 0,w,32):
					r(x,j*10,31,9,[0x76605a,0x564b4b,0x71605d][rng.randi_range(0,2)])
					r(x,j*10,30,1,0xa78c75)
			_beam(1,36,w-2,7)
		else:
			var wall:Image=Shell.new().bake(finish,id%6,season,phase).get_region(Rect2i(0,0,360,98))
			wall.resize(w,43,Image.INTERPOLATE_NEAREST)
			im.blit_rect(wall,Rect2i(0,0,w,43),Vector2i.ZERO)
		for x in [25,w-30]:
			panel(x,49,5,136,wood if not below else DARK,edge)
			for q in [58,176]:r(x+1,q,3,2,BRASS)
		
		# Woven borders along the central ondol mat.
		if not below and id in [0,1,4,7]:
			r(48,72,w-96,86,[0xca925e,0xebb870,0xbc8655,0xf0ca88][finish])
			for line_y in range(73,157,3):
				r(49,line_y,w-98,1,[0xc18c5a,0xe8b16a,0xb78050,0xecc584][finish])
			for j in [69,159]:
				r(49,j,w-98,1,0x8b4b39)
				r(49,j+1,w-98,1,0xffd486)
		if south:
			_deck(center-34,0,68,48,finish,false,false)
			for x in [center-44,center+33]:_beam(x,0,11,48)
	else:
		_beam(0,0,w,9)
		var ink:=0x78463b if finish==0 else 0x305857
		if not below:
			bevel(center-64,46,128,38,edge)
			bevel(center-63,47,126,36,ink)
			for x in range(center-59,center+60,4):
				for j in [50,78]:r(x,j,2,2,BRASS)
			for x in range(-45,46,15):
				for k in range(-5,6):
					r(center+x+k,60+absi(k),2,1,BRASS)
					r(center+x+k,70-absi(k),2,1,BRASS)
	_beam(0,0,8,h)
	_beam(w-8,0,8,h)
	_beam(0,h-10,w,10)
	for x in [0,w-12]:
		for v in [0,h-14]:_post(x,v)
	if not south and not entry:
		r(center-32,h-12,64,12,wood)
		for j in [h-10,h-5]:r(center-32,j,64,2,light)
		for x in [center-42,center+30]:_post(x,h-15)
	return im

static func _surface(c,id:int,b:Rect2)->void:
	var f=c.farm
	var floor_id:int=c.plan.storey
	var finish:int=f.interior.finish
	var phase:=2 if f.minute_of_day>=1200 or f.minute_of_day<360 else (1 if f.minute_of_day>=1000 or f.minute_of_day<435 else 0)
	var key:=[id,floor_id,finish,f._season_index(),phase,int(b.size.x)]
	var bank:=Art._bank(c)
	if not bank.has(key):
		if bank.size()>144:bank.clear()
		bank[key]=ImageTexture.create_from_image(new()._bake(int(b.size.x),int(b.size.y),finish,id,f._season_index(),phase,floor_id<0,b.position.y>0))
	c.draw_texture_rect(bank[key],b,false)
	if phase==2 and floor_id>=0:c.draw_rect(b,Color("27203827"))
	if id>=8:
		for dx in [-85,85]:Fixtures.paint(c,"window",Rect2(b.get_center().x+dx-30,b.position.y+5,60,28),0)

static func _garden(c)->void:
	var plan=c.plan
	var season:int=c.farm._season_index()
	var rect:Rect2=plan.bounds
	if plan.storey<0:
		c.draw_rect(Rect2(-850,-650,1700,1300),Color("241e27"))
		for i in range(-15,16):
			for j in range(-15,16):
				var p:=Vector2(i*42+posmod(j,2)*21,j*22)
				c.draw_rect(Rect2(p,Vector2(41,21)),Color("302931" if posmod(7*i-j,5) else "332e36"))
		return
	var night:bool=c.farm.minute_of_day>=1200 or c.farm.minute_of_day<360
	c.draw_rect(Rect2(-850,-650,1700,1300),Color(["365245","2b5146","655039","5f7677"][season]))
	var tint:=Color("50627a" if night else "abbf9d")
	for i in range(-6,7):
		for row in 2:
			var y:float=rect.position.y-145.0+row*65.0+12*sin(i*4.5)
			World.sprite(c,"courtyard",8 if posmod(i,3)==1 else 9+season,Rect2(101*i-57+row*18,y,149,141),tint)
	if plan.storey==0:
		c.draw_rect(Rect2(-31,128,62,365),Color("554c42"))
		for j in range(14):
			c.draw_rect(Rect2(-26+j%2*3,133+26*j,51,22),Color("a6947c" if j%2 else "917f6a"))
			c.draw_rect(Rect2(-25+j%2*3,133+26*j,49,2),Color("c2af91"))
	for s in [-1,1]:
		for i in 5:
			var x:float=s*(rect.size.x/2+43+18*sin(i*2))
			if (i+s)%3!=0:World.sprite(c,"courtyard",8 if i%3==0 else 9+season,Rect2(x-69,i*119-234+s*22,132,139),tint)
			if season!=3:World.sprite(c,"courtyard",13,Rect2(x-46,119*i-133+s*15,71,34),tint)
		for i in range(1,6):
			var x:float=s*(57+i*83)
			World.sprite(c,"courtyard",8 if (i+s)%3==1 else 9+season,Rect2(x-66,148+30*sin(i+s),131,133),tint)
			if season!=3:World.sprite(c,"courtyard",13,Rect2(x-59,247-57*(i%2),80,35),tint)
	c.draw_rect(Rect2(-850,-650,1700,1300),Color("141e3277" if night else "10252b59"))

static func paint(c)->void:
	var plan=c.plan
	_garden(c)
	for b in [plan.hall]+plan.rooms.values():
		c.draw_rect(Rect2(b.position+Vector2(-5,6),b.size+Vector2(10,6)),Color("15162177"))
	_surface(c,-1,plan.hall)
	for id in plan.rooms:
		var b:Rect2=plan.rooms[id]
		_surface(c,id,b)
		var y:=118 if b.position.y>0 else 0
		var x:=int(b.get_center().x)
		c.draw_rect(Rect2(x-32,y,64,10),Color.hex((BEAM[c.farm.interior.finish]<<8)|255))
		for py in [1,7]:c.draw_rect(Rect2(x-32,y+py,64,1),Color("e9ba77"))
		for px in [x-37,x+31]:c.draw_rect(Rect2(px,y,6,10),Color("4c3028"))
	if not c.route.is_empty():
		for j in range(0,c.route.size(),3):c.draw_circle(c.route[j],1.8,Color("fff0b7b0"))
		c.draw_circle(c.route[-1],5,Color("ffe196"),false,1.5)
	var drawn:=false
	for piece in plan.pieces:
		if piece.depth>c.feet.y and not drawn:
			_character(c)
			drawn=true
		if piece.builtin:Fixtures.paint(c,piece.kind,piece.box,c.clock)
		else:Art.item(c,piece.kind,piece.box,piece.rotation,piece.palette,28.0/36)
	if not drawn:_character(c)
	var target:Dictionary=plan.near(c.feet)
	if not target.is_empty():
		var b:Rect2=target.at
		var center:=Vector2(b.get_center().x,b.position.y-6-roundf(1.5*sin(c.clock*4)))
		if target.builtin:center.y=target.box.position.y-6
		elif target.kind!="blanket":center.y-=Art.Furniture.RISE.get(target.kind,12)*.78
		c.draw_colored_polygon(PackedVector2Array([center+Vector2(-5,-5),center+Vector2(5,-5),center]),Color("ffda77"))

static func _character(c)->void:
	Player.draw_actor(c,c.feet.round(),c.facing,c.walking,c.stride,false,false,c.farm.wardrobe.look() if c.farm!=null and "wardrobe" in c.farm else {})
