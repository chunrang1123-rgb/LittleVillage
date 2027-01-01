extends RefCounted
## Presentation-only rendering. Coordinates are local to the feet, facing right.
const Art = preload("res://scripts/minhwa_art.gd")
const INK := Color("#412f29")
const WOOD := Color("#bc7941")
const PALE := Color("#f6d598")
const SKIN := Color("#ffcc91")
const IRON := Color("#90aeae")
const SPLASH := Color("#ddffffc0")
# A basket, shovel, or blanket can extend well past the hip. Keep each actor
# centred on the gap between the boots, not the bounds of the carried load.
const HIPS := [0.50,0.54,0.58,0.42,0.54,0.42,0.50,0.44,0.58,0.57,0.51,0.48,0.59,0.525,0.48,0.50]
const KNEES := [0.84,0.90,0.86,0.87,0.88,0.88,0.87,0.88,0.86,0.89,0.90,0.88,0.86,0.90,0.87,0.91]
const SHADE := [Color("#317c77"),Color("#b64940"),Color("#446189"),Color("#bf783d")]
const SEATED := ["sit","lunch","warm"]
const STOOP := ["water","hoe","harvest","gather","shovel","sweep","repair"]
const SPEED := {"sweep":3.0,"repair":5.4,"cook":3.8,"play":5.5,"water":2.45,"hoe":3.45,"wave":5.0}

static func pose(person: Dictionary, t: float, talking: bool) -> Dictionary:
	var act: String = person.activity
	var walking: bool = person.walking
	var phase: float = person.phase
	var direction: Vector2 = person.facing
	var side := -1.0 if direction.x<0.0 else 1.0
	var stride := sin(phase) if walking else 0.0
	# Individual cadence and rest pose survive re-entry and save/load.
	var seed_id:=posmod(String(person.get("id","")).hash(),127)
	var pace:=.86+.024*(seed_id%13)
	var wave := sin(t*float(SPEED.get(act,2.6))*pace+int(person.frame)*1.93+seed_id*.76)
	var breath := sin(t*2.1*pace+int(person.frame)*1.34+seed_id)
	var seated := not walking and act in SEATED
	var working := not walking and not talking and act in STOOP
	var dip := (wave+1.0)*0.5 if working else 0.0
	var lean := 0.045 if walking else 0.012*breath
	if working: lean += 0.04+0.13*dip
	if talking or act in ["talk","wave"]: lean += 0.027*wave
	if talking:
		lean+=maxf(0,sin(t*3.3+seed_id))*.068
	elif walking:
		lean+=.009*(seed_id%6-2)
	else:lean+=.007*(seed_id%5-2)
	var lift := 1.15*absf(stride) if walking else breath*0.26-1.6*dip
	var umbrella: bool = not person.get("covered",false) and act not in ["shelter","warm","sit","lunch","cook"]
	return {"side":side,"lean":lean,"lift":lift,"stride":stride,"wave":wave,"seated":seated,
		"walking":walking,"umbrella":umbrella,"vertical":absf(direction.y)>absf(direction.x)}

# A supporting foot is planted while the other rises and swings from the knee.
# Cutting only the bottom of the atlas frame keeps the upper clothing intact.
static func foot_offset(pose_data: Dictionary, leg: int, phase: float) -> Vector2:
	if not pose_data.walking: return Vector2.ZERO
	var step: float = pose_data.stride*leg
	var lift := maxf(0.0,cos(phase)*leg)*1.9
	if pose_data.vertical: return Vector2(step*0.42,step*1.2-lift)
	return Vector2(step*2.35,-lift)

