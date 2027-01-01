extends RefCounted
## Solnae's planted streets, gardens and native forest edge. A rooted tree
## keeps its limb pattern through all four seasons. None of the rendering
## consumes the farm, loot or encounter random streams.
const TREES:=["은행나무","단풍나무","소나무","느티나무","왕벚나무","수양버들","감나무","자작나무","향나무","산수유","당단풍나무","신갈나무"]
const FLOWERS:=["진달래","철쭉","개나리","붓꽃","구절초","원추리","봉선화","수크령"]
const ROOT:=Vector2(52,84)
const CANOPY:=Vector2(104,92)
const HEDGE:=Vector2(38,28)
const BED:=Vector2(19,24)
const SNOW:=Color("fffefa")
const ICE:=Color("b9d3e1")
# Each crown is built from overlapping sprays, measured from the foot up.
# Back and lower boughs first, upper and foreground leaf clusters last.
const BOUGHS:=[
	[[-17,35,9,8],[15,34,10,9],[-5,31,11,8],[10,41,10,10],[-12,46,11,9],[2,44,10,10],[10,55,7,10],[-6,58,10,9],[1,68,7,11]],
	[[23,39,13,8],[-24,37,15,8],[0,36,14,8],[-12,47,15,10],[18,53,16,9],[3,54,13,9],[-23,57,10,7],[-7,66,14,10],[8,67,11,8]],
	[[-22,26,14,6],[21,37,18,7],[-18,49,17,7],[12,60,13,6],[-4,70,17,7]],
	[[-29,45,12,10],[26,42,14,9],[8,39,16,10],[-12,39,15,10],[27,56,13,11],[-23,56,16,11],[5,53,18,11],[-8,63,15,12],[11,65,16,11]],
	[[-25,42,13,11],[27,40,13,9],[10,37,12,9],[-7,40,14,10],[-13,53,16,13],[22,53,13,10],[6,55,13,11],[-21,62,9,7],[4,67,15,10]],
	[[-21,46,12,9],[20,40,12,9],[2,47,16,9],[-20,59,11,9],[18,57,13,9],[-5,60,15,12],[6,68,13,9]],
	[[-24,36,10,10],[17,34,12,9],[-4,32,13,7],[-12,44,16,9],[19,50,14,12],[1,52,13,10],[-6,66,13,10],[12,64,8,8]],
	[[-9,35,9,10],[9,42,7,9],[-6,51,9,9],[8,58,6,10],[-1,66,8,12]],
	[[-9,24,8,14],[7,25,10,15],[-4,38,11,17],[5,47,8,15],[0,61,7,17]],
	[[-24,34,8,8],[17,37,11,8],[-1,38,10,8],[27,51,8,8],[-18,53,12,10],[-4,51,9,9],[8,54,9,7],[1,65,12,10]],
	[[-18,31,13,7],[20,39,13,9],[-2,35,12,9],[-25,46,12,8],[17,54,12,10],[-10,53,14,10],[6,62,10,11],[-10,67,9,10]],
	[[-19,37,13,11],[20,44,12,13],[3,36,13,10],[-21,52,13,12],[4,52,14,12],[13,63,13,11],[-8,64,14,13]]
]
# Shade to sun, with a cool dark base so summer trees still separate from grass.
const RAMPS:=[
	"294c39 426536 638b35 91b13e b6d45e e8ed8b",
	"184739 255b39 397a3b 69a03d 9abe51 d6e687",
	"723b2d aa5624 d38319 f7b421 ffd952 fff1a0",
	"773034 9f3531 c3432b e56230 ff9452 ffd770",
	"154137 1c5243 20684d 418751 76a957 b8d27f",
	"193f3f 284f46 3d6554 507f63 759a75 adbf88",
	"854f61 b86b7c dd8d9a ffabb6 ffd0ce fff5e9",
	"22443a 315939 567936 76a045 a5c45c dee284",
	"783634 a43a2f d55826 eb7e27 f7a93e ffe278",
	"794331 97532c b96e2e d9923a f1b952 ffe497",
	"603043 84283b ae2d36 d33a32 f66036 ffa040",
	"6b432c 986930 cd9133 e9b936 ffe465 fff5bf",
	"2a4536 3b5933 5a7836 82984a a4b85a d4dc76",
	"2e4031 445734 627541 879947 b1bb56 d9d875",
	"1a3e3b 255e4b 357352 509458 7cb560 b6d67e",
	"614834 785d3e 987347 b48a52 d7ad71 f0d395"
]
const PALETTES:=[
	[0,1,2,15],[7,4,10,15],[4,4,4,5],[0,1,9,15],[6,1,8,15],[0,7,2,15],
	[7,1,8,15],[0,7,2,15],[14,4,14,5],[11,12,3,15],[0,1,3,15],[12,13,9,15]
]

