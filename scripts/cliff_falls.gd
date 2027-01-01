extends RefCounted
## The origin is the plunge point. Static strata, pines and the water's
## underpainting live on the region, not the save or the gameplay RNG.
const ORIGIN:=Vector2i(116,132)
const SLATE:=["172d38","233c43","334e50","465f59","5c7264","788574","95a18b","bdb99c","e2d7ab"]
const GRANITE:=["1c2941","293958","405571","526f8f","6d8cac","88a6be","a8c6d9","c8e1ef","f4ffff"]
const SOFT:=["113736","1c5041","306b46","548539","83ab41","b4ca53","e0e78b"]
const FROST:=["213847","265566","467687","759cbe","a2c6da","dbf3fd","ffffff"]
const WATER:=["175073","206a8d","2589ad","3eacc9","62cfe2","92e6ed","c7f5f3","f5fff9"]
const ICE:=["254672","34679b","468bbb","70b5d7","9fd5e6","c3e9f7","def8ff","ffffff"]
# Each stone has its own crown, side and cooled face.
# Centre x, top, width, height, illumination and thickness of moss.
const LEDGES:=[
	[-44,-109,46,54,0,3],[-73,-97,38,66,1,3],[-22,-104,29,50,-1,1],
	[39,-113,40,52,0,3],[71,-106,42,55,1,4],[91,-85,18,45,1,1],
	[-53,-98,30,45,1,2],[-24,-94,34,65,-1,0],[30,-98,31,48,-1,0],
	[67,-91,27,43,0,1],[87,-79,32,53,1,3],
	[-83,-78,33,38,0,2],[-58,-70,40,44,0,2],[-36,-64,36,43,-1,1],
	[48,-78,31,48,0,2],[70,-56,37,34,1,2],[26,-65,31,32,-1,0],
	[-93,-55,24,27,1,2],[-75,-54,40,36,1,3],[-43,-44,31,28,-1,1],
	[93,-47,24,25,0,2],[58,-41,37,33,0,1],[77,-34,31,24,1,3],
	[-98,-40,20,20,0,1],[-63,-33,32,20,1,2],[-32,-26,31,20,-1,0],
	[-48,-19,32,13,0,1],[36,-29,35,20,-1,0],[58,-21,32,15,0,1],
	[-82,-23,23,11,1,2],[84,-24,23,12,1,2]]
# Start and impact points, initial and final widths of each vein.
const STREAMS:=[
	[-17,-107,-36,-44,4,3],[16,-105,35,-61,5,2],
	[35,-61,30,-15,4,2],[-36,-44,-32,-14,3,2],
	[-11,-107,-22,-2,13,9],[11,-108,18,-4,13,12],
	[0,-110,-1,0,22,24]]
var im:=Image.create(232,156,false,Image.FORMAT_RGBA8)
var rng:=RandomNumberGenerator.new()
var stone:Array[Color]=[]
var moss:Array[Color]=[]
var water:Array[Color]=[]
var winter:=false

func mark(x:int,y:int,w:int,h:int,k:Color)->void:
	im.fill_rect(Rect2i(ORIGIN.x+x,ORIGIN.y+y,w,h),k)

func clump(x:int,y:int,r:int,shade:int)->void:
	for j in range(-r,r+1):
		var w:=r*2-maxi(0,absi(j)*2-r)
		var tint:=clampi(shade-signi(j)+rng.randi_range(-1,0),0,6)
		mark(x-w+rng.randi_range(-1,1),y,1+w*2,1,moss[tint])
		y+=1

