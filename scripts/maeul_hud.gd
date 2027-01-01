extends RefCounted
## The village fills the screen. Keep prompts in safe space near an edge.
const Chat=preload("res://scripts/village_chat.gd")
const IVORY:=Color("fff6df")
const GOLD:=Color("ffdc95")
const DARK:=Color("182f2df2")
const INSET:=Color("3a5546")
const EDGE:=Color("bfa16e")
const HINT:=Color("cee4ca")

static func _tray(c,r:Rect2)->void:
	Chat._box(c,Rect2(r.position+Vector2(0,2),r.size),Color("220d175d"),Color.TRANSPARENT,8)
	Chat._box(c,r,DARK,EDGE,8)

static func _sun(c,x:float,y:float,weather:String,night:bool)->void:
	var pos:=Vector2(x,y)
	if weather in ["Snow","Rain"]:
		for i in 3:
			c.draw_circle(pos+Vector2((i-1)*4,-1-3*(1-i%2)),3.6,Color("bce0ef"))
			var q:=pos+Vector2((i-1)*5,5)
			if weather=="Snow":c.draw_circle(q,1.4,Color.WHITE)
			else:c.draw_line(q,q+Vector2(-1,3),Color("87def2"),1.5)
	elif weather=="Wind":
		for i in 3:c.draw_line(pos+Vector2(-7+i,-4+4*i),pos+Vector2(8-i*2,-4+4*i),IVORY,1.7)
	elif night:
		c.draw_circle(pos,7,GOLD)
		c.draw_circle(pos+Vector2(3,-3),6,Color("19312d"))
	else:
		c.draw_circle(pos,4.8,Color("ffb34a"))
		c.draw_circle(pos-Vector2(1,1),3.4,GOLD)
		for i in 8:
			var r:=Vector2.RIGHT.rotated(i*PI/4)
			c.draw_rect(Rect2(pos+(r*7).round()-Vector2.ONE,Vector2(2,2)),GOLD)

static func banner(c,title:String,calendar:String)->void:
	var farm=c._farm
	_tray(c,Rect2(10,9,202,32))
	# The two ridges and the sun form the village emblem.
	var ink:=Color("a5c798")
	c.draw_circle(Vector2(26,21),4,Color("ffba67"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(15,32),Vector2(24,22),Vector2(29,28),Vector2(33,23),Vector2(40,32)]),ink)
	c.draw_line(Vector2(17,34),Vector2(38,34),Color("72baa8"),1.1)
	c._t(title,Vector2(46,30),78,14,IVORY)
	c._t("M 지도   F10 농장" if c.id=="westfield" else c.transport.summary(c),Vector2(119,29),85,10,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_tray(c,Rect2(389,9,241,32))
	_sun(c,406,25,farm.weather_name(),farm.minute_of_day>=1120 or farm.minute_of_day<380)
	c._t(calendar,Vector2(421,29),93,11,IVORY)
	c._t(farm.time_text().right(5),Vector2(498,30),48,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_line(Vector2(549,16),Vector2(549,34),Color("608071"),1)
	var money:=str(farm.coins)+"원"
	c._t(money,Vector2(553,29),68,12 if money.length()<9 else 10,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	var max_stam:int=maxi(1,farm.vitals.max_stamina)
	c.draw_rect(Rect2(398,38,222,3),Color("112324"))
	c.draw_rect(Rect2(398,38,222.0*farm.vitals.stamina/max_stam,3),Color("9fd497" if farm.vitals.stamina>20 else "f89461"))
	if farm.vitals.stamina<max_stam:
		_tray(c,Rect2(551,45,79,20))
		Chat._text(c,"기력  %d"%farm.vitals.stamina,552,59,77,10,IVORY)

static func prompts(c,action:String,note:String)->void:
	if c.chat.name_tag!="" or not c._shop.is_empty() or c.park.playing:return
	var common:=action.begins_with("M 지도")
	var auto:bool=c.message=="" or c.message.ends_with("에 도착했습니다.")
	var aim:bool=c.guide.goal!=""
	var life=c._farm.vitals
	var elapsed:float=c._clock-c._arrived_at
	if c.guide.strolling:
		action=c.guide.goal+" 가는 길     ·     방향키로 멈추기"
		note=""
	elif c.id=="village" and auto and not aim and c._speech_left<=0 and not c._farm.civic.sick and life.health>=life.max_health:
		if c.avatar.x<940 and c.avatar.y> -410 and c.avatar.y<720:
			note=""
			if common:action=""
		elif elapsed>6 or not common or c.avatar.distance_to(c.Square.CENTER)<149:note=""
		elif c.avatar.x<2220:note="M 지도에서 J를 누르면 샘물마당까지 걸어가요."
	# The field shortcuts are already in the location badge.
	if c.id=="westfield" and common:action=""
	if common and action!="":
		if c.guide.strolling:pass
		elif elapsed>8 or c.walking or note!="":action=""
		else:action="T  인사    ·    F  입장    ·    F2  인연    ·    Esc  귀가"
	if c.walking and auto and not aim and c._speech_left<=0:note=""
	# Keep the live door hint whenever one is in reach. At a public sign
	# give priority to today's local information over the generic map tutorial.
	if c.id=="village" and c.passing_notice.left>0 and c._speech_left<=0 and not c.pause_seat.sitting:
		var rows:Array=c.passing_notice.lines(c._farm)
		if not rows.is_empty() and (auto or c.message.ends_with("도착했습니다.")):
			if common or action=="" or c.guide.strolling:
				action=rows[0]
				note=rows[1]
			else:
				note=rows[0]+"    "+rows[1] if c.passing_notice.board>=0 else rows[1]
	if action=="" and note=="":return
	var first:=action if action!="" else note
	var tail:=note if action!="" and action!=note else ""
	var w:=clampi(ceil(maxf(c._font.get_string_size(first,0,-1,12).x,c._font.get_string_size(tail,0,-1,11).x))+32,120,614)
	var h:=51 if tail!="" else 31
	var y:=349-h
	if c.PLAY.position.y+(c.avatar.y-c.view.position.y)*c._zoom>y-4:y=74
	var x:=(640-w)/2
	_tray(c,Rect2(x,y,w,h))
	Chat._text(c,first,x+8,y+20,w-16,11 if c._font.get_string_size(first,0,-1,12).x>w-16 else 12,GOLD if action!="" else IVORY)
	if tail!="":Chat._text(c,tail,x+8,y+40,w-16,11,HINT)