static func _sprite(c:CanvasItem,kind:int,s:int,flower:bool,alt:bool)->Texture2D:
	# Limit texture lifetime to the regional canvas. All plants with the same
	# silhouette share a sprite, including when the camera is zoomed.
	var key:=kind+s*32+(128 if flower else 0)+(256 if alt else 0)
	if not c.has_meta(&"solnae_plants"):c.set_meta(&"solnae_plants",{})
	var bank:Dictionary=c.get_meta(&"solnae_plants")
	if not bank.has(key):bank[key]=ImageTexture.create_from_image(bake(kind,s,flower,alt))
	return bank[key]

static func tree(c,p:Vector2,h:float,kind:int,season:int)->void:
	var k:=posmod(kind,TREES.size())
	var scale:=h/80.0
	var size:=CANOPY*scale
	var alpha:=0.36 if "avatar" in c and c.avatar.y<=p.y and c.avatar.y>=p.y-h and absf(c.avatar.x-p.x)<h*0.51 else 1.0
	var place:=hash(Vector2i(p.round()))
	if place&1:size.x=-size.x
	c.draw_texture_rect(_sprite(c,k,posmod(season,4),false,bool(place&2)),Rect2(p-ROOT*scale,size),false,Color(1,1,1,alpha))

	# A single petal or leaf takes its own winding path. It stays below the
	# crown of the parent tree and does not spawn a particle node per plant.
	if alpha<1.0 or not "_clock" in c:return
	if season==0 and k==4 or season==2 and k in [0,1,3,4,10,11]:
		var t:=fposmod(c._clock*0.28+float(place%587)/587.0,1.0)
		if t<0.58:
			var offset:=Vector2(0.26*signf(size.x)+0.13*sin(t*14.0)-t*.17,t-.61)
			var point:=(p+offset*h).round()
			var tint:=Color("ffdae0") if season==0 else Color("ffdc4e") if k==0 else Color("f57930")
			c.draw_rect(Rect2(point,Vector2(2,1)),tint)
			c.draw_rect(Rect2(point+Vector2(1,1),Vector2(1,1)),tint.lightened(.22))

static func flowers(c,p:Vector2,kind:int,season:int)->void:
	var size:=HEDGE
	var place:=hash(Vector2i(p.round()))
	if place&1:size.x=-size.x
	c.draw_texture_rect(_sprite(c,posmod(kind,FLOWERS.size()),posmod(season,4),true,bool(place&2)),Rect2(p-BED,size),false)

static func bake(kind:int,s:int,flower:=false,alt:=false)->Image:
	var painter:=GardenPainter.new()
	painter.r.seed=4571+kind*183+int(alt)*3793
	var dim:=HEDGE if flower else CANOPY
	painter.img=Image.create(int(dim.x),int(dim.y),false,Image.FORMAT_RGBA8)
	painter.origin=Vector2i(BED if flower else ROOT)
	if flower:painter.flowers(kind,s)
	else:painter.tree(kind,s,alt)
	return painter.img