func rock(row:Array)->void:
	var x:int=row[0]
	var y:int=row[1]
	var w:int=row[2]
	var h:int=row[3]
	var light:int=row[4]
	var grass:int=row[5]
	var cap:=maxi(3,roundi(h*.18))
	var indent:=rng.randi_range(1,4)
	var seam:=rng.randi_range(-4,6)
	var cut:=rng.randi_range(1,5)
	var side:=rng.randi_range(-1,1)
	var radius:=w>>1
	for i in h:
		var slant:=roundi(float(i)*side*.12)
		var a:=maxi(0,cap+1-i)+maxi(0,i+indent+2-h)
		var b:=maxi(0,cap*2-2*i)+maxi(0,i+cut+1-h)
		var l:=x-radius+a+slant+int((i+cut)%13<2)
		var r:=x+radius-b+slant-int((i+seam)%11<1)
		if r-l<=2:continue
		mark(l,y+i,r-l,1,stone[0])
		if i==h-1:continue
		var shade:=clampi(3+light-int(i>h*.68)-int(i>h-5),1,4)
		var ridge:=x+seam+slant+roundi(sin(i*.18)*1.3)
		var crack:=clampi(ridge+roundi(float(i)*.14),l+1,r-2)
		mark(l+1,y+i,r-l-2,1,stone[shade])
		if i<cap+1:
			mark(l+1,y+i,r-l-2,1,stone[clampi(6+light-int(i>cap*.6),3,7)])
			mark(l+1,y+i,mini(4,r-l-2),1,stone[7+light])
		else:
			if crack>l+2:
				mark(l+1,y+i,crack-l-1,1,stone[shade+1])
				mark(l+1,y+i,mini(crack-l,indent+1),1,stone[shade+2])
			var right:=mini(r-crack-1,4+indent)
			mark(r-1-right,y+i,right,1,stone[shade-1])
			if i>cap+indent and i<h-cut:
				mark(crack,y+i,1,1,stone[shade-1])
			if (i+seam)%11==1 and r-l>7:
				mark(l+2,y+i,rng.randi_range(3,r-l-4),1,stone[shade-1])
			if i%2==0:
				mark(rng.randi_range(l+1,r-2),y+i,2,1,stone[shade+2])
	# Thin diagonal fractures and lit edges break up the larger stone faces.
	for k in range(2 if h>25 else 1):
		var px:=x+rng.randi_range(-radius+6,radius-6)
		var py:=y+rng.randi_range(cap+1,maxi(cap+2,h-6))
		var run:=mini(radius-4,h+y-py)
		for j in maxi(1,run):
			var xx:=px+floori(j*.52)
			mark(xx,py+j,1,1,stone[1])
			if j%3!=0:mark(xx-1,py+j,1,1,stone[5+light])
	if winter:grass=maxi(1,grass)
	if grass>0:
		for k in range(-radius+5,radius-3,4):
			var tuft:=rng.randi_range(1,grass)
			var yy:=y+rng.randi_range(0,cap>>1)
			var tint:=5 if winter else (5 if k<0 else 4)
			clump(x+k,yy-tuft,tuft,tint)
			if rng.randi()%3==0:
				var drop:=rng.randi_range(3,8)+grass
				for j in drop:
					mark(x+k+int(j>4),yy+tuft+j,2 if j<4 else 1,1,moss[5 if winter else 2+j%3])
					if winter and j<drop-2:mark(x+k-1,yy+tuft+j,1,1,water[4])

func fern(x:int,y:int)->void:
	for i in 5:
		var d:=i-2
		var h:=rng.randi_range(10,15)
		for j in h:
			var xx:=x+roundi(d*j*.4)
			var yy:=y-j+roundi(absf(d)*j*j*.025)
			mark(xx,yy,1,2,moss[1])
			if j%2==1:
				var w:=2 if j>h-4 else 3
				mark(xx-w,yy-1,w,1,moss[3])
				mark(xx+1,yy,w-1,1,moss[4])
				mark(xx,yy-1,1,1,moss[5])

func pine(x:int,y:int,s:int)->void:
	# A wind-pruned pine leans out over the gorge.
	for i in 26:
		var dx:=roundi((i*.34+sin(i*.26)*1.9)*s)
		mark(x+dx-2,y-i,4 if i<15 else 3,1,stone[0])
		mark(x+dx-1,y-i,1,1,Color("995f41"))
	for b in [[-6,-13,12],[14,-18,16],[0,-22,11],[9,-28,11]]:
		var off:int=b[0]
		var by:int=b[1]
		var span:int=b[2]
		for j in 9:mark(x+roundi(5*s+(off-5)*s*j/8.0),y+by+7-(j>>1),2,1,stone[0])
		for j in range(-span,span,3):
			var cy:=y+by+roundi(absf(j)*.27)+rng.randi_range(-1,1)
			clump(x+s*off+j,cy,2 if absi(j)>span*.6 else 3,2)
			if winter or rng.randi()%3==0:
				clump(x+s*off+j,cy-2,1,5 if winter else 4)

static func centre(row:Array,q:float)->int:
	return roundi(lerpf(row[0],row[2],sqrt(q)))