# The village sheet shows four runners caught mid-stride. Use the original
# upper bodies on jointed legs, so both boots can land when a runner stops.
static func _runner(c: CanvasItem, frame: int, p: Vector2, data: Dictionary, phase: float, alpha: float) -> void:
	var index := frame-12
	var cloth: Color = [Color("#3e4763"), Color("#47658a"), Color("#754641"), Color("#3d404f")][index]
	var shoes: Color = [Color("#633a2a"),Color("#a96033"),Color("#503b39"),Color("#493631")][index]
	var tint := Color(1,1,1,alpha)
	var height: float = [10.0,10.0,6.0,12.0][index]
	var width := 4.2 if frame==15 else 5.5
	_pose_xform(c,p,0,Vector2(data.side,1))
	for sign_x in [-1,1]:
		var stride: float = data.stride*sign_x
		var rise := maxf(0.0,cos(phase)*sign_x)*2.9 if data.walking else 0.0
		var shift := 2.3 if data.vertical else 5.8
		var offset: float = stride*shift if data.walking else sign_x*3.2
		var hip := Vector2(sign_x*2.2,-height-data.lift*0.5)
		var ankle := Vector2(offset,-rise-2.7)
		var knee := hip.lerp(ankle,0.48)+Vector2(0.4+rise,0)
		var shade := (cloth if sign_x>0 else cloth.darkened(0.22))*tint
		c.draw_line(hip,knee,INK*tint,width+1.5)
		c.draw_line(knee,ankle,INK*tint,width+1.5)
		c.draw_circle(knee,width*0.5+0.75,INK*tint)
		c.draw_line(hip,knee,shade,width)
		c.draw_circle(knee,width*0.5,shade)
		c.draw_line(knee,ankle,Color("#f9e8d4")*tint if frame==15 else shade,width)
		var foot := Rect2(ankle+Vector2(-2.7,-1.4),Vector2(6.8,3.9))
		c.draw_rect(foot,INK*tint)
		c.draw_rect(foot.grow(-0.8),shoes*tint)
		c.draw_rect(Rect2(foot.position+Vector2(1,0),Vector2(3,1)),shoes.lightened(0.3)*tint)

static func _body(c: CanvasItem, person: Dictionary, pose_data: Dictionary, p: Vector2) -> void:
	var frame: int = person.frame
	var tint := Color(1.0,1.0,1.0,clampf(person.get("opacity",1.0),0.0,1.0))
	var sheet: String = person.get("sheet","neighbors")
	var tex := Art.world_texture(sheet)
	var src := Art.world_source_box(sheet,frame)
	if not tex or not src.has_area(): return
	var original := sheet=="neighbors"
	var runner := sheet=="village_life" and frame>=12
	var hip: float = HIPS[frame] if original else 0.5
	var knee: float = KNEES[frame] if original else 0.87
	if runner: knee = [0.75,0.75,0.85,0.71][frame-12]
	var scale := minf(40.0/src.size.y,37.0/src.size.x)
	if not runner:scale*=pose_data.get("build",1.0)
	var w := src.size.x*scale
	var h := src.size.y*scale
	var boots := h*(1.0-knee)
	var side: float = pose_data.side
	var lift: float = pose_data.lift
	var joint := p-Vector2(0,boots+lift*0.42)
	if pose_data.seated: joint.y+=boots*0.90
	var mirror := Vector2(side,1.0)
	if runner and not pose_data.seated:
		_runner(c,frame,p,pose_data,person.phase,tint.a)
	elif not pose_data.seated:
		for leg in [-1,1]:
			var x := 0.0 if leg<0 else hip
			var width := hip if leg<0 else 1.0-hip
			var shift := foot_offset(pose_data,leg,person.phase)
			var crop := Rect2(src.position+src.size*Vector2(x,knee),src.size*Vector2(width,1.0-knee))
			var local := Rect2(w*(x-hip),-0.8,w*width,maxf(1,boots+0.8+lift*0.42+shift.y))
			_pose_xform(c,joint+Vector2(shift.x*side*0.55,0),-side*shift.x*0.071,mirror)
			c.draw_texture_rect_region(tex,local,crop,tint,false,true)
	else:
		_pose_xform(c,p,0,mirror)
		c.draw_rect(Rect2(-9,-4,18,5),Color("#914c30")*tint)
		c.draw_rect(Rect2(-9,-4,18,2),PALE*tint)
	var torso := Rect2(src.position,src.size*Vector2(1.0,knee))
	var height := h*knee+lift*0.58
	_pose_xform(c,joint,pose_data.lean*side,mirror)
	if pose_data.has("cloth") and not runner:
		# Keep the head free of cloth colour, including the whole brim of a hat.
		var seam:float=.62 if sheet=="neighbors" else .58
		var hem:=Rect2(torso.position+Vector2(0,torso.size.y*seam),Vector2(torso.size.x,torso.size.y*(1-seam)))
		var cut:=int(round(height*seam))
		c.draw_texture_rect_region(tex,Rect2(-w*hip,-height,w,cut),Rect2(torso.position,Vector2(torso.size.x,torso.size.y*seam)),tint,false,true)
		c.draw_texture_rect_region(tex,Rect2(-w*hip,cut-height,w,height-cut),hem,tint*pose_data.cloth,false,true)
	else:c.draw_texture_rect_region(tex,Rect2(-w*hip,-height,w,height),torso,tint,false,true)
	if runner and frame==12:
		# The postbag extends below the waist. Keep its rounded base on the hip.
		var corner := Rect2(src.position+src.size*Vector2(0,knee),src.size*Vector2(0.29,0.1))
		c.draw_texture_rect_region(tex,Rect2(-w*hip,-0.28,w*0.29,h*0.1),corner,tint,false,true)

