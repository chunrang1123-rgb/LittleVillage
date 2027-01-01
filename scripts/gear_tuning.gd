extends RefCounted
## Upper-tier upgrades apply to the whole equipment line, independent of
## which weapon, rod or lure the player has equipped. Keep old gear useful.
const PRESSURE:=[0,10,15,20]
const WIND:=[0,0,8,15]
const PICK_SAVING:=[0,1,1,2]
const EXTRA_ORE:=[0,0,1,2]
const REELS:=["","황동 릴","정밀 릴","물결 릴"]
const TIES:=["","황동 매듭","정밀 매듭","물결 매듭"]
const PICKS:=["","강철 날","석영 날","금강 날"]
const TONES:=[Color("#b6c2d1"),Color("#ffb257"),Color("#64eee4"),Color("#ffdb72")]
const LIGHT:=Color("#fff5d8")
const DARK:=Color("#332735")

static func tier(f,id:String)->int:
	return f.improvements.level(id)

static func mana(f,base:int)->int:
	return base-maxi(0,tier(f,"arms")-1)

static func reel_label(kind:String,level:int)->String:
	return TIES[level] if kind in ["pole","gyeonji"] else REELS[level]

# A short backswing, metal glint and falling chips on the same checked hit.
static func swing(c:CanvasItem,p:Vector2,level:int,t:float)->void:
	var angle:=lerpf(-1.68,.68,smoothstep(.06,.55,t))-.55*smoothstep(.59,.96,t)
	var side:=1.0 if p.x<388 else -1.0
	var d:=Vector2(side*cos(angle),sin(angle))
	var n:=d.orthogonal()*side
	var head:=p+d*17.0
	var metal:Color=TONES[level]
	if t>.15 and t<.70:
		var path:=PackedVector2Array()
		for k in 12:
			var a:=angle-.83+float(k)*.075
			path.append(p+Vector2(side*cos(a),sin(a))*18.0)
		c.draw_polyline(path,Color(metal,.25),5.0)
		c.draw_polyline(path,Color(LIGHT,.63),1.0)
	c.draw_line(p-d*5,head,DARK,4.6)
	c.draw_line(p-d*4,head,Color("#a25e39"),2.6)
	for i in level:c.draw_line(p+d*(3*i+2)-n*1.6,p+d*(3*i+2)+n*1.6,metal,1.3)
	var ridge:=PackedVector2Array([head-n*10-d*3,head-n*6,head,head+n*6,head+n*11-d*4])
	c.draw_polyline(ridge,DARK,5.0)
	c.draw_polyline(ridge,metal,3.0)
	c.draw_polyline(ridge,LIGHT,1.0)
	c.draw_circle(head,3.0,DARK)
	c.draw_circle(head,1.7,metal)
	if t<.45:return
	var arc:=clampf((t-.45)/.55,0,1)
	var impact:=p+Vector2(side*11,12)
	for j in 4+level:
		var bounce:=Vector2(sin(j*4.9+2.0)*19*arc,-sin(arc*PI)*(7+2*j))
		var chip:=impact+bounce
		c.draw_line(chip,chip+Vector2(1,-2)*(1.0-arc),Color(LIGHT if j%2 else metal,1.0-arc),1.8)
