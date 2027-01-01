extends RefCounted
## Pixel animals in local coordinates. Feet are at zero, positive y is up.
## Each animal has its own coat ramp, gait and ear or tail movement.
const COAT := {
	"chipmunk":["2b1a22","502925","914329","bd6733","ed9947","ffc568","ffe6a2","fffbe1","df8a67"],
	"hare":["2a1922","563638","865a45","ae7d5b","d5a36b","efc58a","ffe7bd","fffbed","e39087"],
	"dog":["301e25","70342a","b85a26","df822f","f9ac42","ffd266","ffe7a7","fffbe3","fa9271","961c2c","eb3432","ff7351"],
	"raccoon":["20192a","392831","664b44","8f6951","b78e64","dac186","fae7b6","fffbe0","da9e85"],
	"pheasant":["1c192c","58303d","96412a","cc5e2c","ef9032","ffc459","ffe7ad","ffffea","fd804d","9a1425","ff3c22","0b3440","00625e","16a076","389bb2","42536d","868996"],
	"deer":["2f1d27","593330","8e5138","b47747","d29456","f2bc73","ffe1a5","fffce0","e99173"]
}
const SHADOW := {"chipmunk":9,"hare":11,"dog":15,"raccoon":15,"pheasant":12,"deer":17}
const STEPS := 12
var img:=Image.create(64,52,false,Image.FORMAT_RGBA8)
var palette:Array[Color]=[]
var dx:=0
var dy:=0
var swish:=0
var bob:=0
var stride:=0
var blink:=false

func dot(x:int,y:int,col:int)->void:
	img.set_pixel(32+x+dx,47-y-dy,palette[col])

func dab(x:int,y:int,w:int,h:int,col:int)->void:
	for line in range(-h,h+1):
		var rad:=roundi(w*sqrt(1.0-pow(float(line)/(h+.35),2)))
		img.fill_rect(Rect2i(32+x+dx-rad,47-y-dy-line,2*rad+1,1),palette[col])

func pen(x:int,y:int,u:int,v:int,col:int,w:=0)->void:
	var n:=maxi(1,maxi(absi(x-u),absi(y-v)))
	for i in n+1:
		dab(x+roundi(float(i)*(u-x)/n),y+roundi(float(i)*(v-y)/n),w,w,col)

func eye(x:int,y:int)->void:
	if blink:
		pen(x-1,y,x+1,y,0)
		return
	dab(x,y,1,1,0)
	dot(x,y+1,7)

func feet(x:int,h:int,back:bool,dark:bool,hoof:=false)->void:
	var step:=stride*(-1 if back!=dark else 1)
	var lift:=maxi(0,swish*(-1 if back!=dark else 1))
	var toe:=x+step
	var knee:=x+step/2+(-2 if back else 0)
	var k:=1 if dark else 2
	var j:=1 if dark else 4
	var shoe:=0 if hoof else (1 if dark else 6)
	pen(x,h,knee,h/2+lift,k,1)
	pen(knee,h/2+lift,toe,2+lift,k,1)
	pen(x+1,h,knee+1,h/2+lift,j)
	pen(knee+1,h/2+lift,toe+1,2+lift,j)
	dab(toe+1,1+lift,1 if hoof else 2,1,shoe)
	if not dark:dot(toe+2,2+lift,5)