static func _line(c: CanvasItem, a: Vector2, b: Vector2, fill: Color, width: float) -> void:
	c.draw_line(a,b,INK,width+1.4)
	c.draw_line(a,b,fill,width)

static func _hand(c: CanvasItem, p: Vector2) -> void:
	c.draw_circle(p,2.6,INK)
	c.draw_circle(p,1.85,SKIN)

static func _steam(c: CanvasItem, p: Vector2, t: float) -> void:
	for i in range(6):
		var f := fposmod(0.38*t+i*0.32,1.0)
		var offset := Vector2(sin(7.0*f+i)*1.8+i%2*3,-10.0*f)
		c.draw_circle(p+offset,0.85+0.68*f,Color(1,0.98,0.89,0.81*(1.0-f)))

static func _barrow(c: CanvasItem, phase: float, season: String) -> void:
	var hub := Vector2(-29,-4)
	c.draw_circle(hub,5.0,INK)
	c.draw_circle(hub,3.8,WOOD)
	c.draw_circle(hub,2.6,Color("#6f4b32"))
	for i in range(4): c.draw_line(hub,hub+Vector2.from_angle(phase*1.7+i*PI*0.5)*3,PALE,1.0)
	_line(c,Vector2(-40,-7),Vector2(-8,-14),WOOD,1.5)
	var art := {"Spring":11,"Summer":10,"Autumn":9,"Winter":0}
	Art.sprite(c,"supplies",art.get(season,0),Rect2(-39,-26,21,15))
	c.draw_rect(Rect2(-41,-15,24,7),INK)
	c.draw_rect(Rect2(-40,-14,22,5),WOOD)
	c.draw_rect(Rect2(-40,-14,22,1),PALE)
	for x in [-38,-21]: c.draw_rect(Rect2(x,-14,2,5),Color("#935537"))

static func _umbrella(c: CanvasItem, frame: int, lift: float) -> void:
	var top := -42.0-lift
	var color: Color = SHADE[frame%SHADE.size()]
	_line(c,Vector2(11,-15),Vector2(3,top-8),IRON,1.1)
	_hand(c,Vector2(11,-15))
	c.draw_rect(Rect2(2,top-10,2,4),INK)
	# Ribs end at different heights to give the canopy a scalloped edge.
	var rim := [Vector2(-16,top+4),Vector2(-8,top+2),Vector2(2,top+4),Vector2(12,top+2),Vector2(21,top+4)]
	var crown := Vector2(3,top-7)
	for i in range(4):
		var left: Vector2 = rim[i]
		var right: Vector2 = rim[i+1]
		var a := crown.lerp(left,0.55)+Vector2(-2 if i==0 else 0,-3)
		var b := crown.lerp(right,0.55)+Vector2(2 if i==3 else 0,-3)
		var shape := PackedVector2Array([crown,a,left,right,b])
		c.draw_colored_polygon(shape,color.lightened([0.12,0.36,0.10,0.0][i]))
		c.draw_polyline(PackedVector2Array([a,crown,b]),INK,0.88)
		c.draw_line(left,right,INK,1.1)
		c.draw_line(a,left,INK if i==0 else color.darkened(0.22),1)
		if i==3: c.draw_line(b,right,INK,1)
	c.draw_line(crown+Vector2(-3,1),crown+Vector2(-7,3),Color("#fff9d2"),1.4)