func coat(row:Array,big:bool)->void:
	var n:int=row[3]-row[1]
	var shift:=int(big)
	for i in n:
		var q:=float(i)/n
		var x:=centre(row,q)
		var y:int=row[1]+i
		var w:=roundi(lerpf(row[4],row[5],q)+q*q*1.3)
		var l:=x-(w>>1)
		mark(l-1,y,w+2,1,water[1+shift])
		mark(l,y,w,1,water[3+shift])
		if big:
			var line:=mini(w-3,roundi(w*.28)+int(sin(q*18)*1.1))
			mark(l+1,y,line,1,water[5])
			mark(l+w-3,y,2,1,water[3])
			mark(l+2,y,1,1,water[6])
			if i%24<10:mark(x+1,y,2,1,water[5])
			if w>18:
				mark(x-1,y,3,1,water[3])
				mark(x+3,y,2,1,water[6])
				mark(x+8,y,1,1,water[5])
		else:
			mark(l,y,1,1,water[5+int(i%15<8)])
		if i<5:mark(l,y,w,1,water[6-int(i/2.0)])
		if winter and not big:
			mark(l+1,y,1,1,water[7])
			if i<10:mark(l-2,y,2,1,water[6])

func bake(snow:bool)->Texture2D:
	winter=snow
	rng.seed=73161
	for tone in GRANITE if snow else SLATE:stone.append(Color(tone))
	for tone in FROST if snow else SOFT:moss.append(Color(tone))
	for tone in ICE if snow else WATER:water.append(Color(tone))
	# Deep recess behind spray and the jointed blocks.
	for j in 94:
		var w:=mini(83,mini(55+j,245-j*2))
		mark(-w,j-103,2*w,1,stone[0])
		for k in 4:
			mark(-38+k*18+roundi(sin(j*.14+k)*2),j-103,12,1,stone[1])
	for rock_def in LEDGES:rock(rock_def)
	pine(-75,-81,1)
	# Windscreen shrubs on the brighter bank opposite the red pine.
	for b in [[49,-88,7],[58,-96,6],[65,-90,6],[79,-88,5],[89,-80,5]]:
		for k in 6:
			var dx:=rng.randi_range(-6,6)
			var yy:int=b[1]-rng.randi_range(0,b[2])
			clump(b[0]+dx,yy,3,2+k%2)
			clump(b[0]+dx-1,yy-2,2,5 if winter else 3+k%2)
	for f in [[-90,-65],[-63,-38],[-48,-17],[49,-42],[84,-31],[97,-20],[-89,-19],[45,-86]]:
		if not winter:
			fern(f[0],f[1])
			if f[0] in [-90,-48,45,84]:
				for j in 5:
					var xx:int=f[0]+rng.randi_range(-5,5)
					var yy:int=f[1]-rng.randi_range(4,11)
					mark(xx,yy,1,3,Color("b44959"))
					mark(xx-1,yy+1,3,1,Color("f08783"))
					mark(xx,yy+1,1,1,Color("ffe87a"))
		else:clump(f[0],f[1],3,4)
	# At the foot of the cliff, moss gives way to wet slate.
	for layer in [[31,-13,17,8,0,0],[-32,-16,19,10,0,0],[-39,-11,13,6,0,0],[37,-12,14,7,1,0]]:
		rock(layer)
	for i in 12:
		var xx:=(1 if i%2==0 else -1)*rng.randi_range(23,46)
		mark(xx,-6-rng.randi_range(1,2),rng.randi_range(2,9),1,water[rng.randi_range(0,2)])
	for i in STREAMS.size():coat(STREAMS[i],i>=4)
	# The upstream current remains visible between the two banks.
	for i in 13:
		var w:=21-maxi(0,i-7)
		var tint:=Color("77c6e5").lerp(water[3+int(i>2)+int(i>6)],minf(1.0,i/7.))
		mark(-w,-113+i,w*2,1,tint)
		for j in 4:
			mark(rng.randi_range(-w,w-6),-113+i,rng.randi_range(2,6),1,water[6])
	# The stream strikes the shoulders of the gorge and narrows over the lip.
	for j in 10:
		var xx:=rng.randi_range(-16,14)
		mark(xx,-113,rng.randi_range(1,3),rng.randi_range(2,5),Color("77c6e5"))
	for row in [[-28,-112,16,8,0,1],[24,-111,14,7,1,1]]:
		rock(row)
	return ImageTexture.create_from_image(im)

static func rect(c:CanvasItem,p:Vector2,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),col)

