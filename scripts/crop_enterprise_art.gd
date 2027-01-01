extends RefCounted
## A 352 x 164 farm panorama. Changes of facility, maturity and weather are
## entirely presentational. Nothing in this renderer touches farm or RNG state.
const Actor=preload("res://scripts/rural_actor.gd")
const Garden=preload("res://scripts/korean_garden.gd")
const SKY:=["91d8e5","69c9e9","a0d6e0","a3bccd"]
const HILL:=["64966c","3e8174","b37048","769195"]
const TURF:=["a4c55f","78ae52","cd9f4a","dee9e4"]
const DARK:="253e39"
const LIME:="c4e45e"
const WHITE:="fff3ce"
const LEAF:="387343"
var c
var t:=0.0
var season:=0
var tier:=0
var night:=false
var weather:=""
var crop:="potato"
var activity:=""
var produce:=Color("ed8a35")

func r(x:float,y:float,w:float,h:float,col)->void:
	c.draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(col) if col is String else col)

func line(x:float,y:float,u:float,v:float,col,thick:=1.0)->void:
	c.draw_line(Vector2(x,y),Vector2(u,v),Color(col) if col is String else col,thick)

func disk(x:float,y:float,a:float,col)->void:
	c.draw_circle(Vector2(roundf(x),roundf(y)),a,Color(col) if col is String else col)

func paint(canvas,farm,origin:Vector2,stage:int,id:String,progress:float,clock:float,work:float,automatic:bool,scene_scale:=1.0,in_row:=false)->void:
	c=canvas
	t=clock
	tier=stage
	season=farm._season_index()
	crop=id
	weather=farm.weather_name()
	night=farm.minute_of_day>=1100 or farm.minute_of_day<370
	c.draw_set_transform(origin,0,Vector2.ONE*scene_scale)
	_sky()
	_hamlet()
	_land()
	if tier==2:_tunnel()
	if tier>=3:_glasshouse()
	if tier>=5:_sensors(automatic)
	_field(progress)
	if tier==0:_fence()
	if tier==1:_tractor()
	if tier>=4:_irrigation(automatic,work if activity=="water" else 0.0)
	if tier==6:_drone(automatic)
	if not in_row:_farmer(work)
	_air()
	c.draw_set_transform(Vector2.ZERO)
	c=null

func _sky()->void:
	var sky:=Color("233f60") if night else Color("a5bdc7") if weather=="Rain" else Color(SKY[season])
	var mist:=Color("edbf90" if season==2 else "ffedc4")
	for j in 20:r(0,j*4,352,4,sky.lerp(mist,j*.032))
	if weather=="Clear":
		disk(278,24,18,Color("fff4ae29"))
		disk(278,24,11,"fff6bc")
		if night:disk(282,21,10,"2f4966")
	for j in 4:
		var x:=int(fposmod(59+j*79+t*(1+j*.22),312))
		var y:=21+(j*11)%18
		var tint:=Color("dce6ec5e" if night else "fff7dacc")
		r(x,y,31,3,tint)
		r(x+3,y-3,21,3,tint)
		r(x+8,y-5,9,2,tint)
	for j in 3:
		var hue:=Color(HILL[season])
		if j==0:hue=hue.lerp(sky,.57)
		elif j==1:hue=hue.lerp(sky,.24)
		for x in range(0,352,4):
			var top:=roundi(45+12*j+8*sin(x*.049+j*2.2)+3*sin(x*.128+j)+4*sin(x*.012+j*2.4))
			r(x,top,4,88-top,hue)
			if season==3 or j==0 and x%12==0:r(x,top,4,3 if season==3 else 1,Color("fffaea6f"))
	r(0,78,352,86,TURF[season])
	for j in 44:
		var x:=j*8
		var height:=5+posmod(j*17,11)
		var shade:=Color(HILL[season]).darkened(.34 if j%3==1 else .17)
		r(x,80-height,6,height,shade)
		r(x+2,77-height,2,5,shade)

