extends RefCounted
## A shade patch can be revisited years later. Only the temporary waypoint
## belongs to this view. The planted sites come from the saved farm.
var zone:=""
var destination:=Vector2.ZERO

func pin(where:String,point:Vector2)->void:
	zone=where
	destination=point

func plots(c)->void:
	if not c._upland:return
	var winter:bool=c._farm._season_index()==3
	var nearest:=51.0
	var tag:=Vector2.ZERO
	var label:=""
	var found:=false
	for row in c._farm.heirloom.land.fields:
		if row.zone!=c.id:continue
		var p:=Vector2(row.x,row.y)
		if zone==c.id and p==destination:found=true
		if not c.view.grow(32).has_point(p):continue
		var age:int=c._farm.day-row.start
		var ripe:bool=age>=784
		c._ellipse_shadow(p,27,8)
		var left:=p+Vector2(-10,-2)
		c.draw_rect(Rect2(left-Vector2(1,17),Vector2(3,19)),Color("75432a"))
		var breeze:=roundi(sin(c._clock*2+p.x)*2)
		c.draw_rect(Rect2(left+Vector2(-2,-17),Vector2(6,5)),Color("fcdb93"))
		c.draw_rect(Rect2(left+Vector2(-6+breeze,-16),Vector2(6,4)),Color("d65540"))
		if not winter:
			for j in mini(row.units,4):
				var a:=p+Vector2(8*(j%2),4*(j/2))
				var top:=a-Vector2(0,5+mini(9,age/95))
				c.draw_line(a,top,Color("33542c"),2)
				for leaf in 5:
					var dir:=Vector2.RIGHT.rotated(PI*leaf*.25)
					c.draw_line(top,top+dir*7,Color("1d482f"),4)
					c.draw_line(top,top+dir*6,Color("a5c94c" if leaf%2 else "80ab3a"),2)
				if age>=336:c.draw_circle(top-Vector2(0,2),3,Color("e23925"))
		else:
			c.draw_rect(Rect2(p-Vector2(7,4),Vector2(19,5)),Color("fff7dc"))
		if ripe:c.draw_circle(p+Vector2(-9,-24+sin(c._clock*3)),2.5,Color("fff19b"))
		if p.distance_to(c.avatar)<nearest:
			nearest=p.distance_to(c.avatar)
			label="산양삼 %d년 · F10"%(age/112) if age>=112 else "산양삼 새터 · F10"
			tag=p
	if label!="":c._tag(tag-Vector2(0,53),label,110,true)
	if c.id==zone and not found:zone=""

func hint(c)->String:
	if zone=="" or not c._upland:return ""
	if c.id!=zone:return "표식은 "+("깊은 산" if zone=="range" else "뒷산")+"에 있어요."
	var v:Vector2=destination-c.avatar
	if v.length()<=50:return "심어 둔 산양삼이 가까워요. F10으로 돌봄과 수확을 살펴보세요."
	var compass:String=["동","남동","남","남서","서","북서","북","북동"][posmod(roundi(v.angle()/(PI*.25)),8)]
	return "산양삼 표식   ·   %s쪽으로 약 %dm    ·    F10 내 삼밭    ·    X 표시 지우기"%[compass,roundi(v.length()*.1)]