static func sheet(c:CanvasItem,p:Vector2,t:float,i:int,snow:bool)->void:
	var row:Array=STREAMS[i]
	var wide:=i>=4
	if snow and not wide:return
	var n:int=row[3]-row[1]
	for j in (29 if i==6 else 15 if wide else 8):
		var u:=fposmod(t*(.89+(j%4)*.12)+j*.381+i*.91,1.0)
		var q:=.25*u+.75*u*u
		var shift:float=lerpf(row[4],row[5],q)*(.42*sin(j*141.7+i*.4)) if wide else 0.
		var x:=centre(row,q)+roundi(shift+sin(j*.4+q*4.1)*.6)
		var y:=floori(q*n)
		var len:=mini(n-y,roundi(3+(j%6+5)*u))
		var w:=2 if wide and j%3==0 else 1
		var ink:=Color("f7ffffd0") if j%4==0 else Color("c0ffff9e")
		if j%5==2:ink=Color("267cba67")
		if y<10:x=centre(row,mini(1.0,q+len*.3/n))+roundi(shift)
		rect(c,p,x,row[1]+y,w,len,ink)
		if len>6:rect(c,p,x-1,row[1]+y+len,1,2,Color("ecfffed0"))
	# Short fans of spray form on each stone before water spills below.
	for j in (5 if wide else 4):
		var u:=fposmod(j*.271+i*.296+t*1.3,1.0)
		var dx:=roundi((u*5+1)*(1 if j%2==1 else -1))
		var dy:=roundi(-1-3*sin(PI*u))
		rect(c,p,row[2]+dx,row[3]+dy,1,2,Color("eeffffe8"))
		rect(c,p,row[2]-5+2*j,row[3]-1+int(j%2),2,1,Color("a5eef7"))
	rect(c,p,row[2]-2,row[3]-3,3,3,Color("e7ffff"))

static func foam(c:CanvasItem,p:Vector2,t:float)->void:
	for i in 5:
		var u:=fposmod(t*.62+i*.2,1.0)
		var radius:=roundi(21+u*29)
		for j in range(-6,7):
			if (i*2+j)%5==0:continue
			var y:=roundi((7+u*11)*sqrt(1-j*j/42.0)+1)
			var x:=roundi(radius*j/6.0)
			rect(c,p,x,y,6,1,Color(.7,1,1,(1-u)*.8))
	# Eddies rise and thin without touching the walkable shore.
	for i in 23:
		var u:=fposmod(i*.29+t*.83,1.0)
		var x:=roundi(sin(i*13.75)*(22+u*18))
		var y:=roundi(-u*19+3*cos(i*34.8))
		var r:=roundi(7+u*5)
		for k in range(-1,2):
			var w:=r-3*absi(k)
			rect(c,p,x-w,y+k*3,2*w,3,Color(.7,1,1,.18*(1.0-u)))
	for i in 23:
		var x:=-33+i*3
		var weight:=absf(x*.03)
		var u:=fposmod(t*.7+i*.29,1.0)
		var y:=roundi(sin(t*4+i*1.8)*1.8+cos(x*.17)*1.8-4*weight)
		var h:=roundi((4+absf(sin(t*4.5+i*7.8))*4)*(1.-.65*weight))
		rect(c,p,x-3,y-h,8,h+6,Color("90def0"))
		rect(c,p,x-2,y-h-1,6,h+4,Color("bedff6" if i%3==0 else "bcf4f7"))
		rect(c,p,x-1,y-h-3,4,h+1,Color("f8ffff"))
		rect(c,p,x,y-h-4,2,3,Color("d0ffff"))
		rect(c,p,x-2,y+3,4,1,Color("edfffb"))
		rect(c,p,x+2,y+roundi(u*8)+5,3,1,Color(.8,1,1,1.0-u))
	for i in 7:
		var u:=fposmod(i*.246+t*.94,1.0)
		var x:=roundi(sin(i*14.6)*(26+u*8))
		var y:=roundi(-u*14)
		var r:=roundi(4+u*3)
		rect(c,p,x-r,y,2*r,4,Color(.94,1,1,.6*(1.-u)))
		rect(c,p,x-r+2,y-3,2*r-4,3,Color(.94,1,1,.48*(1.-u)))
	for i in 46:
		var u:=fposmod(t*(1.2+.13*(i%5))+i*.382,1.0)
		var x:=roundi((1 if i%2==1 else -1)*(i*7%24+u*20))
		var y:=roundi(-4*u*(1-u)*(7+i*13%17)+4*u-2)
		rect(c,p,x,y,1+i%2,2,Color("e4fffeec"))

static func paint(c:CanvasItem,p:Vector2,t:float,snow:bool)->void:
	var key:=&"solnae_falls_ice" if snow else &"solnae_falls_green"
	if not c.has_meta(key):c.set_meta(key,new().bake(snow))
	p=p.round()
	c.draw_texture(c.get_meta(key),p-Vector2(ORIGIN))
	var clock:=t*.74 if snow else t
	for i in STREAMS.size():sheet(c,p,clock,i,snow)
	for i in 12:
		var x:=-19+3*i
		var y:=roundi(sin(i*3.3+clock*5))
		rect(c,p,x,-105+y,4,3,Color("e6ffffd7"))
		rect(c,p,x,-103+y,2,4,Color("e4ffffac"))
	foam(c,p,clock)