static func _work(c: CanvasItem, act: String, u: float, t: float, season: String) -> void:
	var hand := Vector2(8,-14+1.4*u)
	var tip := Vector2.ZERO
	match act:
		"carry","stock":
			var picture := 3 if act=="carry" else 1
			Art.sprite(c,"market_life",picture,Rect2(-5,-22+u,20,15))
			_hand(c,Vector2(-4,-13+u))
		"repair":
			var angle := -1.1+u*0.98
			tip=hand+Vector2.from_angle(angle)*12
			_line(c,hand,tip,WOOD,1.8)
			var edge := Vector2.from_angle(angle+PI*0.5)*4.5
			_line(c,tip-edge,tip+edge,IRON,3.0)
			if u>0.83:
				for n in range(3):
					c.draw_line(tip+Vector2(0,4),tip+Vector2(4+n*2,n*3-1),Color("#ffe486"),1.2)
			_hand(c,hand)
		"sweep","shovel","hoe":
			var rake := act=="sweep"
			tip=Vector2(15+u*6,-1.5-maxf(0.0,-u)*3)
			_line(c,hand-(tip-hand)*0.54,tip,WOOD,1.55)
			if rake:
				for j in range(-3,4):
					c.draw_line(tip-Vector2(2,4),tip+Vector2(j,1),WOOD if j%2==0 else PALE,1.5)
			elif act=="shovel":
				_line(c,tip-Vector2(3,4),tip,IRON,5.0)
			else:
				_line(c,tip-Vector2(1,3),tip+Vector2(-4,1),IRON,2.5)
			if u>0.4:
				for j in range(3):
					c.draw_circle(tip+Vector2(j*2,1.0-absf(sin(t*7+j))*3),1,Color("#f4f7fd") if season=="Winter" else PALE)
			_hand(c,hand)
		"water":
			Art.sprite(c,"implements",2,Rect2(3,-19+u*2,16,14),Color.WHITE,true,true)
			for n in range(6):
				var f := fposmod(t*1.75+n*0.17,1.0)
				c.draw_circle(Vector2(17+f*6,-12+u*2+f*f*10+n%2),0.86,SPLASH)
		"gather","harvest":
			Art.sprite(c,"implements",8,Rect2(7,-12,14,12))
			_hand(c,Vector2(11+u*4,-9+u*3))
		"lunch","warm","cook","shelter":
			var h := -12.0+u*2 if act!="cook" else -16.0
			Art.sprite(c,"bapsang",10,Rect2(-3,h-5,13,10))
			_steam(c,Vector2(2,h-3),t)
			if act=="cook":
				_line(c,Vector2(7+u*3,-22),Vector2(3+u*2,-16),WOOD,1.0)
			else: _hand(c,Vector2(9,h))
		"fish":
			tip=Vector2(26,-32+u*2)
			_line(c,hand,tip,WOOD,1.0)
			c.draw_line(tip,Vector2(27,-2+u),SPLASH,0.75)
			c.draw_circle(Vector2(27,-3+u),1.5,Color("#ec6949"))
			_hand(c,hand)
		"wave","guide","talk":
			var palm := Vector2(14+u*2,-24.0 if act=="wave" else -17+u*2)
			_line(c,Vector2(8,-15),palm,PALE,2.0)
			_hand(c,palm)
		"inspect":
			c.draw_rect(Rect2(3,-19+u,11,10),INK)
			c.draw_rect(Rect2(4,-18+u,9,8),Color("#fff2c6"))
			for i in range(3): c.draw_rect(Rect2(5,-17+i*2+u,6-i,1),WOOD)
			_hand(c,hand)
		"play":
			var ball := Vector2(15,-3-14*absf(u))
			c.draw_circle(ball,3.5,INK)
			c.draw_circle(ball,2.75,Color("#ee604c"))
			c.draw_circle(ball-Vector2(1,1),0.93,PALE)
		"patrol":
			_line(c,hand,Vector2(11,0),WOOD,1.2)

