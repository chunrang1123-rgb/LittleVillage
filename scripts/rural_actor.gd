extends RefCounted
## Original integer-pixel silhouettes. Each row is a palette of shapes.
## A canvas item (or a QA recorder with the same draw_rect API) receives the
## draw commands. Keeping geometry pure allows tests without a display.
const Art = preload("res://scripts/minhwa_art.gd")
const Wear = preload("res://scripts/wear_art.gd")
const INKS := {
	"k":"#302c30","h":"#593a30","a":"#85583e","s":"#e9b688","n":"#c78461",
	"u":"#f3dbb2","b":"#967043","t":"#c89c50","l":"#f0d483",
	"y":"#c89a56","e":"#956658","j":"#315664","d":"#4f8991","z":"#79aaa6",
	"p":"#354b55","q":"#56717b","r":"#794e3c","v":"#b28461","w":"#d2985b",
	"g":"#f6d59a","m":"#4a3432","f":"#7f503c","o":"#b97c4d","c":"#deab71",
	"i":"#efc891","x":"#467d72","N":"#9bc3ab"
}
static func orientation(facing:Vector2)->int:
	if absf(facing.x)>=absf(facing.y) and absf(facing.x)>0:
		return 1 if facing.x>0 else 3
	return 2 if facing.y<0 else 0

static func _r(c,p:Vector2,x:int,y:int,w:int,h:int,t:String,flip:=false)->void:
	if w<=0 or h<=0: return
	c.draw_rect(Rect2(p+Vector2(-x-w+1 if flip else x,y),Vector2(w,h)),Color(INKS[t]))

static func _shapes(c,p:Vector2,list:Array,flip:=false)->void:
	for v in list:
		_r(c,p,v[0],v[1],v[2],v[3],v[4],flip)

static func _shadow(c,p:Vector2,w:int)->void:
	if c is CanvasItem:
		# An ink-like contact shadow follows the feet without a hard bar.
		for j in range(3):
			var oval := PackedVector2Array()
			for i in range(20):
				var a := TAU*float(i)/20.0
				oval.append(p+Vector2(cos(a)*float(w)*0.5*(1.0-j*0.15),1+sin(a)*(3.8-j*0.7)))
			c.draw_colored_polygon(oval,Color(0.13,0.21,0.16,0.12+j*0.045))
		return
	c.draw_rect(Rect2(p-Vector2(floori(w*0.5),2),Vector2(w,3)),Color("#243b3288"))
	c.draw_rect(Rect2(p-Vector2(floori(w*0.5)-3,3),Vector2(w-6,5)),Color("#243b3266"))

# A four-beat idle/stride gait retains the full-body cardinal direction.
static func sprite_frame(facing:Vector2,walking:bool,phase:float)->int:
	var frame := 0
	if walking:
		frame = [0,1,0,2][clampi(floori(fposmod(phase,TAU)*4.0/TAU),0,3)]
	return orientation(facing)*4+frame

static func draw_actor(c,p:Vector2,facing:Vector2,walking:bool,phase:float,mounted:=false,running:=false,outfit:Dictionary={})->void:
	if not c is CanvasItem: p=p.round()
	var d:=orientation(facing)
	var cycle:=sin(phase) if walking else 0.0
	var step:=roundi(cycle*(5 if running else 3))
	var bob:=roundi(absf(cycle)*(2 if running else 1))
	if not outfit.is_empty():
		_shadow(c,p,(63 if d in [1,3] else 37) if mounted else 22)
		Wear.draw(c,p,d,cycle,running,mounted,outfit)
		return
	if mounted:
		# Mounted sprites have their own matching saddle pose, reins, full-body
		# orientation and walking silhouette. Their anchor is still the hoof.
		if c is CanvasItem and Art.texture("mounts") != null:
			var stride_frame := 1 if walking and absf(cycle)>0.48 else 0
			var rise_px := absf(cycle)*(2.0 if running else 1.0)
			var width := 76 if d in [1,3] else 50
			_shadow(c,p,width-13)
			var mirror_stride := d in [0,2] and stride_frame==1 and cycle<0.0
			if Art.sprite(c,"mounts",d*2+stride_frame,Rect2(p+Vector2(-width/2.0,-62-rise_px),Vector2(width,62)),Color.WHITE,true,mirror_stride):
				return
		var stride:=roundi(cycle*(6 if running else 4))
		var rise:=roundi(absf(cycle)*(3 if running else 2))
		if d in [0,2]: _mount_vertical(c,p,d==2,stride,rise)
		else: _mount_profile(c,p,d==3,stride,rise)
		return
	_shadow(c,p,22)
	# Keep the original ground anchor and collision footprint.
	if c is CanvasItem:
		var frame := sprite_frame(facing,walking,phase)
		var rise := absf(cycle)*(1.45 if running else 0.65) if walking else 0.0
		var mirror_stride := d in [0,2] and frame%4==2
		if Art.sprite(c,"characters",frame,Rect2(p+Vector2(-23,-42-rise),Vector2(46,42)),Color.WHITE,true,mirror_stride):
			return
	if d in [0,2]: _vertical(c,p,d==2,step,bob,false)
	else: _profile(c,p,d==3,step,bob,false)