func chipmunk()->void:
	# A high curved tail with a light fringe, five dark back stripes.
	dy=bob
	var q:=-12+swish
	pen(-5,4,-9,8,2,2)
	dab(q,12,3,5,1)
	dab(q+2,16,4,3,2)
	dab(q+2,17,4,2,4)
	dab(q+3,16,3,1,5)
	pen(q-2,14,q,9,3,1)
	pen(q-2,15,q,11,4)
	pen(q,17,q+3,18,6)
	pen(q+2,15,q+4,15,1)
	pen(-6,6,-5+stride,1,2,1)
	pen(-6+stride,1,-2+stride,1,5)
	dab(-1,7,7,5,2)
	dab(-1,8,6,4,4)
	dab(2,6,5,3,6)
	for i in 3:
		pen(-6,9-i*2,-2,12-i*2,1)
		pen(-2,12-i*2,4,12-i*2,1)
		if i<2:pen(-2,11-i*2,4,11-i*2,5 if i==0 else 6)
	dab(-5,5,3,2,3)
	pen(4,6,4-stride,2,3,1)
	pen(4-stride,1,6-stride,1,6)
	dy+=1 if swish>0 else 0
	dab(4,15,1,2,1)
	dot(4,15,8)
	dab(7,11,5,4,3)
	dab(8,12,4,3,4)
	dab(9,9,4,2,6)
	pen(4,11,8,12,1)
	pen(5,13,9,14,6)
	pen(5,10,8,11,6)
	eye(9,12)
	dot(13,10,0)
	dot(12,8,2)

func hare()->void:
	# Long black-tipped ears and the bright underside of a bobtail.
	dy=bob
	dab(-11,8+swish/2,3,3,6)
	dab(-12,9+swish/2,2,2,7)
	dab(-2,9,8,7,2)
	dab(-2,10,8,6,3)
	dab(-3,11,7,5,4)
	dab(-3,14,4,2,5)
	dab(3,7,5,4,6)
	dab(-6,7,4,4,3)
	dab(-5,8,4,3,4)
	pen(-8,6,-9+stride,2,2,1)
	dab(-6+stride,1,4,1,5)
	pen(4,6,5-stride,1,3,1)
	dab(6-stride,1,2,1,6)
	for pt in [Vector2i(-7,11),Vector2i(-5,12),Vector2i(-3,13),Vector2i(-4,11),Vector2i(-2,14),Vector2i(0,12)]:
		dot(pt.x,pt.y,3)
	dy+=1 if swish>0 else 0
	pen(9,16,10+swish,26,2,1)
	pen(10,18,11+swish,26,4)
	dab(10+swish,27,1,1,1)
	pen(6,16,1+swish,25,3,2)
	pen(6,17,1+swish,25,5,1)
	pen(6,17,1+swish,25,8)
	dab(1+swish,26,2,1,1)
	dab(8,14,5,5,3)
	dab(9,15,5,4,4)
	dab(10,12,5,2,6)
	dab(11,12,2,2,7)
	pen(9,17,12,17,5)
	eye(11,15)
	dot(15,13,1)
	dot(14,11,8)
	dot(8,12,8)

func dog()->void:
	# Hwanggu's curled tail, cream bib and red kerchief.
	feet(-5,10,true,true)
	feet(9,10,false,true)
	feet(-9,10,true,false)
	feet(6,10,false,false)
	dy=bob
	pen(-11,14,-16,18+swish,2,2)
	dab(-16,19+swish,3,4,3)
	dab(-13,22+swish,5,3,4)
	dab(-10,21+swish,3,2,6)
	pen(-17,19+swish,-15,23+swish,5)
	pen(-14,24+swish,-11,24+swish,6)
	dot(-14,18+swish,1)
	dab(-1,13,12,6,2)
	dab(-1,14,12,5,3)
	dab(-2,15,11,4,4)
	pen(-8,18,3,18,5)
	dab(2,10,8,2,6)
	dab(-9,11,4,4,3)
	dab(-9,12,3,3,4)
	dab(8,13,4,6,6)
	dab(7,13,3,5,4)
	dab(10,13,2,3,7)
	dy+=1 if swish>1 else 0
	# Neckerchief with a windblown end.
	pen(6,19,1,16+swish/2,9,1)
	pen(6,20,0,17+swish/2,10)
	pen(6,19,11,15,9,2)
	pen(6,20,11,16,10,1)
	dot(10,16,11)
	dot(11,14,5)
	dab(14,26,2,2,2)
	pen(14,27,15,30,3,1)
	dab(11,22,7,6,3)
	dab(12,23,6,5,4)
	dab(13,26,3,1,5)
	dab(13,20,6,3,6)
	dab(18,20,3,2,7)
	pen(6,25,6,30,3,2)
	pen(8,26,6,31,4,1)
	pen(6,26,6,29,8,1)
	dot(7,27,2)
	pen(12,25,14,25,6)
	eye(14,23)
	dab(20,21,1,1,0)
	dot(20,22,1)
	pen(16,19,19,19,1)
	if not blink and swish>=0:dab(17,17,1,1,8)

