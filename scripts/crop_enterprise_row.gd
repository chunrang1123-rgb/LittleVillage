extends "res://scripts/crop_enterprise_art.gd"
## Close-up of the front ridge in the same view. Draw the hand-work tools
## and overlaid bird's-eye row independently from the landscape clock.
const GLINT:="ffe28b"
const WET:="513a37"
const SHINE:="b9edff"
const PAD_X:=[-1,0,1,0]
const PAD_Y:=[0,-1,0,1]
const GOLDEN:="fbcb4f"

func draw_row(canvas,work,id:String,clock:float)->void:
	c=canvas
	t=clock
	crop=id
	_bed()
	var harvest:bool=work.mode=="harvest"
	var water:bool=work.mode=="water"
	for i in work.steps():
		var x:=roundi(work.hole(i))
		var y:=239
		var past:bool=i<work.index
		var current:bool=i==work.index
		if current and not harvest:
			disk(x,y-3,32,Color("ffe6a025"))
			if not water:
				r(x-24,y-1,48,2,GOLDEN)
				for dx in [-24,24]:r(x+dx,y-7,2,10,GLINT)
		if not harvest or not past:
			for k in range(-4,5):r(x-17+absi(k)*2,y-3+k,34-absi(k)*4,1,WET if water and past else "653b29")
		if not water and not harvest:
			if past:
				disk(x,y-6,5,"d9a44f")
				disk(x,y-8,4,GLINT)
				r(x-5,y-11,5,3,WHITE)
				r(x+1,y-7,3,2,"98622f")
			elif current:
				for j in [-1,1]:
					line(x+j*10,y-28,x,y-21,GLINT,3)
		elif not harvest or not past:
			c.draw_set_transform(Vector2(x,y-4),0,Vector2.ONE*(2.05 if current else 1.66))
			_plant(0,0,1. if harvest else .37,i)
			c.draw_set_transform(Vector2.ZERO)
			if past and water:
				for j in 4:
					disk(x-13+9*j,y-16-j%2*6,2,SHINE)
		if past:
			r(x-10,255,21,2,GLINT)
			r(x-7,257,15,1,"b59852")
	if harvest:_harvest(work)
	elif water:_water(work)
	else:_sow(work)
	_pop(work)
	c=null

func _bed()->void:
	if tier>=2:
		_planter()
		return
	r(0,164,640,196,"946442")
	for j in 7:
		r(0,164+j*3,640,3,Color("537739").lerp(Color("abb350"),j*.11))
	for x in range(0,640,8):
		var h:=posmod(x*29,11)
		r(x,160-h,4,13+h,"50743d")
		r(x+4,164-h,3,7+h,"91ae4a")
		if x%56==0:disk(x,158-h,2,"ffdc89")
	r(0,178,640,9,"543826")
	r(0,181,640,4,"c5844b")
	r(0,185,640,75,"ae6f41")
	r(0,258,640,3,"7b4a34")
	r(0,261,640,7,"553628")
	r(0,268,640,92,"977143")
	r(0,268,640,4,"c59356")
	for j in 355:
		var x:=(89*j+11*j*j)%640
		var y:=186+j*13%73
		r(x,y,3+j%7,2,"81462e" if j%3==0 else "c8884c")
		if j%7==0:r(x+1,y+2,5,2,"774a34")
		r(x,277+j*17%80,5+j%6,2,"87623f" if j%2 else "bf935d")
	for j in range(0,640,6):
		var ridge:=posmod(j*19,7)
		r(j,183-ridge,6,3,"d89953")
		r(j,254+ridge/2,5,3,"885231")
	for i in 13:
		var x:=12+i*54
		for side in [0,1]:
			var y:=348+i%5
			line(x,y,x+4+6*side,y-8+side*5,"737735",4)
			line(x-4,y,x-8,y-4,"b3b148",3)

func _avatar(x:float,y:float,walk:bool,face:float)->void:
	c.draw_set_transform(Vector2(roundf(x),roundf(y)),0,Vector2(2.2,2.2))
	Actor.draw_actor(c,Vector2.ZERO,Vector2(face,0),walk,t*10.,false,false,outfit)
	c.draw_set_transform(Vector2.ZERO)

func _reach(x:float,y:float,dx:int,dy:int)->void:
	line(x-4,y-36,x+dx,y+dy,"3c2d28",10)
	line(x-4,y-36,x+dx,y+dy,"ce8d57",7)
	line(x-2,y-38,x+dx-3,y+dy-2,"ecba65",3)
	r(x+dx-5,y+dy-4,9,8,"efb579")
	r(x+dx-5,y+dy-4,8,3,"ffe5a0")

func _sow(h)->void:
	var x:float=h.cursor()
	_avatar(x-50,217,true,1)
	_reach(x-50,217,16,-34)
	# Burlap bag and a dotted drop line. Marker aligns with the seed at x.
	r(x-36,181,31,24,"6e3d2c")
	r(x-34,179,27,23,"d5a75e")
	r(x-36,179,32,5,"f0ca74")
	for j in 5:disk(x-29+j*5,177+posmod(j*7,3),3,GLINT)
	r(x-27,190,15,3,"9a6130")
	for y in range(203,231,7):r(x-1,y,2,4,"fff9c9")
	disk(x,195,6,"6a3829")
	disk(x,194,5,GOLDEN)
	r(x-2,191,3,3,WHITE)
	if absf(x-h.hole(h.index))<=24:
		c.draw_arc(Vector2(x,194),10,0,TAU,16,Color(GLINT),2)

