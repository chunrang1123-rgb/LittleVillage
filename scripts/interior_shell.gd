extends "res://scripts/interior_pixels.gd"
## Four renovation grades share a footprint. The view beyond the screens
## changes with the season, the direction of the room and the time of day.
const SEASONS:=[
	[0x91cad5,0xffe6bc,0x86a8ac,0x658f8e,0x346c60,0x8db35c,0xf19ba2,0xffd7cc],
	[0x56b9d1,0xfff2bf,0x608faa,0x35788b,0x155a59,0x6daa52,0x327347,0xc3d563],
	[0x93bcce,0xffdf9e,0x9e9893,0xac7457,0x864439,0xd6a44c,0xb54f30,0xffb03e],
	[0x85aec9,0xfff4e1,0xb9c3cc,0x859eb4,0x3a6077,0xc8e0e1,0x6d92a2,0xf2f3e9]]
const NIGHT:=[0x1c2447,0x926877,0x48486e,0x34355a,0x122643,0x245067,0x233a47,0x729295]
const SUNSET:=[0x787ca6,0xffbb75,0xad716f,0x865366,0x563852,0xaf6f41,0x863f3b,0xe89e52]
var wood:int
var light:int
var trim:int

func bake(tier:int,id:int,season:int,phase:int)->Image:
	new_image(360,216,season*910+3575+id*151+tier*39)
	wood=[0x815130,0x97572e,0x533735,0x513537][tier]
	light=[0xc59663,0xcf8443,0x946249,0xb07049][tier]
	trim=[0x563e2d,0x62301f,0x332429,0x2f282b][tier]
	r(0,0,360,216,0x2d2327)
	_floor(tier,id,phase)
	var plaster:int=[0xc7a37b,0xf5d8a3,0xedddc0,0xf4e7cd][tier]
	r(12,6,336,90,plaster)
	# Side walls with inset shelves or clay plaster.
	for i in 135:
		r(rng.randi_range(17,339),rng.randi_range(10,90),rng.randi_range(1,3),1,plaster-0x090907)
	var w:int=[96,156,206,238][tier]
	if id in [0,1,4]:w-=22
	if id==5:w+=14
	var x:=180-w/2
	var y:int=[24,18,15,12][tier]
	var h:int=[47,60,66,71][tier]
	if tier>0:
		for side in 2:
			var a:=18 if side==0 else 360-x+5
			_slats(a,10,x-23,84,tier)
			if tier>=2:_niche(a+5,20,x-33,61,side,id)
			else:_scroll(a+11,24,x-47,id+side)
	else:
		for u in [47,285]:_scroll(u,22,30,id)
		for i in 3:r(18,77+i*6,324,1,light)
	# A single landscape behind the mullions, not repeated per pane.
	panel(x-5,y-5,w+10,h+11,DARK,wood)
	panel(x-2,y-2,w+4,h+4,light,trim)
	_view(x,y,w,h,season,phase,id)
	var panes:=3 if tier<=1 else (4 if tier==2 else 5)
	for i in range(1,panes):
		var px:=x+w*i/panes
		r(px-1,y,3,h,trim)
		r(px-1,y,1,h,light)
	if tier==0:
		for i in 2:r(x,y+14+i*16,w,2,wood)
	elif tier==1 or id in [0,1,4]:
		for px in [x,x+w-17]:
			r(px,y,17,h,0xf9d498 if phase else 0xf5e2b5)
			for k in 4:r(px+k*5,y,1,h,wood)
			for k in range(2,h,9):r(px,y+k,17,1,wood)
			for k in [0,15]:r(px+k,y,2,h,trim)
	else:
		r(x,y+8,w,2,trim)
		for px in range(x,x+w-4,8):r(px,y,1,8,wood)
	r(x-7,y+h+2,w+14,3,trim)
	r(x-7,y+h+2,w+14,1,BRASS if tier>1 else light)
	# Broad beam, recessed lighting, wooden threshold.
	r(12,91,336,7,trim)
	r(13,92,332,3,wood)
	r(11,91,338,1,light if tier<2 else GOLD)
	for u in [5,342]:
		panel(u,3,13,201,DARK,wood)
		r(u+3,4,2,195,light)
		r(u+10,10,2,191,trim)
		for v in [11,90,189]:
			panel(u,v,13,6,DARK,trim)
			for dx in [3,9]:r(u+dx,v+2,1,1,BRASS)
	panel(4,1,352,10,DARK,wood)
	r(7,3,344,2,light)
	r(6,8,347,2,trim)
	if tier>=2:
		for a in range(56,315,62):
			r(a,9,7,2,GOLD)
			r(a+1,9,5,2,PEARL)
	for px in [x-7,360-x+7]:
		_pendant(px,22 if tier>1 else 29,tier)
	if tier==3:
		for px in [15,330]:
			for i in 3:
				r(px+2*i,9+3*i,15-5*i,3,0x357770)
				r(px+2*i+1,9+3*i,13-5*i,1,BRASS)
		for px in [107,235]:r(px,89,19,2,BRASS)
	return im