func _hamlet()->void:
	for row in [[18,76,39,4],[121,74,28,0],[293,78,31,2],[329,75,42,1]]:
		Garden.tree(c,Vector2(row[0],row[1]),row[2],row[3],season)
	for row in [[34,65,36,"365978"],[78,59,33,"ae5738"],[257,64,36,"626f81"]]:
		var x:int=row[0]
		var y:int=row[1]
		var w:int=row[2]
		r(x,y,w,78-y,"e6d0a2")
		r(x,y,w,3,"8e6347")
		for j in range(x+4,x+w-3,8):
			r(j,y+4,5,6,DARK)
			r(j+1,y+5,3,4,"ffd35e" if night else "8db2c1")
		for j in 8:
			r(x-4+j,y-j,w+8-2*j,1,row[3])
		r(x-4,y,w+8,2,"424144")
		r(x+6,y-13,4,6,"7d6048")
		if x==78:
			for j in 4:
				var u:=fposmod(t*.3+.25*j,1)
				disk(x+8+u*6,y-15-u*10,2+u*2,Color(1,.94,.85,.5*(1-u)))
	for x in [10,142,312]:
		r(x,42,2,36,"62524c")
		r(x-4,44,10,2,"604238")
		for j in [-3,3]:r(x+j,41,2,3,DARK)
	for pair in [[10,142],[142,312]]:
		for j in 10:
			var dx:float=(pair[1]-pair[0])*.1
			line(pair[0]+dx*j,43+sin(j*PI*.1)*6,pair[0]+dx*(j+1),43+sin((j+1)*PI*.1)*6,"504440")
	if tier>=5:
		for j in 3:
			var x:=227+j*18
			r(x,47,14,28,"5c828e")
			r(x+3,48,8,26,"84a5a7")
			r(x-1,48,16,2,"d0e1d9")
			for k in 5:r(x-1+k,47-k,16-k*2,1,"3f6b78")

func _land()->void:
	r(0,84,352,67,"859c43" if season!=3 else "e1eaf6")
	r(0,147,352,17,"d6b274" if season!=3 else "d7ddcf")
	r(0,149,352,2,"e1c184")
	for i in 52:
		r((i*37)%348,151+i*17%12,2+(i%3),1,"b39065" if i%2 else "f3d79a")
	if tier==0:
		Garden.tree(c,Vector2(24,118),49,6,season)
		Garden.tree(c,Vector2(314,111),51,4,season)
		for k in 4:Garden.flowers(c,Vector2(289+k*16,135),k,season)
	if tier<=2:
		for j in 34:
			var gx:=int((j*43+4)%339)+5
			var gy:=int((j*13+7)%60)+85
			line(gx,gy,gx-2,gy-3,"597739")
			line(gx,gy,gx+2,gy-4,"bcd055")
			if j%4==0:disk(gx+2,gy-4,1.5,"ffeb8b")
		for j in 3:
			var ax:=65+j*17
			var ay:=108+j%2*10
			if tier==0:
				r(ax-6,ay-9,13,9,"7d4833")
				r(ax-4,ay-11,9,12,"80442e")
				r(ax-4,ay-9,3,7,"965837")
				r(ax-6,ay-11,13,2,"4e392b")
				r(ax-5,ay-13,11,2,"ba744c")
	if tier>=3:
		r(11,83,330,64,"648177")
		for x in range(15,340,9):r(x,86,1,61,"86a395")

func _tunnel()->void:
	for j in 2:
		var x:=10+j*167
		for u in 161:
			var a:float=(u-80)/80.0
			var y:=roundi(39+43*(1-sqrt(maxf(0,1-a*a))))
			r(x+u,y,1,99-y,Color("d3f3eaab"))
			r(x+u,y,1,3,"eafbf1")
			r(x+u,y+3,1,1,"5f9d9d")
		for u in range(0,161,20):
			var y:=int(40+43*(1-sqrt(maxf(0,1-pow((u-80)/80.,2)))))
			r(x+u,y,2,101-y,"678b8d")
		r(x+2,79,156,3,"517477")
		r(x+61,63,40,33,"386664")
		r(x+63,65,36,31,"8abba8")
		r(x+79,65,2,30,"436f6b")
		r(x+1,89,157,2,"e7f6e8")