func raccoon()->void:
	# Dark stocking legs and eye mask, broad unbanded tail.
	for x in [-9,-5,6,10]:
		var d:=stride*(-1 if x in [-5,6] else 1)
		pen(x,7,x+d,2,1,1)
		dab(x+d+1,1,2,1,0)
	dy=bob
	pen(-11,10,-20,5+swish,1,3)
	pen(-12,11,-19,7+swish,3,2)
	pen(-13,12,-19,9+swish,4)
	dab(-21,5+swish,2,2,1)
	dab(-1,10,13,7,1)
	dab(-1,12,13,6,2)
	dab(-1,13,12,5,3)
	dab(-2,15,10,3,4)
	pen(-7,17,2,17,5)
	for i in 10:
		var x:=i*2-10
		var y:=10+posmod(i*7,5)
		pen(x,y,x+1,y+1,2 if i%3 else 5)
		dot(x,y-1,3)
	dab(-9,8,3,3,2)
	dab(7,8,3,3,2)
	dy+=swish/2
	dab(15,20,2,3,1)
	dab(9,20,3,3,2)
	dab(9,21,2,2,5)
	dab(9,21,1,1,1)
	dab(12,15,7,5,4)
	dab(11,13,7,4,6)
	dab(15,12,5,2,5)
	dab(9,13,3,3,1)
	pen(10,13,15,15,1,2)
	pen(14,14,17,13,1,1)
	pen(9,17,14,18,6)
	eye(14,15)
	dot(15,14,3)
	dab(19,13,1,1,0)
	dot(18,11,1)

func pheasant()->void:
	for x in [-3,3]:
		var s:=stride*(-1 if x<0 else 1)
		var h:=1+maxi(0,swish*(-1 if x<0 else 1))
		pen(x,9,x-2,6,1,1)
		pen(x-2,6,x+s,h,1)
		pen(x-1,6,x+s+1,h,5)
		pen(x+s-1,h,x+s+3,h,1)
		dot(x+s+1,h,4)
	dy=bob
	# Pointed barred tail on the cock, with a second shorter plume.
	for i in 23:
		var h:=15+roundi(i*(.27+swish*.03))
		var x:=-6-i
		pen(x,h-2+i/9,x,h+2-i/9,1 if i%4==1 else 3)
		dot(x,h+2-i/9,2 if i%4==1 else 5)
		if i<17:
			dot(x,h-3,1 if i%4==0 else 15)
			dot(x,h-4,11)
	dab(0,13,11,6,1)
	dab(1,14,10,6,2)
	dab(6,15,6,5,3)
	dab(7,16,5,4,4)
	pen(10,17,9,21,3,2)
	dab(-2,15,8,4,1)
	dab(-3,16,8,3,15)
	pen(-8,17,-3,19,16,1)
	pen(-8,16,-2,18,6)
	for i in 5:
		var y:=14+i%2
		pen(-7+2*i,y,-6+2*i,y-1,5)
		dot(-6+2*i,y,2)
		dot(i+2,10+i%2,4)
		dot(7+i,13+i%2,1)
	dy+=1 if swish>0 else 0
	dx=swish/2
	dab(10,20,3,3,11)
	pen(7,20,12,19,7)
	pen(7,21,12,20,6)
	dab(11,24,5,4,11)
	dab(11,26,4,2,12)
	pen(7,27,6,29,11)
	pen(8,27,8,30,12)
	pen(9,27,12,28,13)
	pen(7,23,10,22,14)
	dab(13,24,3,3,9)
	dab(13,25,3,2,10)
	dab(14,25,1,1,5)
	pen(16,24,19,23,5)
	pen(16,25,18,24,6)
	if blink:pen(13,25,15,25,0)
	else:dot(14,25,0)