func _floor(tier:int,id:int,phase:int)->void:
	var ivory:=tier==3 and id in [2,3,5]
	var band:=24 if ivory else (13 if tier==2 else 10)
	var tones:Array=[
		[0xa56d46,0xb5784d,0xbc8053,0xad7042],
		[0xd39956,0xd69857,0xe0a15c,0xde9b54],
		[0xae7151,0xa66b4a,0xac7152,0xb87957],
		[0xd2a87c,0xe4b685,0xdaaa79,0xd9a976]][tier]
	if ivory:tones=[0xe9d8bf,0xe7d3bb,0xe5d5c0,0xeadbc8]
	var edge:=0xb89979 if ivory else trim
	r(15,98,330,106,edge)
	for row in range(0,101,band):
		var x:=16-rng.randi_range(0,61)
		while x<344:
			var span:=53 if ivory else rng.randi_range(54,93)
			var fill:int=tones[rng.randi_range(0,3)]
			if phase==2:fill-=0x271d10
			var top:=98+row
			r(x,top,span-1,band-1,fill)
			r(x,top,span-1,1,fill+0x0e0a08)
			for j in (3 if ivory else 6):
				var a:=x+rng.randi_range(1,span-19)
				var b:=top+rng.randi_range(3,band-3)
				if ivory:
					line(a,b,a+7,b-2,fill-0x070709)
					line(a+6,b-2,a+11,b-1,fill-0x060608)
				else:r(a,b,rng.randi_range(4,16),1,fill-0x080806 if j%2 else fill+0x070605)
			x+=span
	# Restate clipped outside edges and the polished front edge.
	r(0,96,7,120,DARK)
	r(354,96,6,120,DARK)
	r(0,213,360,3,DARK)
	panel(4,198,352,16,DARK,trim)
	r(7,199,346,3,light)
	r(7,203,346,4,wood)
	if tier>1:
		r(13,202,334,1,GOLD)
		for p in [12,329]:panel(p,201,18,7,INK,GOLD)
	for i in 2:
		var offset:=i*4
		var t:=0x805636 if tier<3 else 0xb69a7e
		r(18,98+offset,324,4,t if i==0 else t+0x100e0b)

func _scroll(x:int,y:int,w:int,k:int)->void:
	panel(x,y,w,43,trim,0xeacb92)
	r(x+4,y+3,w-8,36,PEARL)
	oval(x+w/2+3,y+13,4,4,0xe98952)
	for i in range(0,w-9,2):
		var h:=roundi(10+5*sin(i*.18+k))
		r(x+5+i,y+38-h,2,h,0x75a18b)
		r(x+5+i,y+32-h/3,2,h/3+6,0x406858)
	r(x-2,y+41,w+4,3,wood)

func _slats(x:int,y:int,w:int,h:int,tier:int)->void:
	r(x,y,w,h,trim)
	for i in range(0,w-2,4):
		r(x+i,y,3,h,wood)
		r(x+i,y,1,h,light if tier<3 else 0xb58459)