func _glasshouse()->void:
	var bays:=4 if tier>=5 else 3
	var width:=int(324/bays)
	for j in bays:
		var x:=14+j*width
		var half:=int(width/2)
		for u in width:
			var slope:=int(25*absf((u-half)/float(half)))
			var y:=27+slope
			r(x+u,y,1,95-y,Color("4a8999ea" if tier>=5 else "85cacae0"))
			r(x+u,y,1,3,"e9f2d9")
			if u%16==0:r(x+u,y+3,1,45-y+4,"d4eee7")
			if u%24<4:r(x+u,y+5,1,49-y,Color("ddfffe48"))
		for u in range(0,width,18):
			r(x+u,51,2,40,"e2ede5")
			line(x+u+2,72,x+u+12,55,Color("e0f6fc6b"),3)
		r(x,50,width,4,"325469")
		r(x,53,width,1,"ffefd6")
		r(x,71,width,2,"3d626d")
		r(x-1,50,4,45,"385564")
		r(x+half,28,2,23,"b2dbdb")
		if tier>=4:
			var shade:="a7ffee" if tier>=5 else "ffdd75"
			r(x+10,63,width-20,5,Color("ffde8466"))
			r(x+10,64,width-20,2,shade)
			disk(x+half,42,6,"234556")
			for k in 3:
				var angle:=t*3+k*TAU/3
				line(x+half,42,x+half+cos(angle)*4,42+sin(angle)*4,"a1d9db",2)
	r(336,50,3,47,DARK)
	if tier==4:
		for y in [81,85,89]:
			r(19,y,312,3,"87584b")
			r(19,y,312,1,"ffd66b")

func _sensors(active:bool)->void:
	for x in [30,157,288]:
		r(x,67,4,36,DARK)
		r(x-9,65,22,16,"172e3a")
		r(x-7,67,18,12,"326170")
		for j in 5:
			var h:=int(5+3*sin(j+t*1.6+x))
			r(x-6+j*3,78-h,2,h,"65efb5" if active else "ffe28a")
		r(x+8,63,2,3,"5affe4" if active else "ffba41")

func _field(progress:float)->void:
	var count:int=[2,4,8,11,11,12,13][tier]
	var rows:=2 if tier==0 else 3
	for row in rows:
		var y:=104+row*19
		var left:=int((352-count*(42 if tier<=1 else 23))/2)-row*3
		var w:=352-2*left
		r(left-3,y-12,w+6,18,"5a4931")
		r(left-2,y-12,w+4,15,"a1673e")
		r(left-2,y-12,w+4,2,"d29054")
		for k in range(0,w-3,8):
			r(left+k,y-5+(k%5),3,1,"78462c")
			r(left+k+3,y-9+(k%4),2,2,"c0804a")
		if tier>=4:r(left,y+2,w,2,"334e52")
		for j in count:
			var x:=roundi(left+(j+.5)*w/count)
			_plant(x,y,progress,j+row*5)

func badge(canvas,id:String)->void:
	c=canvas
	crop=id
	c.draw_circle(Vector2(431,100),13,Color("e2e9bd"))
	c.draw_set_transform(Vector2(431,110),0,Vector2(.7,.7))
	_plant(0,0,1,1)
	c.draw_set_transform(Vector2.ZERO)
	c=null