static func _hat(c,p:Vector2,flip:=false)->void:
	_shapes(c,p,[[-11,-34,23,4,"k"],[-10,-34,21,3,"b"],[-10,-34,21,1,"l"],
		[-8,-36,17,3,"b"],[-7,-38,15,4,"k"],[-6,-38,13,4,"t"],
		[-6,-37,11,1,"l"],[-7,-34,15,2,"t"],[-6,-35,13,1,"a"],[-5,-38,5,1,"l"]],flip)

static func _vertical_leg(c,p:Vector2,x:int,y:int,far:bool)->void:
	_shapes(c,p+Vector2(x,y),[[-1,-11,6,11,"k"],[0,-10,4,9,"p" if far else "q"],
		[1,-9,2,5,"j"],[-1,-3,6,4,"k"],[0,-3,5,3,"r" if far else "v"],[0,0,5,1,"r"]])

static func _vertical(c,feet:Vector2,back:bool,stride:int,bob:int,seated:bool)->void:
	var p:=feet-Vector2(0,bob)
	if not seated:
		_vertical_leg(c,feet,-6,stride-1,stride<0)
		_vertical_leg(c,feet,2,-stride-1,stride>0)
	_shapes(c,p,[[-7,-24,15,15,"k"],[-10,-22,21,10,"k"],[-9,-22,19,8,"e"],
		[-8,-23,17,8,"y"],[-7,-23,3,3,"l"],[5,-23,3,3,"l"]])
	var arm:=clampi(floori(stride*0.6),-2,2) if not seated else 0
	for side in [-1,1]:
		var x: int=-11 if side<0 else 8
		_shapes(c,p+Vector2(x,side*arm),[[0,-20,4,9,"k"],[0,-20,3,5,"y" if side<0 else "e"],[0,-15,3,3,"s"],[0,-15,2,2,"u"]])
	if back:
		_shapes(c,p,[[-6,-21,13,12,"j"],[-5,-21,11,11,"d"],[-3,-23,7,13,"k"],
			[-3,-22,7,12,"r"],[-5,-20,11,9,"r"],[-4,-20,9,8,"o"],
			[-4,-19,8,3,"w"],[-3,-16,7,1,"b"],[0,-16,2,2,"g"]])
	else:
		_shapes(c,p,[[-6,-19,13,10,"j"],[-5,-19,11,9,"d"],[-6,-23,3,8,"j"],
			[4,-23,3,8,"j"],[-5,-21,1,5,"z"],[5,-21,1,5,"z"],[-5,-16,2,2,"g"],
			[4,-16,2,2,"g"],[-3,-15,7,4,"j"],[-2,-14,5,2,"d"]])
	_shapes(c,p,[[-6,-11,13,2,"p"],[-4,-26,9,4,"h" if back else "n"],
		[-7,-33,15,11,"k"],[-8,-29,17,5,"k"],[-7,-29,15,4,"h" if back else "s"],
		[-6,-33,13,11,"h" if back else "n"]])
	if back:
		_shapes(c,p,[[-5,-30,11,5,"a"],[-4,-29,2,6,"h"],[2,-30,2,7,"h"]])
	else:
		_shapes(c,p,[[-5,-32,11,8,"s"],[-4,-30,9,4,"u"],[-2,-24,5,2,"s"],
			[-4,-29,2,2,"k"],[3,-29,2,2,"k"],[0,-25,2,1,"n"],[-5,-26,2,1,"n"],[4,-26,2,1,"n"]])
	_hat(c,p)