func _niche(x:int,y:int,w:int,h:int,side:int,id:int)->void:
	panel(x,y,w,h,DARK,light)
	panel(x+2,y+2,w-4,h-4,wood,0xb68155)
	for k in 2:
		var top:=y+k*28
		r(x+3,top+3,w-6,3,0xf5bd70)
		r(x+3,top+3,w-6,1,BRASS)
		r(x+3,top+6,w-6,6,0xd49d64)
		var a:=x+w/2
		if (id+side+k)%3==0:
			for j in 4:
				var bh:=12+posmod(j*7,9)
				r(a-8+j*4,top+29-bh,4,bh,[0x7e4134,0x317068,0xd9ae72,0x3e4644][j])
				r(a-8+j*4,top+33-bh,3,2,BRASS)
		else:jar(a,top+28,15 if k==0 else 18)
		r(x+2,top+29,w-4,3,trim)

func _pendant(x:int,y:int,tier:int)->void:
	r(x,8,1,y-3,trim)
	r(x-4,y,9,2,trim)
	var t:=0xffdd86 if tier<3 else 0xffc661
	bevel(x-7,y+2,15,14,trim)
	bevel(x-6,y+3,13,12,t)
	r(x-4,y+4,9,9,0xfff5c6)
	r(x-3,y+3,1,12,0xfdb457)
	r(x+3,y+3,1,12,0xfdb457)
	r(x-4,y+16,9,2,trim)
	r(x-1,y+18,3,4,GOLD)

func _view(x:int,y:int,w:int,h:int,s:int,phase:int,id:int)->void:
	var tones:Array=NIGHT if phase==2 else (SUNSET if phase==1 else SEASONS[s])
	var base:=y+h
	for j in range(0,h,3):
		var k:=minf(1.0,1.9*j/h)
		var sky:=col(tones[0]).lerp(col(tones[1]),k)
		im.fill_rect(Rect2i(x,y+j,w,mini(3,h-j)),sky)
	var sx:=x+roundi(w*(0.34 if id%2==0 else 0.68))
	oval(sx,y+int(h*.27),6,6,0xfff2cc)
	if phase==2:
		for j in 25:r(rng.randi_range(x+1,x+w-1),rng.randi_range(y+2,y+h/3),1,1,0xf1f1dc)
	else:
		for j in 9:
			var a:=x+rng.randi_range(4,w-28)
			var b:=y+rng.randi_range(3,h/3)
			r(a,b,rng.randi_range(9,23),1,tones[1])
			r(a+4,b-2,7,2,tones[1])
	# The receding terrain has a V-shaped ridge and a strip of water.
	for j in range(0,w,2):
		var u:=float(j)/w
		for n in 3:
			var mix:=.34+.159*n+.19*sin(u*PI)+.06*sin(u*17+n*11+id)+.031*cos(u*40+id*2)
			var py:=y+roundi(mix*h)+rng.randi_range(-1,1)
			r(x+j,py,2,base-py,tones[n+2])
			if n==0 and s==3:r(x+j,py,2,3,tones[7])
			if n==2 and j%4==2:r(x+j,py-2,1,4,tones[4])
	var horizon:=base-roundi(h*.19)
	r(x,horizon,w,base-horizon,tones[2])
	for j in 62:
		r(x+rng.randi_range(0,w-13),horizon+rng.randi_range(0,base-horizon-1),rng.randi_range(1,13),1,tones[1] if j%4==0 else tones[3])
	for u in [x+6,x+w-22,x+17,x+w-36]:
		var ht:=rng.randi_range(15,h/2+2)
		var center:int=u+5
		r(center,base-ht,2,ht,tones[4])
		for i in range(0,ht-3,3):
			var bw:=mini(10,2+i/2)
			r(center-bw,base-ht+i,2*bw,4,tones[4])
			r(center-bw,base-ht+i,3,1,tones[7] if s==3 else tones[6])
	for side in 2:
		for j in mini(15,w/8):
			var dx:=x+4+j*2 if side==0 else x+w-6-j*2
			var dy:=base-maxi(4,roundi((17-j)*.65))+rng.randi_range(-1,1)
			r(dx-3,dy+1,8,base-dy-1,tones[6])
			r(dx-2,dy,6,3,tones[7])
			r(dx,dy+3,2,1,tones[5])