class GardenPainter:
	var img:Image
	var origin:Vector2i
	var r:=RandomNumberGenerator.new()
	var colors:=PackedColorArray()
	var bark:=PackedColorArray()
	var sprays:Array
	func span(lo:int,hi:int)->int:return r.randi_range(lo,hi)
	func dot(x:int,y:int,col:Color,w:=1,h:=1)->void:
		img.fill_rect(Rect2i(origin+Vector2i(x,-y),Vector2i(w,h)),col)
	func oval(x:int,y:int,w:int,h:int,c:Color)->void:
		for dy in range(-h,h+1):
			var dx:=roundi(w*sqrt(1.0-pow(dy/(h+0.38),2)))
			dot(x-dx,y+dy,c,2*dx+1)
	func shadow(rx:int,ry:int,snow:bool)->void:
		oval(1,0,rx,ry,Color("303c521f") if snow else Color("253b2425"))
		oval(0,0,roundi(rx*.77),maxi(ry-1,1),Color("303c5236") if snow else Color("253b243e"))
		oval(0,0,roundi(rx*.48),maxi(ry-2,1),Color("303c524a") if snow else Color("25342259"))
	func limb(x:int,y:int,ex:int,ey:int,thick:int,tip:int,snow:=false)->void:
		var n:=maxi(maxi(absi(ex-x),absi(ey-y)),1)
		var horiz:=absi(ex-x)>absi(ey-y)
		for i in n+1:
			var t:=float(i)/n
			var a:=roundi(lerpf(x,ex,t))
			var b:=roundi(lerpf(y,ey,t))
			var w:=roundi(lerpf(thick,tip,t))
			var half:=w>>1
			if horiz:
				dot(a,b+half,bark[0],1,w)
				if w>=3:dot(a,b+half-1,bark[1],1,w-2)
				if w>=4:dot(a,b+half-1,bark[2])
				if snow and w>=2 and i%9<7:dot(a,b+half,SNOW)
			else:
				dot(a-half,b,bark[0],w)
				if w>=3:dot(a-half+1,b,bark[1],w-2)
				if w>=4:dot(a-half+1,b,bark[2],maxi(1,w/3))
				if w>=6 and i%7<4:dot(a+1,b,bark[3])
				if snow and i%12<5:dot(a-half,b,ICE)
	func trunk(k:int,winter:bool)->void:
		var width:int=[9,9,10,14,10,10,9,7,7,7,8,12][k]
		var curve:int=[0,-4,4,2,-3,-3,4,1,0,2,-2,4][k]
		var elbow:int=[1,-1,-6,-2,2,2,1,0,0,0,0,0][k]
		for j in [-1,1]:
			limb(0,6,j*(width+2),0,width-2,1,winter)
		limb(0,1,elbow,13,width,width-1)
		limb(elbow,13,curve,26,width-1,width-3)
		limb(curve,26,0,46,width-3,3)
		limb(0,46,0,66,3,1)
		for i in 6:
			var y:=span(2,19)
			var x:=roundi(lerpf(0,elbow,minf(1,y/13.0)))+span(-2,1)
			dot(x,y,bark[0] if k==7 else bark[3],span(1,3),span(1,2))
		if k==7:
			for y in range(3,52,5):dot(span(-2,1),y,bark[0],span(1,3))
		elif k==3 or k==11:
			limb(elbow-1,16,-8,3,4,3)
			limb(elbow+1,15,7,2,3,3)
			for y in range(3,21,5):
				dot(elbow+span(-2,3),y,bark[2],1,3)
			dot(elbow+1,12,bark[0],3,4)
			dot(elbow+2,11,bark[3],1,3)
			dot(elbow+1,8,bark[2],3)
		for lobe in sprays:
			var x:int=lobe[0]
			var y:int=lobe[1]
			var start:=clampi(y-17,14,44)
			var sx:=roundi(lerpf(elbow,curve,(start-13.0)/13.0)) if start<26 else roundi(lerpf(curve,0,(start-26.0)/20.0))
			var mx:=roundi(lerpf(sx,x,0.54))+span(-2,2)
			var my:=start+span(3,8)
			limb(sx,start,mx,my,5 if k in [2,3,11] else 4,3,winter)
			limb(mx,my,x,y,3,2,winter)
			var side:=1 if x>0 else -1
			limb(mx,my,mx+side*3,my+7,2,1,winter)
			limb(mx+side*3,my+7,mx+side,my+11,1,1)
			if not winter:continue
			var saved:=r.state
			for j in [-1,1]:
				var tx:int=x+j*span(3,7)
				var ty:=y+span(2,6)
				limb(x,y,tx,ty,2,1,true)
				limb(tx,ty,tx+j*span(1,3),ty+span(2,5),1,1)
				limb(tx,ty,tx-j*span(1,3),ty+span(1,4),1,1)
				if span(0,2)!=0:
					dot(tx-2,ty,ICE,4)
					dot(tx-1,ty+1,SNOW,3)
				if k==5:
					var end:=span(17,32)
					for drop in end:
						var curl:int=roundi(sin(drop*.21)*1.1)+j*(drop>>3)
						dot(tx+curl,ty-drop,bark[3] if drop<end-6 else bark[1])
						if drop%8==2:dot(tx+curl+j,ty-drop,ICE)
			if k in [6,9] and span(0,2)==0:fruit(x,y-2,k==6,true)
			r.state=saved
	func fruit(x:int,y:int,big:bool,snow:bool)->void:
		if big:
			oval(x,y,3,2,Color("86351e"))
			oval(x,y+1,2,2,Color("ed5d18"))
			dot(x-1,y+2,Color("ffb732"),2,2)
			dot(x-1,y+3,Color("613b24"),3)
			if snow:dot(x-2,y+4,SNOW,4)
		else:
			dot(x,y,Color("93293b"),2,3)
			dot(x,y,Color("ff7550"),2,1)
			dot(x+2,y+1,Color("cb2c30"),2,2)
	func tuft(x:int,y:int,w:int,h:int,shade:int,k:int,snow:bool)->void:
		var deep:=colors[shade]
		var mid:=colors[shade+1]
		var sun:=colors[shade+2]
		var glint:=colors[shade+3]
		oval(x,y,w,h,deep)
		for i in 10:
			var angle:=TAU*i/10
			var ax:=x+roundi(cos(angle)*w*.83)
			var ay:=y+roundi(sin(angle)*h*.8)
			oval(ax,ay,span(2,4),span(1,3),deep)
		oval(x-1,y+1,w-1,h-1,mid)
		oval(x-(w>>2),y+(h>>2),maxi(2,roundi(w*.68)),maxi(2,roundi(h*.58)),sun)
		# Leaf sprays follow the upper-left light, with broken bands of shadow
		# at their base. Needle clusters spread horizontally on mountain pines.
		for j in (w*h/2+18):
			var a:=r.randf()*TAU
			var rad:=sqrt(r.randf())
			var lx:=cos(a)*rad
			var ly:=sin(a)*rad
			var ax:=x+roundi(lx*w)
			var ay:=y+roundi(ly*h)
			var l:=ly-lx*.32+r.randf_range(-.53,.67)
			var col:=glint if l>.86 else sun if l>.15 else mid if l>-.51 else deep
			var size:=span(1,3)
			if k==2:
				dot(ax-2,ay,col,size+2)
				dot(ax+1,ay+1,col,2)
			elif k==8:
				dot(ax,ay,col,1,size+1)
				dot(ax+1,ay-1,col)
			elif k in [1,10]:
				dot(ax-1,ay,col,3)
				dot(ax,ay+1,col,1,size+1)
				if size==2:dot(ax-1,ay+1,col)
			elif k==0:
				dot(ax,ay,col,size+1)
				dot(ax+1,ay-1,col,1)
			else:
				dot(ax,ay,col,size,1+int(size==3))
				dot(ax-1,ay-1,col)
			if l>.97 and j%3==0:dot(ax,ay+1,colors[5],2)
		if snow:
			oval(x-1,y+roundi(.54*h),w-1,maxi(2,h/3),ICE)
			for i in w+4:
				var a:=r.randf_range(-.88,.88)
				oval(x+roundi(a*w),y+roundi((.83-absf(a)*.32)*h),span(1,4),span(1,2),SNOW)
	func trailing(x:int,y:int,w:int,shade:int)->void:
		for dx in range(-w,w,3):
			var l:=span(14,28)
			var lean:=span(-4,4)
			for j in l:
				var a:=x+dx+roundi(sin(j*.18+dx)*1.3+lean*j/float(l))
				dot(a,y-j,colors[shade],2)
				if span(0,5)>0:dot(a-1,y-j,colors[shade+span(1,2)],1+int(j%4==0))
				if j%4==0:dot(a+1,y-j-1,colors[shade+1],2)
	func tree(k:int,s:int,alt:bool)->void:
		sprays=BOUGHS[k]
		if alt:
			sprays=sprays.duplicate(true)
			for b in sprays:
				b[0]=roundi(b[0]*.90)+span(-2,3)
				b[1]+=span(-3,1)
				b[2]+=span(-1,1)
		var bare:=s==3 and k not in [2,8]
		shadow(16 if k in [7,8] or bare else 30,5 if bare else 6,s==3)
		for swatch in RAMPS[PALETTES[k][s]].split(" "):colors.append(Color(swatch))
		var bark_set:="493333 835036 bc7948 634034"
		if k==2:bark_set="492a2e 98462e d68646 693327"
		if k==7:bark_set="54454b cbbfa7 fff3d9 806958"
		if k in [0,3,5,11]:bark_set="433339 765442 b9885e 583d30"
		for swatch in bark_set.split(" "):bark.append(Color(swatch))
		trunk(k,bare)
		if not bare:
			for b in sprays:
				var x:int=b[0]
				var y:int=b[1]
				var shade:=clampi(roundi((y-35)*0.053-x*.022),0,2)
				if k==5:trailing(x,y,b[2],shade)
				tuft(x,y,b[2],b[3],shade,k,s==3)
				if k==6 and s==2:fruit(x+span(-5,3),y-4,true,false)
				if k==9 and s==2:
					for i in 3:fruit(x+span(-5,4),y+span(-5,1),false,false)
				if k==4 and s==0 or k==9 and s==0:
					for i in 9:
						var ax:=x+span(-7,7)
						var ay:=y+span(-6,6)
						dot(ax,ay,colors[5],2,2)
						dot(ax-1,ay-1,colors[4],4)
						dot(ax,ay-1,Color("f7a738") if k==9 else Color("db7282"))
		if s==3:
			for j in 5:oval(span(-9,8),span(-2,1),span(2,5),1,SNOW)
		elif s==2 and k not in [2,8] or s==0 and k in [4,9]:
			for j in 16:
				var a:=span(-26,26)
				var b:=span(-4,4)
				dot(a,b,colors[1],3)
				dot(a+1,b+1,colors[span(3,5)],2)
	func flowers(k:int,s:int)->void:
		shadow(14,3,s==3)
		var woody:=k<3
		var bloom:bool=s==[0,0,0,1,2,1,1,2][k]
		var early:=s==0 and k in [0,2]
		var gold:=k==7 and s>=2
		var dry:=s==3 or gold or s==2 and k in [0,1,3,5,6]
		var swatches:String=["d33880 fe74b7 ffd3ed","c24265 ff8894 ffdac5","df841c ffca20 fff492","584294 8971ee dbd8ff","b692b5 fff2ee ffffff","bc4926 f67e23 ffd855","c22952 f54e77 ffaeb0","986233 dba85d fde6a4"][k]
		for swatch in swatches.split(" "):colors.append(Color(swatch))
		for swatch in RAMPS[15 if dry or early else 4 if s==1 else 7].split(" "):bark.append(Color(swatch))
		if woody:
			for n in 8:
				var x:=span(-12,12)
				var y:=span(8,16)
				limb(x/3,1,x,y,2,1,s==3)
				limb(x,y,x+span(-4,4),y+span(1,5),1,1)
				if s==3:
					oval(x,y,4,2,ICE)
					oval(x-1,y+1,4,1,SNOW)
				elif early:
					# Forsythia and azaleas unfurl on mostly bare twigs.
					limb(x/2,3,x+signi(x)*2,y+2,1,1)
					dot(x-1,y+1,colors[0],3,2)
					dot(x,y+2,colors[1],2,2)
				else:
					oval(x,y-3,5,5,bark[0])
					oval(x-1,y-1,4,4,bark[2])
			if s!=3 and not early:
				for n in 55:
					var x:=span(-13,12)
					var y:=span(4,14)
					dot(x,y,bark[span(1,4)],3,2)
					dot(x-1,y+1,bark[span(2,5)],2)
		else:
			for n in 24:
				var x:=span(-10,10)
				var dx:=span(-5,5)
				var h:=span(4,11) if s!=3 or gold else span(1,5)
				var col:=bark[span(2,4)]
				if k in [3,5] and s!=3:h+=span(0,4)
				for j in h:
					var xx:=x+roundi(dx*pow(float(j)/h,2.0))
					dot(xx,j,bark[0],2,2)
					dot(xx,j,col)
					if j==h-1:dot(xx,j+1,bark[5])
		if bloom or gold:
			var count:int=[18,11,30,4,7,5,7,7][k]
			for i in count:
				var x:=span(-13,12) if woody else roundi(lerpf(-11,11,float(i)/float(count-1)))+span(-1,1)
				var y:=span(8,17) if woody else span(9,18)
				if not woody:limb(x/2,2,x,y,1,1)
				if early:limb(x/3,3,x,y,1,1)
				if k==7:
					for j in 6:
						var px:=x+signi(x)*(j/3)
						dot(px,y+j,Color("754044") if s==2 else colors[1],2)
						dot(px-1,y+j,SNOW if s==3 else colors[2])
				elif k==2:
					dot(x-1,y,colors[1],3,2)
					dot(x,y+1,colors[2],1,4)
					dot(x+1,y-1,colors[0])
				else:
					dot(x-2,y,colors[0],5,2)
					dot(x-1,y+2,colors[1],3,5)
					dot(x-2,y+1,colors[1],5,2)
					dot(x-1,y+2,colors[2],2)
					dot(x,y,Color("ffdc59") if k!=5 else colors[0])
					if k==4:
						dot(x,y+3,colors[1])
						dot(x+3,y,colors[1])
					if k==5:
						dot(x-3,y+2,colors[2],2)
						dot(x+2,y+2,colors[2],2)
						dot(x,y+3,colors[1])
					if k==3:
						dot(x,y+4,colors[1],2,3)
						dot(x+2,y-1,colors[0],2,2)
		if s==3:
			oval(0,2,13,2,ICE)
			oval(-2,3,11,2,SNOW)