static func _profile_leg(c,p:Vector2,x:int,y:int,flip:bool,far:bool,forward:int)->void:
	var knee:=floori(forward*0.45)
	var shoe:=x+forward
	var tint:="p" if far else "q"
	_shapes(c,p+Vector2(0,y),[[x-2,-11,6,5,"k"],[mini(x,knee+x)-2,-8,absi(knee)+5,4,tint],
		[mini(knee+x,shoe)-2,-5,absi(forward-knee)+5,4,tint],
		[shoe-2,-3,7,4,"k"],[shoe-1,-3,5,3,"r" if far else "v"],[shoe+1,-3,3,1,"r"]],flip)

static func _profile(c,feet:Vector2,flip:bool,stride:int,bob:int,seated:bool)->void:
	var p:=feet-Vector2(0,bob)
	if not seated:
		_profile_leg(c,feet,1,-2-maxi(0,floori(-stride*0.5)),flip,true,-stride)
	# Narrow torso, forward bib and backward backpack.
	_shapes(c,p,[[-3,-24,11,15,"k"],[-2,-24,9,11,"y"],[-3,-21,9,12,"j"],
		[-1,-20,7,10,"d"],[4,-20,2,10,"z"],[4,-24,3,7,"j"],[5,-19,2,2,"g"],
		[-8,-24,6,14,"k"],[-8,-23,5,12,"r"],[-7,-22,5,9,"o"],[-7,-22,5,2,"w"],[-7,-14,4,2,"b"]],flip)
	if not seated:
		_profile_leg(c,feet,-1,-1-maxi(0,floori(stride*0.5)),flip,false,stride)
	var arm_x:=4 if seated else clampi(floori(stride*0.6),-3,3)
	_shapes(c,p,[[-3,-23,6,8,"k"],[-2,-23,5,6,"y"],[-2,-22,2,5,"l"],
		[mini(-2,arm_x-1),-18,absi(arm_x+1)+3,5,"e"],[arm_x-1,-16,4,4,"k"],
		[arm_x-1,-16,3,3,"s"],[arm_x,-16,2,1,"u"],
		[-3,-27,7,5,"n"],[-6,-33,14,10,"k"],[-5,-33,12,9,"n"],
		[-2,-32,9,8,"s"],[0,-31,7,4,"u"],[6,-29,3,3,"s"],[8,-29,2,2,"u"],
		[3,-24,4,2,"s"],[4,-30,2,2,"k"],[6,-26,2,1,"n"],[-5,-33,5,9,"h"],
		[-2,-32,2,4,"a"],[-2,-28,3,3,"s"],[-1,-27,1,1,"n"]],flip)
	_hat(c,p,flip)

static func _horse_leg(c,p:Vector2,x:int,y:int,stride:int,flip:bool,far:bool)->void:
	var knee:=x+floori(stride*0.5)
	var hoof:=x+stride
	_shapes(c,p+Vector2(0,y),[[x-2,-14,6,6,"f" if far else "o"],
		[mini(x,knee)-2,-9,absi(x-knee)+4,5,"f" if far else "c"],
		[mini(hoof,knee)-1,-5,absi(hoof-knee)+3,4,"f" if far else "o"],
		[hoof-2,-2,5,3,"k"],[hoof-1,-2,3,1,"h"]],flip)