func _plant(x:int,y:int,g:float,phase:int)->void:
	var sway:=roundi(sin(t*1.7+phase*.8))
	r(x-7,y,14,2,Color("492c267f"))
	if g<.03:
		r(x-4,y-2,8,2,"65442d")
		r(x-1,y-2,2,1,"f0cf73")
		return
	var tall:=crop in ["corn","pepper","tomato","cucumber"]
	var h:=roundi(4+g*(20 if tall else 9))+phase%3
	if crop in ["onion","carrot","moonroot"]:
		for j in 5:
			var top:=y-h-4+j%2*3
			var end:=x+3*(j-2)+sway
			line(x,y-2,end,top,LEAF,2)
			line(x,y-4,end,top+1,"81be46" if j%2 else LIME,1)
			if crop=="carrot":disk(end,top,1.6,"7aaa39")
		if g>=.66:
			if crop=="onion":
				disk(x,y-3,4,"e9a14c")
				r(x-2,y-7,4,6,"ffe196")
			elif crop=="moonroot":
				r(x-3,y-6,5,7,"e0b274")
				line(x+1,y-5,x+6,y-2,"edc393",2)
				line(x-1,y-4,x-7,y,"e0b274")
			else:
				r(x-3,y-5,6,5,"f77823")
				r(x-2,y-5,4,2,"ffcd65")
		return
	if tall and g>.42 and crop!="corn":r(x-3,y-h-2,2,h+3,"836044")
	line(x,y,x+sway,y-h,"2e5c38",2)
	for j in (5 if g>.35 else 2):
		var dx:=-1 if j%2==0 else 1
		var u:=x+(sway if j>1 else 0)
		var v:=y-3-int(j*(h-2)/5)
		var length:=int(3+5*g-j*.5)
		if crop in ["potato","tomato","ember_pumpkin","frostleaf"]:
			disk(u+dx*(length-2),v-2,2.5,"285b35")
			disk(u+dx*(length-2),v-3,2.3,"70a840")
		line(u,v,u+dx*length,v-3,LEAF,4)
		line(u,v-1,u+dx*length,v-4,LIME if j%3 else "7baf4a",2)
	if g<.66:return
	match crop:
		"corn":
			r(x+sway-2,y-h-4,4,3,"ffdc88")
			r(x-6,y-15,5,8,"f4a642")
			r(x-5,y-16,3,8,"ffe35c")
		"tomato":
			for j in 3:
				disk(x-4+j*4,y-8-j%2*5,3,"c2382e")
				r(x-6+j*4,y-10-j%2*5,2,2,"ff9961")
		"pepper","cucumber":
			for dx in [-4,4]:
				r(x+dx,y-14,4,8,"154e34")
				r(x+dx+1,y-14,2,6,"97cd44" if crop=="pepper" else "50a473")
				if crop=="pepper":r(x+dx+2,y-6,2,2,"83b64d")
		"ember_pumpkin":
			disk(x,y-4,6,"c56124")
			disk(x,y-4,4,"ff9d2e")
			r(x-1,y-9,2,9,"ffcd5d")
			r(x-1,y-12,2,3,DARK)
		"lettuce","springbell":
			for j in 5:
				var dx:=x+(j-2)*3
				var up:=y-5-absi(j-2)*2
				disk(dx,up,4,"265c41")
				disk(dx,up-2,3,"87ca46" if crop=="lettuce" else "74893f")
				line(dx,up-2,x,y-1,"c7da68")
			if crop=="springbell":
				for j in [-1,1]:disk(x+4*j,y-14,1.6,WHITE)
		"buckwheat":
			for j in 5:
				var bx:=x+(j-2)*3
				var by:=y-12-(j+phase)%3*3
				line(x,y-2,bx,by,"a44135")
				disk(bx,by,2,WHITE)
				disk(bx-1,by+2,1.1,"ffc5bc")
		"honeybean":
			for j in [-1,1]:
				for k in 3:disk(x+4*j+k,y-11+k*3,2.5,LIME)
		"zucchini":
			line(x-6,y-6,x+6,y-11,"295b28",8)
			line(x-6,y-7,x+5,y-12,"a3c844",5)
			disk(x-7,y-7,2,"ffcf3e")
		"frostleaf":
			disk(x,y-6,6,"93bf3d")
			disk(x+1,y-7,4,"d2e673")
			r(x,y-10,2,8,"fff2af")
		_:
			for j in [-4,4]:disk(x+j,y-h+4,2.1,"fff8e2")
			r(x-6,y-3,5,3,"d9a657")

