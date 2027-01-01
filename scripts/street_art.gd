extends RefCounted
const Art=preload("res://scripts/minhwa_art.gd")
const IDS:=["bike","scooter","pickup","car","coop","mart","oil","bus","taxi","kick","tiller"]
const SIZE:=[Vector2(37,41),Vector2(43,43),Vector2(67,44),Vector2(65,39),Vector2(70,50),Vector2(69,49),Vector2(73,48),Vector2(89,53),Vector2(64,41),Vector2(33,43),Vector2(53,41)]
const ARTS_SIZE:=[Vector2(155,151),Vector2(216,133),Vector2(177,130),Vector2(102,127),Vector2(132,79),Vector2(185,131),Vector2(195,154),Vector2(131,123)]
const HIGH:=[0,-1,1,2,-1,3,-2,-2]
const LEVELS:=["1~3층","대극장","1~2층","지하~2층","지하~1층","1~2층","1~3층","1~2층"]

static func icon(c,key:String,dir:Vector2,box:Rect2,player:=false,tint:=Color.WHITE)->void:
	var d:=0 if absf(dir.x)>=absf(dir.y) else 1 if dir.y>=0 else 2
	var i:=IDS.find(key)
	var sheet:String=["road_east","road_south","road_north"][d]
	if player and i in [0,1]:
		sheet="road_farmer"
		i=3*i+d
	elif i>=8:
		sheet="road_extra"
		i=([0,6 if player else 3,9][i-8] as int)+d
	Art.sprite(c,sheet,i,box,tint,true,d==0 and dir.x<0)

static func paint(c,k:String,p:Vector2,dir:Vector2,moving:bool,me:=false,action:="")->void:
	var i:=IDS.find(k)
	if i<0:return
	var extent:Vector2=SIZE[i]
	var side:=absf(dir.x)>=absf(dir.y)
	if not side: extent=Vector2(extent.x*0.85,extent.y*1.15)
	# Steering paths mark the tyre centres. Set both wheels inside the lane
	# instead of balancing the whole vehicle on its far edge.
	if not me:
		extent=(extent*.86).round()
		p+=Vector2(0,8 if side else 9)
	var w:=extent.x if side else minf(extent.x,extent.y*0.77)
	var dark:bool=c._farm.minute_of_day<365 or c._farm.minute_of_day>1110
	if dark and i not in [0,9]:
		var nose:=p+dir*w*0.36-Vector2(0,7)
		c.draw_colored_polygon(PackedVector2Array([nose,nose+dir*42+dir.orthogonal()*16,nose+dir*42-dir.orthogonal()*16]),Color("#ffec922f"))
	if moving and side and c._farm.weather_name()!="Rain":
		for a in 3:
			var t:=fposmod(c._clock*2+a*0.333,1.0)
			c.draw_circle(p-dir*(w*0.37+t*14)-Vector2(0,t*t*6),1+2*t,Color(1,0.91,0.68,0.48*(1-t)))
	c._ellipse_shadow(p,w*0.89,8)
	var tint:=Color.WHITE
	if not me and c.avatar.y<=p.y+c.view.position.y-c.PLAY.position.y and (c.avatar-p-c.view.position+c.PLAY.position).length()<w*0.55: tint.a=0.64
	var lift:=sin(c._clock*13)*0.72 if moving else 0.0
	icon(c,k,dir,Rect2((p-Vector2(extent.x*0.5,extent.y+lift)).round(),extent),me,tint)
	if me:
		var q:=p-Vector2(0,extent.y+6+sin(c._clock*4)*1.4)
		c.draw_colored_polygon(PackedVector2Array([q,q+Vector2(-5,-6),q+Vector2(5,-6)]),Color("ffec83"))
	elif action!="":
		var label:String=("L  " if k in ["mart","coop","oil"] else "")+action
		var ww:float=c._font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+12
		var top:=p-Vector2(ww*0.5,extent.y+14)
		c._box(Rect2(top,Vector2(ww,14)),"#1e3a32e0","#eccf88")
		c._t(label,top+Vector2(0,11),ww,10,c.CREAM,HORIZONTAL_ALIGNMENT_CENTER)