static func draw(c: CanvasItem, person: Dictionary, t: float, weather: String, season: String, talking: bool = false, origin:=Vector2.ZERO) -> void:
	var p: Vector2 = person.pos-origin
	var alpha := clampf(person.get("opacity",1.0),0.0,1.0)
	if alpha<=0.0: return
	var data := pose(person,t,talking)
	var style:=posmod(String(person.id).hash(),71)
	var kid:bool=person.get("sheet","")=="yeon_folk" and person.frame in [6,7]
	data.build=(.84 if kid else .95)+.016*(style%7)
	var tones:=[Color("ffa997"),Color("92cbee"),Color("edc9ff"),Color("a5e5bb"),Color("ffdb88"),Color("fffdf4")]
	if person.get("sheet","") in ["neighbors","yeon_folk"] and person.frame!=0:
		data.cloth=tones[(style+["Spring","Summer","Autumn","Winter"].find(season))%tones.size()]

	# Turn toward a visitor; idle neighbours look across the street instead of lining up.
	if talking and c.get("avatar")!=null:
		data.side=signf(c.avatar.x-person.pos.x) if absf(c.avatar.x-person.pos.x)>1 else data.side
	elif not person.walking and person.activity in ["idle","talk","wave","watch","rest","sit"]:
		data.side=1.0 if posmod(str(person.id).hash(),2)==0 else -1.0
		data.lean+=sin(float(person.frame)*5.13)*0.047
	var side: float = data.side
	var phase: float = person.phase
	var swing: float = data.wave
	var activity: String = person.activity
	var mirror := Vector2(side,1.0)
	_pose_xform(c,p,0.0,Vector2(1.0,0.31))
	c.draw_circle(Vector2.ZERO,10.0,Color(0.09,0.17,0.18,0.37*alpha))
	c.draw_circle(Vector2.ZERO,7.0,Color(0.09,0.17,0.18,0.19*alpha))
	if activity=="cart" and alpha>=0.6:
		_pose_xform(c,p,0,mirror)
		_barrow(c,phase,season)
	_body(c,person,data,p)
	if alpha<0.6:
		_pose_xform(c,Vector2.ZERO)
		return
	_pose_xform(c,p,0,mirror)
	var hem:float=-data.build*17-data.lift*.7
	if kid:
		var bag:Color=SHADE[style%4]
		var j:=Vector2(-6,hem+sin(phase)*.65)
		c.draw_rect(Rect2(j,Vector2(6,9)),INK)
		c.draw_rect(Rect2(j+Vector2(1,1),Vector2(4,7)),bag)
		c.draw_rect(Rect2(j+Vector2(1,4),Vector2(4,1)),PALE)
		if not talking and activity=="talk" and not person.walking:
			var q:=Vector2(9,hem-10-sin(t*4)*2)
			c.draw_circle(q,1.8,INK)
			c.draw_line(q+Vector2(1,0),q+Vector2(1,-6),INK,1)
			c.draw_line(q+Vector2(1,-6),q+Vector2(4,-4),INK,1)
	if season=="Winter" and not data.seated and person.get("sheet","") in ["neighbors","yeon_folk"]:
		var scarf:Color=SHADE[(style+2)%4]
		var knot:=Vector2(-3,hem-.7)
		c.draw_rect(Rect2(-5,hem-1,11,3),scarf)
		c.draw_line(knot,knot+Vector2(-2.4+sin(t*3+style),7),scarf,3)
		c.draw_rect(Rect2(knot+Vector2(-3,5),Vector2(3,1)),PALE)
	if data.walking and weather in ["Rain","Snow"]:
		var progress := fposmod(phase,PI)/PI
		var ripple := Color(0.96,0.99,1,0.68*(1.0-progress))
		c.draw_arc(Vector2(-4-progress*4,0),1+progress*4,0,PI,9,ripple,1.0)
	if weather=="Rain" and data.umbrella:
		_umbrella(c,person.frame,data.lift)
	elif data.walking and activity in ["carry","stock"]:
		_work(c,activity,data.lift,t,season)
	elif not data.walking:
		_work(c,"talk" if talking else activity,swing,t,season)
	if season=="Winter" and fposmod(t+int(person.frame),4.0)<1.8:
		_steam(c,Vector2(8,-23),t*1.5)
	_pose_xform(c,Vector2.ZERO)

static func _pose_xform(c,at:Vector2,angle:float=0.0,factor:=Vector2.ONE)->void:
	if c.has_method("scene_transform"): c.scene_transform(at,angle,factor)
	else: c.draw_set_transform(at,angle,factor)