func deer()->void:
	# Korean water deer. Small, antlerless, high rump and wide ears.
	feet(-7,16,true,true,true)
	feet(10,15,false,true,true)
	feet(-11,15,true,false,true)
	feet(6,15,false,false,true)
	dy=bob
	dab(-14,20+swish/2,2,2,6)
	dab(-10,18,5,6,2)
	dab(-11,19,4,5,3)
	dab(-13,20,2,3,5)
	dab(-2,20,13,6,2)
	dab(-2,21,13,5,3)
	dab(-4,23,11,4,4)
	dab(-7,25,7,2,5)
	pen(-10,24,2,23,3)
	pen(-6,17,6,17,5,1)
	pen(-4,16,6,16,6)
	dab(-10,19,4,5,3)
	dab(-11,21,3,4,4)
	dab(7,19,3,5,3)
	dab(6,20,2,4,4)
	pen(7,22,12,29,3,3)
	pen(7,23,12,30,4,2)
	pen(11,21,14,28,5,1)
	pen(12,22,15,28,6)
	dy+=swish/2
	dx+=1 if swish>0 else 0
	pen(14,32,16,37,2,1)
	dab(16,37,2,2,3)
	pen(15,34,17,38,5)
	pen(11,32,6,36+swish,2,2)
	pen(10,33,6,36+swish,5,1)
	pen(10,32,6,36+swish,8)
	pen(7,35+swish,6,36+swish,1)
	dab(14,30,5,5,3)
	dab(15,31,4,4,4)
	dab(18,28,4,3,3)
	dab(18,27,4,2,6)
	pen(17,31,22,28,4)
	pen(16,33,18,32,5)
	dab(16,30,2,1,6)
	eye(16,31)
	dab(22,28,1,1,0)
	dot(21,26,1)
	dot(15,28,2)

func frame(id:String,step:int,moving:bool)->ImageTexture:
	for tint in COAT[id]:palette.append(Color(tint))
	var theta:=step*TAU/STEPS
	swish=roundi(2.0*sin(theta))
	blink=not moving and step==10
	if moving:
		stride=roundi((2 if id=="chipmunk" else 3)*cos(theta))
		bob=roundi(absf(sin(theta))*(4 if id=="hare" else 2))
	match id:
		"dog":dog()
		"raccoon":raccoon()
		"chipmunk":chipmunk()
		"hare":hare()
		"pheasant":pheasant()
		"deer":deer()
	# Outline the joined silhouette once so limbs stay connected as they move.
	var result:=Image.create(64,52,false,Image.FORMAT_RGBA8)
	var rect:=img.get_used_rect()
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if img.get_pixel(x,y).a==0:continue
			result.fill_rect(Rect2i(x-1,y,3,1),palette[0])
			result.fill_rect(Rect2i(x,y-1,1,3),palette[0])
	result.blend_rect(img,rect,rect.position)
	return ImageTexture.create_from_image(result)

static func paint(c:CanvasItem,id:String,p:Vector2,t:float,left:bool,moving:bool,scale:float=1.0)->void:
	if not COAT.has(id) or scale<=0:return
	var freq:=2.2 if moving else .41
	if id=="dog":freq*=1.4
	var step:=posmod(floori(t*freq*STEPS),STEPS)
	var key:=id+str(step+(STEPS if moving else 0))
	if not c.has_meta(&"glade_frames"):c.set_meta(&"glade_frames",{})
	var frames:Dictionary=c.get_meta(&"glade_frames")
	if not frames.has(key):frames[key]=new().frame(id,step,moving)
	var width:int=SHADOW[id]
	for i in 3:
		var w:=width-i*i
		c.draw_rect(Rect2(p+Vector2(-w,i-1)*scale,Vector2(2*w,1)*scale),Color("18233455"))
	var size:=Vector2(-64 if left else 64,52)*scale
	c.draw_texture_rect(frames[key],Rect2(p-Vector2(32,48)*scale,size),false)