func _fence()->void:
	for x in [9,255]:
		for j in 6:
			r(x+j*16,131,5,15,"855330")
			r(x+j*16,131,4,13,"ecb974")
		for y in [134,140]:
			r(x,y,85,3,"815335")
			r(x,y,85,2,"cf9154")

func _tractor()->void:
	r(13,121,42,14,"ba402d")
	r(16,111,21,12,"9e3f2c")
	r(18,112,17,10,"7fbbcf")
	r(12,109,28,3,"e65935")
	r(41,111,3,11,"535152")
	for j in [[24,137,10],[49,138,7]]:
		disk(j[0],j[1],j[2],DARK)
		disk(j[0],j[1],j[2]*.65,"dab76c")
		disk(j[0],j[1],2,"795e3d")

func _irrigation(active:bool,work:float)->void:
	for x in range(55,350,79):
		r(x,91,2,53,"425052")
		r(x-3,89,8,4,"c1e8e5")
		if active or work>0:
			for j in 6:
				var u:=fposmod(t*1.4+j*.16,1)
				r(x+cos(j*9)*10*u,93+u*29,1,3,"b2fff9")

func _drone(active:bool)->void:
	var x:=int(170+119*sin(t*.6)) if active else 286
	var y:=int(26+sin(t*2)*3) if active else 92
	r(x-17,y-2,34,2,DARK)
	r(x-8,y-2,16,7,"253e49")
	r(x-7,y-3,14,4,"e1f6e8")
	r(x-3,y+4,6,2,"64ffcc")
	for dx in [-14,14]:
		var span:=int(4+absf(sin(t*14))*4)
		r(x+dx-span,y-5,span*2,2,"eff8d6")
		r(x+dx-1,y-5,2,4,"334e4a")

func _farmer(work:float)->void:
	var phase:=fposmod(t*.11,2)
	var x:=int(55+242*(1-absf(phase-1)))
	Actor.draw_actor(c,Vector2(x,160),Vector2.UP if work>0 else Vector2.RIGHT if phase<1 else Vector2.LEFT,work<=0,t*8.0)
	if work<=0:return
	match activity:
		"water":
			for j in 8:r(x-13+j*4,122+int((1-work)*18)+j%3,2,3,"9ce8ff")
		"sow":
			for j in 9:
				var u:=1.-work
				disk(lerpf(x,72+j*26,u),131-27*sin(u*PI),1.5,"ffe683")
		"harvest":
			var bx:=x+19
			r(bx-9,145,20,12,"664126")
			r(bx-8,145,18,10,"b9763b")
			for j in 3:r(bx-9,147+j*3,20,1,"ffba64")
			for j in 7:
				var u:=clampf(1.35-work*1.4-j*.05,0,1)
				disk(lerpf(94+j*27,bx-6+j*2,u),117+28*u-42*sin(u*PI),3,produce)
		"build":
			for j in 12:
				var bx:=27+j*26
				var by:=49+j%3*17-work*24
				var size:=int(1+3*sin(PI*work))
				r(bx-size,by,2*size,1,"ffea8d")
				r(bx,by-size,1,2*size,WHITE)

func _air()->void:
	if night:r(0,0,352,164,Color("13294744"))
	if weather in ["Snow","Rain"]:
		for j in 42:
			var y:=fposmod(j*37+t*(27 if weather=="Snow" else 98),157)
			var x:=fposmod(25*j-y*.26,348)
			if tier>=2 and y>39 and x>18 and x<335:continue
			r(x,y,2,2 if weather=="Snow" else 5,Color("f2faff9a"))