static func _mount_profile(c,p:Vector2,flip:bool,stride:int,bob:int)->void:
	_shadow(c,p,44)
	_horse_leg(c,p,-11,-3,-stride,flip,true)
	_horse_leg(c,p,11,-3,stride,flip,true)
	var b:=p-Vector2(0,bob)
	var sway:=floori(stride*0.5)
	_shapes(c,b,[[-22,-23,9,7,"m"],[-23,-20+sway,8,10,"h"],[-25,-15+sway,5,8,"m"],[-23,-17+sway,2,6,"h"],
		[-17,-25,36,15,"m"],[-19,-23,40,11,"m"],[-18,-23,38,12,"f"],
		[-16,-26,31,14,"o"],[-15,-25,31,8,"c"],[-14,-23,11,8,"o"],[-12,-24,9,3,"i"],
		[11,-27,10,12,"f"],[12,-27,9,10,"o"],[-14,-13,29,3,"f"],
		[-7,-27,15,12,"k"],[-6,-27,13,11,"x"],[-6,-18,13,1,"N"],[-7,-27,14,5,"r"],[-5,-27,11,2,"w"]],flip)
	_horse_leg(c,p,-13,0,stride,flip,false)
	_horse_leg(c,p,12,0,-stride,flip,false)
	_shapes(c,b,[[-17,-22,8,11,"o"],[-16,-21,6,5,"c"]],flip)
	_profile(c,b-Vector2(0,14),flip,0,0,true)
	_shapes(c,b,[[-2,-25,8,7,"p"],[2,-22,5,8,"q"],[2,-17,7,4,"k"],
		[3,-17,5,3,"r"],[1,-21,2,6,"g"],[10,-36,11,15,"m"],[11,-36,10,10,"h"],
		[14,-35,11,14,"f"],[15,-35,9,12,"o"],[17,-34,5,9,"c"],
		[17,-42,4,9,"m"],[18,-42,2,7,"o"],[23,-40,3,8,"m"],[24,-39,1,5,"c"],
		[19,-36,12,13,"m"],[20,-36,10,12,"f"],[21,-35,9,10,"c"],
		[26,-30,9,7,"m"],[26,-30,8,6,"i"],[31,-29,2,2,"h"],[25,-33,2,2,"m"],
		[27,-30,2,6,"r"],[22,-35,2,8,"r"],[20,-29,8,1,"r"],[24,-30,2,2,"g"]],flip)
	# Rein connecting the rider's hand and halter.
	for i in range(6):
		_r(c,b,6+i*3,-30+floori(sin(i*0.5)*3),3,1,"r",flip)

static func _mount_vertical(c,p:Vector2,back:bool,stride:int,bob:int)->void:
	_shadow(c,p,27)
	var b:=p-Vector2(0,bob)
	for s in [-1,1]:
		_horse_leg(c,p,7*s,-5,stride*s,false,true)
	_shapes(c,b,[[-10,-38,21,26,"m"],[-12,-31,25,23,"f"],[-10,-34,21,24,"o"],[-8,-34,17,18,"c"],
		[-8,-14,17,5,"f"],[-9,-32,19,13,"k"],[-8,-31,17,12,"x"],[-8,-20,17,1,"N"],
		[-7,-31,15,8,"r"],[-6,-30,13,3,"w"]])
	_vertical(c,b-Vector2(0,23),back,0,0,true)
	for s in [-1,1]:
		var x: int=-11 if s<0 else 6
		_shapes(c,b+Vector2(x,0),[[0,-34,5,10,"p"],[0,-26,6,4,"k"],[1,-26,5,3,"r"],[2,-28,2,5,"g"]])
	for s in [-1,1]:
		_horse_leg(c,p,8*s,-1,roundi(stride*s*0.4),false,false)
	if back:
		var tail:=floori(stride*0.5)
		_shapes(c,b,[[-11,-22,23,15,"f"],[-10,-22,21,10,"o"],[-8,-21,17,6,"c"],
			[-3,-22,7,7,"m"],[-2,-21,5,10,"h"],[tail-2,-15,5,10,"m"],[tail-1,-14,3,8,"h"]])
	else:
		_shapes(c,b,[[-7,-36,15,20,"m"],[-8,-34,17,13,"f"],[-6,-35,13,16,"c"]])
		for x in [-7,4]:
			_shapes(c,b+Vector2(x,0),[[0,-42,4,10,"m"],[1,-41,2,7,"o"],[2,-40,1,4,"i"]])
		_shapes(c,b,[[-2,-36,5,11,"i"],[-6,-31,2,2,"m"],[5,-31,2,2,"m"],
			[-7,-23,15,7,"f"],[-6,-23,13,6,"i"],[-5,-22,3,2,"h"],[3,-22,3,2,"h"],
			[-7,-25,15,2,"r"],[-7,-31,2,8,"r"],[6,-31,2,8,"r"],[-1,-25,3,2,"g"]])