static func frontage(c,d,view:Rect2)->void:
	var v:=view.grow(182)
	if v.has_point(d.GAS):
		c._box(Rect2(655,-477,208,101),"#ccc4a8","#988f76")
		for x in [667,704,813,851]:
			c._r(Rect2(x,-441,2,61),"#fff1bd")
		d._draw_building(c,Vector2(758,-425),"pumps",0,184,103)
		Art.sprite(c,"pumps",3,Rect2(813,-449,26,36))
	for i in d.STOPS.size():
		var p:Vector2=d.STOPS[i]
		if not v.has_point(p):continue
		var s:=p+Vector2(34,-9 if i==3 else 23)
		c._ellipse_shadow(s,66,9)
		Art.sprite(c,"pumps",1,Rect2(s-Vector2(33,44),Vector2(66,44)))
		var pole:=s+Vector2(-38,0)
		c._r(Rect2(pole-Vector2(1,30),Vector2(2,30)),"#60706d")
		c.draw_circle(pole-Vector2(0,31),7,Color("eff1d5"))
		c.draw_circle(pole-Vector2(0,31),6,Color("288982"))
		c._t("B",pole-Vector2(6,28),12,9,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	for i in d.ARTS.size():
		var p:Vector2=d.ARTS[i]
		if not v.has_point(p):continue
		var sz:Vector2=ARTS_SIZE[i]
		c._r(Rect2(p-Vector2(sz.x/2+7,28),Vector2(sz.x+14,45)),"#c5ad8d")
		for u in range(0,int(sz.x)+8,9):
			c._r(Rect2(p.x-sz.x/2-5+u,p.y+11,8,4),"#e5ceac")
		if i>=6:d._draw_building(c,p,"sports",i-6,sz.x,sz.y)
		else:d._draw_building(c,p,"high" if HIGH[i]>=0 else "culture",maxi(HIGH[i],0) if HIGH[i]>=0 else i,sz.x,sz.y)
		for sign_ in [-1,1]:
			var q:=p+Vector2(sign_*(sz.x*0.5+8),6)
			Art.sprite(c,"park",5,Rect2(q-Vector2(13,24),Vector2(26,24)))
			if d._minute>=1080 or d._minute<=375:
				c.draw_circle(q-Vector2(0,23),14,Color("#ffda7055"))
				c.draw_circle(q-Vector2(0,23),3,Color("#ffe784"))
		if i in [3,4]:
			for j in 6:
				c._r(Rect2(p.x-sz.x*0.43,p.y+2+j*3,25,3),["#493e52","#64576c","#726777","#87798b","#9a909f","#c6b6ad"][j])
		if i in [1,3]:
			for j in 4:
				var t:=fposmod(c._clock*0.45+0.25*j,1.0)
				c._t("♪",p+Vector2(sz.x*0.4+7*sin(11*t),-20-64*t),16,14,Color(1,0.95,0.61,1-t))
	for a in [[5546,-22],[5700,-27],[6236,-57],[6782,78],[7196,-57],[7065,319],[6688,332],[5681,267],[6092,450],[6930,644],[5857,-536],[6582,-590],[6939,-625],[7357,-162],[5998,783],[6900,828],[5548,694],[7313,837]]:
		var p:=Vector2(a[0],a[1])
		if not v.has_point(p): continue
		d._tree(c,p,63+a[0]%26,a[0])
		Art.sprite(c,"park",1,Rect2(p+Vector2(-43,-12),Vector2(36,24)))

static func signs(c,d,view:Rect2)->void:
	var night:bool=d._minute>=1060 or d._minute<370
	for i in d.ARTS.size():
		var p:Vector2=d.ARTS[i]
		if not view.grow(170).has_point(p):continue
		var sz:Vector2=ARTS_SIZE[i]
		var color:Color=Color(["b24632","9b3632","e55a42","c148b6","168799","866132","1564ad","19915a"][i])
		var neon:Color=Color(["ffdb7e","ffce60","ffdd87","ff78fa","5ffbff","fad08d","ffffff","63fc95"][i])
		var words:String=["문화센터","달마루","별빛극장","노래방","오락실","작은도서관","체육관","당구장"][i]
		var q:=p+Vector2(sz.x*0.44,-sz.y*0.82)
		if i in [0,2,3,4,6,7]:
			var height:=float(words.length()*14+10)
			if night:
				for j in [3,6,10]:
					c.draw_rect(Rect2(q,Vector2(19,height)).grow(j),Color(neon,0.08))
			for y in [4,height-6]: c._r(Rect2(q.x-9,q.y+y,14,3),"#503844")
			c.draw_rect(Rect2(q,Vector2(19,height)),Color("322339") if night else color)
			c.draw_rect(Rect2(q,Vector2(19,height)),neon if night else Color("f7deaf"),false,2)
			for n in words.length():
				c._t(words[n],q+Vector2(0,16+n*14),19,12,neon if night else Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			q=p-Vector2(38,sz.y*0.70)
			c.draw_rect(Rect2(q,Vector2(76,19)),color)
			c.draw_rect(Rect2(q,Vector2(76,19)),neon,false,1)
			c._t(words,q+Vector2(0,14),76,12,neon if night else Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		if i in [0,1,2,5]:
			var sign_=p+Vector2(-sz.x*0.36,9)
			c._r(Rect2(sign_.x-14,sign_.y-30,28,30),"#674139")
			c._r(Rect2(sign_.x-12,sign_.y-28,24,25),"#ffe8ad")
			Art.sprite(c,["crops","jangteo","spirits","crops","crops","park"][i],0,Rect2(sign_.x-11,sign_.y-26,22,16))
			c.draw_rect(Rect2(sign_.x-9,sign_.y-7,18,2),color)
		if i in [1,2,3,4]:
			for j in 10:
				var phase:=fposmod(j*0.25+c._clock*0.8,1.0)
				var dot:=p+Vector2((j-4.5)*sz.x*0.066,-sz.y*0.37)
				if night: c.draw_circle(dot,4.8,Color(neon,0.21))
				c.draw_circle(dot,1.65,neon if phase>0.4 else Color("fffcdf"))
		if p.distance_to(c.avatar)<140.0:
			c._tag(p-Vector2(0,sz.y+5),d.VENUES[i]+"  "+LEVELS[i],92,c._near(d.entrance(p)))
