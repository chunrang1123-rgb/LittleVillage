extends RefCounted
const Book=preload("res://scripts/mountain_journal.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const DARK:=Color("173830")
const GOLD:=Color("ffdb89")
const LIGHT:=Color("fff9dd")
const INK:=Color("2d4235")
const MUTED:=Color("745c3e")
const CENTER:=HORIZONTAL_ALIGNMENT_CENTER

static func _ridge(c,n:int,col:Color)->void:
	for x in range(51,324,3):
		var y:=int(122+n*21+sin(x*.045+n*4)*7+sin(x*.021+n)*14+cos(x*.16+n*3)*3)
		c.draw_rect(Rect2(x,y,3,211-y),col)

static func _window(c,s,i:int,known:bool,minute:int,season:int)->void:
	var t:float=c._clock
	var night:=minute>=1140 or minute<120
	var wet:=i in [10,11]
	var dawn:=minute<500 or minute>=1020
	var sky:=Color("122947") if night else (Color("efac79") if dawn else Color("8acbbf"))
	var fog:=Color("728db3") if night else (Color("ffe2a4") if dawn else Color("fcf4c4"))
	c._box(Rect2(47,76,281,177),"#fef1bd","#856a44")
	for y in range(80,210,5):c.draw_rect(Rect2(51,y,273,5),sky.lerp(fog,(y-80)/89.))
	if night:
		for j in 30:
			c.draw_rect(Rect2(60+j*37%254,87+j*31%46,2,2),Color(1,.95,.67,.68+.27*sin(t+j)))
	c.draw_circle(Vector2(256,111),19,Color(1,1,.76,.22))
	c.draw_circle(Vector2(256,111),13,Color("ffefb1"))
	for j in 4:_ridge(c,j,([Color("516b85"),Color("35546d"),Color("244558"),Color("192f40")] if night else [Color("89aa92"),Color("698f7e"),Color("47786a"),Color("315954")])[j])
	var earth:Color=Color("356560") if night else [Color("99b652"),Color("568646"),Color("c99245"),Color("b1cbce")][season]
	for j in 12:
		var p:=Vector2(53+21*j,193+sin(2*j)*7)
		for h in 5:
			c.draw_rect(Rect2(p.x+6-h*1.6,p.y-43+h*7,6+h*3,10),Color("1c3f41") if night else Color("2e5243"))
	c.draw_rect(Rect2(51,192,273,57),earth)
	for j in 87:
		c.draw_rect(Rect2(55+73*j%260,196+31*j%49,3+j%5,2),Color("fbe59768") if j%3 else Color("2541355c"))
	if wet:
		c.draw_rect(Rect2(51,194,273,55),Color("184665") if night else Color("32898a"))
		for j in 60:
			var p:=Vector2(57+(j*71)%240+sin(t+j)*4,198+(j*47)%48)
			c.draw_rect(Rect2(p.x,p.y,7+j%15,2),Color("ffe293ba") if abs(p.x-249)<13 else Color("9eeee957"))
	elif i==7:
		for j in 4:Art.sprite(c,"world_objects",7,Rect2(99+j*39,196+j%2*5,70,50))
	for j in [0,1]:
		var x:=52 if j==0 else 276
		Art.sprite(c,"courtyard",8 if j==0 else 9+season,Rect2(x,125,47,80),Color("8c99b2") if night else Color.WHITE)
		Art.sprite(c,"world_objects",13 if wet or i==7 else 12,Rect2(x,215,43,31))
	if known:
		if i==11:Art.sprite(c,"world_objects",7,Rect2(80,193,138,51))
		var stride:=fmod(t,6.)<1.7 and i!=11
		var at:=Vector2(181+10*sin(t*1.04) if i!=11 else 151,217 if i!=7 else 210)
		s.draw_creature(c,i,at,t,false,stride,2.55 if i not in [1,2,3] else 3.65)
		if i==7 and season<2:s.draw_creature(c,i,at+Vector2(65,9),t+.28,false,stride,1.5)
	else:
		c.draw_circle(Vector2(188,161),29,Color("193832dc"))
		c._t("?",Vector2(160,172),56,32,GOLD,CENTER)
	for j in 18:
		c.draw_rect(Rect2(65+43*j%251,156+51*j%85+sin(t*1.8+j)*6,2,2),Color(1,1,.6,.46+.39*sin(t*1.7+j)))

static func paint(c,s)->void:
	var i:int=s.page
	var id:String=Book.IDS[i]
	var f=c._farm
	var catalog:Dictionary=f.mountain_journal.entries
	var seen:=catalog.has(id)
	var data:Array=catalog.get(id,[f.day,f.day,f.minute_of_day,0])
	var when:int=data[2]
	var season:int=(data[1]-1)%112/28
	c._r(Rect2(0,0,640,360),"#081d21ae")
	c._box(Rect2(26,21,588,318),"#132e29","#927347")
	c._box(Rect2(29,24,582,312),"#1e4239","#f6d18a")
	c._t("솔내   /   산길 수첩",Vector2(50,51),196,18,LIGHT)
	c._t("만난 동물   %02d / 12"%catalog.size(),Vector2(428,49),157,14,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	c._box(Rect2(42,64,556,230),"#efe2bb","#c6a469")
	c._r(Rect2(335,67,2,222),"#cbba94")
	c._r(Rect2(338,67,1,222),"#fffae0")
	_window(c,s,i,seen,when,season)
	c._t(Book.ZONES[i],Vector2(50,279),273,15,INK,CENTER)
	var status:String=s.badge if not s.badge.is_empty() else ("관찰 기록" if seen else "찾아보기")
	c._t("제 %02d 장    ·    "%(i+1)+status,Vector2(357,94),234,12,MUTED)
	c._t(Book.NAMES[i] if seen else "아직 못 만난 이웃",Vector2(356,125),236,21,INK)
	c._r(Rect2(357,137,220,1),"#ba9a68")
	var copy:Array=Book.STORIES[i] if seen else ["산길에서 모습을 발견하면","천천히 걸어 다가가 B를 눌러요."]
	for n in 2:c._t(copy[n],Vector2(357,162+21*n),231,12,INK)
	c._t(Book.CLUES[i],Vector2(357,212),232,12,MUTED)
	if seen:
		var stamp:String="%d년 %s %d일  %02d:%02d  ·  %d일 관찰"%[(data[1]-1)/112+1,["봄","여름","가을","겨울"][season],(data[1]-1)%28+1,when/60,when%60,data[3]]
		c._t(stamp,Vector2(357,239),233,11,MUTED)
	else:c._t("산길에서 수첩을 펼치면 시간이 멈춰요.",Vector2(357,239),234,11,MUTED)
	for j in Book.IDS.size():
		var at:=Vector2(363+18.2*j,271)
		if i==j:c.draw_circle(at,7,Color("ab6230"),false,1.6)
		c.draw_circle(at,4,Color("347357") if catalog.has(Book.IDS[j]) else Color("c9b38c"))
	c._t("←  →   넘기기",Vector2(53,321),127,13,LIGHT)
	var option:String="Enter   "+("길 안내 끄기" if s.guide==i else "서식지 길 안내") if Book.zone(i)==c.id else ("마을 뒷산에서 길 안내" if i<6 or i==11 else "깊은 산에서 길 안내")
	c._t(option,Vector2(190,321),267,13,GOLD,CENTER)
	c._t("B / Esc   닫기",Vector2(455,321),129,13,LIGHT,HORIZONTAL_ALIGNMENT_RIGHT)