func _water(h)->void:
	var x:float=h.hole(h.index)
	var y:=174
	var tilt:bool=h.hold!=""
	_avatar(x-81,214,false,1)
	_reach(x-81,214,18,-32)
	c.draw_arc(Vector2(x-54,y-3),10,PI,TAU,14,Color("2a5663"),4)
	c.draw_arc(Vector2(x-54,y-3),10,PI,TAU,14,Color("94bdc0"),2)
	r(x-69,y-1,33,22,"17485c")
	r(x-66,y,27,18,"69adbc")
	r(x-63,y,6,18,"95d3cb")
	r(x-69,y-3,33,4,"dbebcd")
	line(x-47,y+14,x-18,y-(0 if tilt else 12),"286074",8)
	line(x-47,y+12,x-18,y-(0 if tilt else 12),"b8dfd1",4)
	r(x-21,y-(3 if tilt else 15),9,9,"f0c168")
	if tilt:
		for j in 14:
			var u:=fposmod(t*2.1+j*.09,1)
			r(x-14+(j%5+4)*u*3,y+3+u*49,3,6,"c9eeff" if j%2 else "72cfe8")
	for j in [0,1,2]:r(x-19+j*2,y+(-1 if tilt else -13),1,3,"756848")
	# The colored band is the exact full-credit interval.
	r(x+37,157,20,85,DARK)
	r(x+40,160,14,79,"316276")
	r(x+34,239-71*.85,26,71*.30,"a7e97a")
	if tilt:
		r(x+41,239-h.pour*71,12,h.pour*71,SHINE)
		r(x+33,238-h.pour*71,28,3,WHITE)

func _harvest(h)->void:
	var x:float=h.hole(h.index)
	_avatar(x-59,217,false,1)
	_reach(x-59,217,20,-24)
	r(x-41,190,23,6,"805733")
	r(x-41,190,23,2,"de9c4a")
	line(x-22,195,x-1,180,"354139",6)
	line(x-22,195,x-1,201,"354139",6)
	line(x-20,193,x-2,180,"f0f4cb",4)
	line(x-20,194,x-3,200,"dfd5a7",3)
	c.draw_arc(Vector2(x,208),35,0,TAU,26,Color(GLINT),2)
	disk(x-20,193,3,"d89f58")
	# Four direction buttons are also the mouse hit regions.
	for j in 4:
		var p:=Vector2(230+j*60,296)
		var hit:bool=h.target()==j
		var hue:=DARK if hit else WHITE
		disk(p.x,p.y,22,DARK)
		disk(p.x,p.y-2,19,GOLDEN if hit else "426253")
		var dir:=Vector2(PAD_X[j],PAD_Y[j])
		var tip:=p+dir*10-Vector2(0,2)
		c.draw_line(tip,tip-dir*19,Color(hue),3)
		for signum in [-1,1]:c.draw_line(tip,tip-dir*9+dir.orthogonal()*8*signum,Color(hue),3)
	for i in 4:
		r(547-i*2,293+i*6,56+i*4,6,"725039")
		r(548-i*2,294+i*6,54+i*4,3,"e6b566")
	for j in h.index:disk(559+j*10,294-j%2*6,6,produce)
	r(540,292,68,6,"efc176")

func _pop(h)->void:
	if h.feedback<=0:return
	var u:float=1.-h.feedback/.46
	var x:float=h.hole(h.previous)
	var y:=230-33*u
	for j in 9:
		var a:=j*2.4
		var k:=roundi(5-3*u)
		r(x+cos(a)*u*48,y+sin(a)*u*24,k,k,[Color("e09d74"),Color(WHITE),Color(GLINT)][h.mark])
	if h.mode=="harvest":disk(lerpf(x,571,u),210-65*sin(PI*u)+80*u,7,produce)
	elif h.mode=="sow":disk(x,190+46*u,4,GLINT)

# No meadow or snow under the grow bench. The wood of the tunnel gives
# way to galvanized, drip-fed planters inside the taller bays.
func _planter()->void:
	var frame:=Color("76553a" if tier==2 else "34434a")
	var rim:=Color("e7b971" if tier==2 else "c8ded8")
	var base:=Color(["","","a67e54","78918a","a5775a","577585","4c5272"][tier])
	r(0,152,640,208,base)
	for x in range(-160,800,40):
		line(320+(x-320)*.46,152,x,360,Color(frame,.55),2)
	for y in [158,173,190,224,264,313,358]:
		r(0,y,640,2,frame)
		r(0,y+2,640,2,Color(rim,.51))
	r(0,168,640,105,frame)
	r(0,170,640,5,rim)
	r(0,178,640,77,"9f613d")
	for i in 360:
		var x:=posmod(i*83+i*i*7,640)
		var y:=180+posmod(i*13,69)
		r(x,y,3+i%6,2,"78412e" if i%3 else "cd884c")
	if tier>=3:
		r(0,182,640,6,"243e43")
		r(0,182,640,2,"518180")
		for x in range(15,640,49):
			r(x,180,7,11,"297f9e")
			r(x+1,181,3,6,"97e2ee")
	r(0,254,640,14,frame)
	r(0,255,640,10,rim)
	for x in range(5,640,53):
		r(x,255,6,10,frame)
		r(x+1,257,3,3,"fbefcd")
	for x in [14,601]:
		r(x,266,24,83,frame)
		r(x+4,269,10,78,rim)
		r(x-6,344,36,7,frame)
	if tier==4:
		for y in [275,284]:
			r(0,y,640,6,"734734")
			r(0,y,640,3,"f9b34e")
	if tier>=5:
		for x in range(28,640,89):
			r(x,258,20,4,"207865")
			r(x+2,258,15,3,"67f4db")
