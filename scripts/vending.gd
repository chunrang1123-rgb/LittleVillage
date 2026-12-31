extends RefCounted
## Street-side drinks. Purchase time and resources belong to the host.
const Light=preload("res://scripts/seasonal_light.gd")
const CASES:=[Color("ae352b"),Color("1c6270"),Color("22518b"),Color("b54435"),Color("136d66")]
const CANS:=[Color("e84c33"),Color("6b9d3c"),Color("edab33"),Color("4ba3c4"),Color("d46779"),Color("986544")]
const INK:=Color("302e36")
const PAPER:=Color("fff4da")
const GOLD:=Color("ffdc73")

static func foot(d,i:int)->Vector2:
	return d.STOPS[i]+Vector2(84,-9 if i in [2,3] else 23)

static func _bar(c,p:Vector2,x:int,y:int,w:int,h:int,color:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),color)

static func draw(c,d,view:Rect2)->void:
	var near:=view.grow(65)
	var dark:=Light.darkness(c._farm.day,c._farm.minute_of_day)
	var winter:bool=c._farm.season_name()=="Winter"
	var chill:bool=winter or c._farm.weather_name()=="Rain"
	var temp:=Color("ffb15f") if chill else Color("96f3fa")
	for i in d.STOPS.size():
		var footpoint:=foot(d,i)
		if not near.has_point(footpoint): continue
		var p:=footpoint-Vector2(14,44)
		var shell:Color=CASES[i%CASES.size()]
		var t:float=c._clock
		var age:float=t-c.drink_at if i==c.drink_stop else -1.0
		var sale:=age>=0.0 and age<1.65
		var pulse:=0.72+0.22*sin(t*3.1+i)
		c._ellipse_shadow(footpoint,34,6)
		if dark>0.01:
			for j in 3:
				c.draw_rect(Rect2(p+Vector2(2,2),Vector2(22,24)).grow(3+j*3),Color(temp,0.075*dark))
		_bar(c,p,3,40,5,4,INK)
		_bar(c,p,20,40,5,4,INK)
		_bar(c,p,0,0,28,42,INK)
		_bar(c,p,1,1,26,40,shell.darkened(0.31))
		_bar(c,p,1,1,23,39,shell)
		_bar(c,p,1,1,1,38,shell.lightened(0.32))
		_bar(c,p,2,1,22,1,shell.lightened(0.54))
		_bar(c,p,25,5,1,28,shell)
		if winter:
			_bar(c,p,-1,-1,29,3,Color("e1f1ff"))
			_bar(c,p,3,-2,20,2,PAPER)
		c._t("온음료" if chill else "냉음료",p+Vector2(1,9),23,8,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		_bar(c,p,3,10,20,16,INK)
		_bar(c,p,4,11,18,14,Color("f5e9d8") if chill else Color("d2f3fa"))
		for row in 2:
			for col in 4:
				var x:=5+4*col
				var y:=12+7*row
				var hue:Color=CANS[(i+col+row*3)%CANS.size()]
				_bar(c,p,x,y,3,5,hue)
				_bar(c,p,x,y,2,1,hue.lightened(0.42))
				_bar(c,p,x+1,y+2,2,1,PAPER)
			_bar(c,p,4,17+row*7,18,1,Color("608693"))
		var sweep:=fposmod(t*0.33+0.24*i,1.0)
		if sweep<0.52:
			var x:=4+roundi(sweep*30)
			_bar(c,p,x,11,2,13,Color(1,1,1,sin(sweep*PI/0.52)*0.64))
		_bar(c,p,4,27,8,4,INK)
		_bar(c,p,5,28,6,1,Color("88eccc"))
		_bar(c,p,16,27,6,4,INK)
		_bar(c,p,17,28,4,2,Color(GOLD if sale else temp,pulse))
		_bar(c,p,4,32,18,7,INK)
		_bar(c,p,5,33,16,5,Color("1c232e"))
		_bar(c,p,6,38,14,1,Color("b0b6b0"))
		if sale:
			# A can drops from the chute, bounces and is collected.
			var fall:=clampf(age/0.31,0,1)
			var bounce:=maxf(0.0,1.0-absf(age-0.41)*10.0)
			var y:=27+roundi(7.0*fall*fall-2.0*bounce)
			var shine:=sin(PI*age/1.65)
			c.draw_circle(p+Vector2(13,35),12,Color(GOLD,shine*0.27))
			_bar(c,p,5,33,16,5,Color(temp,shine*0.66))
			if age<1.23:
				_bar(c,p,9,y,8,4,CASES[(i+1)%CASES.size()])
				_bar(c,p,10,y,1,4,PAPER)
				_bar(c,p,15,y,1,4,PAPER)
				_bar(c,p,12,y+1,2,2,GOLD)
			for side in [-1,1]:
				var star:=p+Vector2(13+side*14,27-14*age)
				c.draw_line(star-Vector2(3,0),star+Vector2(3,0),Color(GOLD,shine),1.5)
				c.draw_line(star-Vector2(0,3),star+Vector2(0,3),Color(PAPER,shine),1.5)
		elif c.avatar.distance_to(footpoint)<=31:
			var badge:=p+Vector2(13,-9+roundf(sin(t*3)*1.4))
			c.draw_circle(badge,7,INK)
			c.draw_circle(badge,6,GOLD)
			c._t("E",badge+Vector2(-6,3),12,9,INK,HORIZONTAL_ALIGNMENT_CENTER)
