extends RefCounted
## Five small woodcuts, drawn on the same 320 × 134 grid. The yellow mug,
## phone and shoot travel with the farmer. No generated textures or game RNG.
var canvas:Control
var font:Font
var t:float

func draw_scene(target:Control, scene:int, progress:float, face:Font) -> void:
	canvas = target
	font = face
	t = progress
	match scene:
		0: _night_shift()
		1: _after_close()
		2: _morning()
		3: _ride()
		4: _home()
	canvas = null

func box(x:float,y:float,w:float,h:float,rgb:int,a:=1.0) -> void:
	var color := Color.hex((rgb<<8)+255)
	color.a = a
	canvas.draw_rect(Rect2(roundf(x)*2,roundf(y)*2,roundf(w)*2,roundf(h)*2),color)

func words(x:int,y:int,w:int,text:String,pt:int,rgb:int) -> void:
	canvas.draw_string(font,Vector2(x*2,y*2),text,HORIZONTAL_ALIGNMENT_CENTER,w*2,pt,Color.hex((rgb<<8)+255))

func oval(x:float,y:float,w:int,h:int,rgb:int,a:=1.0) -> void:
	for row in range(-h,h+1):
		var side := roundi(w*sqrt(1.0-pow(float(row)/(h+0.4),2)))
		box(x-side,y+row,2*side+1,1,rgb,a)

func stroke(x:float,y:float,bx:float,by:float,width:int,rgb:int,a:=1.0) -> void:
	var steps := maxi(1,ceili(maxf(absf(x-bx),absf(y-by))))
	for i in steps+1:
		box(lerpf(x,bx,float(i)/steps),lerpf(y,by,float(i)/steps),width,width,rgb,a)

func sky(start:int,end:int,top:int,bottom:int) -> void:
	var c := Color.hex((top<<8)+255)
	var d := Color.hex((bottom<<8)+255)
	for row in range(start,end,2):
		canvas.draw_rect(Rect2(0,row*2,640,4),c.lerp(d,float(row-start)/(end-start)))

func _night_shift() -> void:
	sky(0,86,0x15223e,0xa56677)
	oval(239,24,23,23,0xedc9d2,.09)
	oval(239,24,10,10,0xffd99d)
	for j in 19:
		box((j*48)%350-28,18+posmod(j*17,36),16+j,1+j%3,0x625675,.55)
	# Rooftops above the river. A tower on the far ridge.
	for x in range(0,320,2):
		var ridge := 62-roundi(17*exp(-pow((x-86.0)/31,2)))+roundi(2*sin(x*.13))
		box(x,ridge,2,90-ridge,0x564760)
	box(86,17,2,33,0x392e46)
	box(87,7,1,15,0x392e46)
	box(86,7,2,2,0xff8274 if t<.5 else 0xc36f7c)
	box(82,22,10,7,0x282a47)
	box(81,23,12,1,0xfda279)
	box(82,26,10,1,0xffdb9e)
	for layer in 2:
		for i in 15:
			var x := i*24+layer*11-12
			var h := 13+posmod(i*23+layer*21,28+layer*11)
			var y := 82-h
			if i in [3,4,10]: y += 12
			box(x,y,21,83-y,0x494362 if layer==0 else 0x1d2e49)
			box(x+1,y,2,83-y,0x62607e,.64)
			box(x+3,y-3,8,3,0x343957)
			for j in range(y+3,81,4):
				for k in 4:
					if (j*3+k*7+i*3)%11<5:
						box(x+3+4*k,j,2,1,[0xffc58c,0x769cbb,0xb28f96][(i+j+k)%3])
	box(0,83,320,14,0x30405b)
	for j in 84:
		box((j*73)%320,83+j%12,3+j%6,1,[0x867693,0xf2b078,0x94b6dc][j%3],.52)
	for j in 22:
		box(j*16,84,2,7,0x242f48)
	box(0,83,320,2,0x191e38)
	for i in 6:
		box(fposmod(i*57+t*(80+i*8),320),82,3,1,0xfad4a3)
	# Rain on office glass and blinds
	for i in 56:
		var x := i*73%323
		var y := int(fposmod(i*43+t*(19+i%14),96))
		box(x,y,1,2+i%5,0xcbd3f3,.23)
		box(x,y+2+i%5,1,1,0xf1ebef,.4)
	for x in [8,59,136,215,295]:
		box(x,0,6,103,0x121c30)
		box(x+6,0,1,98,0x8a7588)
	box(0,0,320,5,0x101c31)
	box(0,4,320,2,0x494462)
	box(0,95,320,39,0x111b2a)
	box(0,95,320,2,0x526079)
	# Desk, monitor and the pool of cold light on a tired worker.
	box(19,100,274,4,0x765761)
	box(19,100,274,1,0xf7ad75)
	box(19,104,274,3,0x32243c)
	for x in [30,268]: box(x,107,6,27,0x070e1c)
	box(99,71,5,29,0x212336)
	box(84,98,37,2,0x2c3754)
	box(67,51,70,42,0x111626)
	box(68,52,68,39,0x354461)
	box(69,53,66,36,0xacbfc1)
	box(69,53,66,4,0x4b7495)
	box(76,60,53,28,0xd4e1d5)
	for i in 7: box(79,62+i*3,15+(i*37)%28,1,0x6d929b)
	box(114,68,11,13,0x6b8b9d)
	for j in 4: box(115+j*2,76-j,1,4+j,0xcff3da)
	box(86,97,63,3,0x829194)
	box(86,97,63,1,0xd6d4ba)
	# Bent shoulders and typing fingers, alternating sleeves.
	oval(176,83,21,25,0x1a2334)
	box(154,79,37,24,0x283352)
	box(154,79,4,17,0x88b3bc)
	stroke(160,83,148,95,7,0x627e98)
	stroke(148,95,134,94,4,0x97b4be)
	box(127,94+sin(t*84),8,3,0xdba082)
	box(161,69,9,9,0x926161)
	oval(164,60,16,15,0x14172a)
	box(147,56,17,13,0xf7b896)
	box(150,67,12,6,0xdaa687)
	box(146,63,3,3,0xf1b895)
	oval(165,55,17,11,0x161b32)
	box(150,52,12,10,0x161b32)
	box(147,60,10,3,0x222b3f)
	box(148,60,6,2,0xb3d3cc)
	box(158,49,11,2,0x45506a)
	box(163,47,8,1,0x57647a)
	box(165,64,5,5,0xb37d75)
	box(164,72,15,6,0x91a3ae)
	oval(185,93,23,17,0x101729)
	box(162,92,47,26,0x101729)
	box(169,82,31,2,0x33405a)
	box(184,117,4,17,0x0a1221)
	# Overdue papers, the small plant and a phone lighting up nearby.
	for j in 8:
		box(216+j%3,84+j*2,32,2,0x8791a6 if j%3 else 0x494c70)
		box(217+j%3,84+j*2,26,1,0xc1b29f)
	box(40,85,16,15,0xd9924c)
	box(41,85,14,2,0xffdf8b)
	box(54,89,6,7,0xd9924c)
	box(56,90,3,4,0x33385c)
	stroke(47,84,45,74,1,0x81a391)
	oval(41,75,4,2,0x77a48b)
	oval(48,77,3,1,0x9dbc78)
	box(257,97,21,3,0x202031)
	box(259,96,17,1,0xfbb772)
	oval(267,96,14,4,0xfea953,.22+.12*sin(t*27))

func _after_close() -> void:
	sky(0,134,0x132038,0x403952)
	for i in 12:
		box(i*31+8,6+i*7%37,14,58,0x665472,.45)
		for j in 9: box(i*31+10,16+i*7%37+j*6,7,2,0xeeb186,.16)
	box(0,85,320,49,0x291e33)
	box(0,86,320,48,0x674450)
	for i in 22: box((i*97)%310,88+i*13%46,22+i%13,1,0x865463,.56)
	box(58,82,24,23,0x1e2337)
	box(33,103,79,4,0x182034)
	box(8,9,145,84,0x111828)
	box(9,10,143,81,0x222e47)
	box(12,13,137,73,0x142139)
	box(12,13,137,16,0x293656)
	words(14,24,49,"증시 급락",14,0xffe7c0)
	for j in 6: box(20,34+j*9,121,1,0x2d3753)
	var prices := [7,11,9,10,7,12,11,14,10,13,19,14,20,22,20,28,33,31,38,41]
	for i in mini(prices.size(),12+floori(t*19)):
		var x := 20+i*6
		var cost:int = prices[i]
		var prev:int = prices[maxi(0,i-1)]
		var candle := 0x6dc4ee if cost>=prev else 0xf58290
		box(x+1,31+mini(cost,prev),1,6+absi(cost-prev),candle)
		box(x,34+mini(cost,prev),3,2+absi(cost-prev),candle)
		if i:stroke(x-5,39+prev,x+1,39+cost,1,0x87adce)
	box(20,112,112,19,0x171a2b)
	for i in 15:
		for j in 3: box(24+i*7,114+j*6,6,4,0x424861)
	# A worn phone beside a stack of expense receipts.
	for i in 3:
		box(233+6*i,59+i*8,67,51,0x44313d)
		box(233+6*i,58+i*8,67,51,0xc7aa91)
		for j in 5: box(242+6*i,67+8*i+4*j,32+j*13%16,1,0x89767b)
	box(160,5,85,124,0x0e1525)
	box(158,9,89,116,0x0e1525)
	box(161,8,83,116,0x47536b)
	box(162,9,81,115,0x1c263d)
	box(165,16,75,97,0x354362)
	box(194,12,16,1,0x647895)
	words(165,32,75,"부재중 전화",12,0xf6b77d)
	oval(202,48,11,11,0x9ac4ca)
	oval(202,45,4,4,0x516b80)
	oval(202,54,7,4,0x516b80)
	words(165,71,75,"엄마",16,0xffefc8)
	if t>.25:
		box(169,79,67,21,0xffdd9b)
		box(168,81,69,17,0xffdd9b)
		words(169,92,67,"밥은 먹었니?",13,0x50374b)
	box(193,118,18,1,0x7b88a3)
	# Cold vending machine coffee.
	oval(282,115,22,5,0x382535,.6)
	box(268,91,31,24,0x985449)
	box(267,85,33,14,0xceb599)
	box(273,88,24,21,0xe3c8a6)
	oval(283,85,17,6,0xf8ddad)
	oval(283,85,14,4,0x492a37)
	oval(283,85,11,3,0x643739)

func _morning() -> void:
	sky(0,134,0x85959e,0x424e62)
	sky(0,86,0xe8a392,0xffefbf)
	oval(227,36,24,24,0xfff2ae,.4)
	oval(227,36,11,11,0xfff8cf)
	for i in 15:
		box(fposmod(i*57+6*t,340)-20,4+posmod(i*23,48),i+29,1+i%3,0xffe8c9,.74)
	for i in 12:
		var h := 12+(i*19)%25
		var x := i*19+86
		box(x,89-h,18,h,0xc39798 if i%3 else 0xb69191)
		for j in range(92-h,87,5):
			box(x+2,j,12,2,0xe2b588)
	for x in [125,184,268,310]:
		box(x,0,4,86,0x8f7c7a)
		box(x+4,0,2,86,0xffedd3)
	box(0,79,320,6,0xf8ebcc)
	box(0,85,320,4,0x9e8683)
	# Privacy screen with bands of dawn light.
	box(0,0,101,103,0x768e92)
	for j in 9:
		var x := 9+12*j+2*sin(t*4+j*.2)
		box(x,0,4,101,0x516d7b,.85)
		box(x+4,0,4,101,0x95aaa6)
		box(x+9,0,3,101,0xf4d5ab,.67)
	for x in [0,56,122,158,234,286]:
		for i in 12:box(x-i*2,89+i*3,29,3,0xfddea6,.25)
	# Bed, pillow and a single drip.
	box(23,63,7,71,0x405164)
	box(27,63,2,71,0xf8d8af)
	box(26,98,210,32,0x859ca7)
	oval(70,92,39,17,0xc4ccc6)
	oval(67,89,32,15,0xf3ebcd)
	oval(183,104,59,14,0xcec9b5)
	var breath := roundi(sin(t*12))
	oval(78,84,20,15,0x2e3042)
	box(65,72,14,12,0x2e3042)
	oval(84,82,13,10,0xe0a885)
	box(83,71,11,5,0xecb799)
	box(79,74,2,5,0x2f394e)
	box(79,75,1,2,0xe9e2cc)
	box(87,70,2,3,0xffcc9b)
	box(91,76,2,1,0x915660)
	box(72,78,9,7,0x2e3042)
	oval(78,85,3,3,0xc0866e)
	box(65,71,10,2,0x665868)
	box(92,84,17,9,0xc58e73)
	oval(120,96+breath,27,14,0xdcdac0)
	oval(142,98+breath,35,15,0x9ab3b8)
	oval(178,100,44,13,0x98b0ae)
	oval(182,95,31,10,0xbdd1c2)
	box(108,96+breath,118,34,0xa7bbb3)
	for k in 5:
		stroke(117+k*21,93+posmod(k*7,8)+breath,107+k*20,121,3,0x709497,.6)
		stroke(120+k*21,93+posmod(k*7,8)+breath,110+k*20,121,2,0xd6d8b8,.6)
	box(41,108,190,6,0x496074)
	box(41,108,190,2,0xf1dcb4)
	for k in range(45,232,26):
		box(k,112,4,20,0x5e7480)
		box(k,112,1,17,0xf2d5ad)
	box(26,128,208,6,0x4e6a7d)
	# Rim light and pale shadows beneath the glass bottle.
	box(54,16,2,88,0x3d5465)
	box(56,17,1,77,0xead1a6)
	box(45,16,26,2,0x394f60)
	box(64,18,1,6,0x29495a)
	box(57,23,15,23,0x465e6b)
	box(58,24,13,21,0xece5c8)
	box(59,34,11,10,0xaac4c0)
	box(60,25,2,15,0xfff2d6)
	box(63,46,3,8,0xe5d5bd)
	box(64,47+fposmod(t*17,7),1,1,0x648396)
	stroke(64,54,57,66,1,0xd9d7b8)
	stroke(57,66,57,87,1,0xd9d7b8)
	stroke(57,87,63,95,1,0xd9d7b8)
	stroke(63,95,89,98,1,0xd9d7b8)
	# Nightstand, phone and mug from the office.
	box(246,102,74,32,0x665967)
	box(243,99,77,5,0xfdcb92)
	box(251,110,64,20,0x89747a)
	box(272,114,20,2,0xe4bf99)
	box(250,96,25,3,0x322e42)
	box(276,82,17,17,0xda834b)
	box(277,83,10,15,0xf4b066)
	box(292,85,6,11,0xec9656)
	box(293,87,3,7,0xafa095)
	box(276,81,17,2,0xffdeb2)
	for k in 13:box(172-k*4,69+k*5,62,5,0xffe3a5,.08)

func _hills() -> void:
	sky(0,134,0xf3a884,0xffedb3)
	oval(243,25,24,24,0xffdf8c,.48)
	oval(243,25,11,11,0xfff6bf)
	for i in 11:
		var x := i*73%345-16+8*t
		var y := 11+(i*17)%35
		box(x,y,i+26,1+i%4,0xffe2b5,.74)
		box(x+4,y-2,i+11,2,0xffd8a6,.8)
	for j in 3:
		var color:int = [0xb98480,0x777f82,0x487172][j]
		for x in range(0,320,2):
			var y := roundi(46+j*11+14*sin(.035*x+j*2)+5*sin(.083*x+j*9)+2*sin(.17*x))
			box(x,y,2,92-y,color)
			if j==2 and y<75:
				box(x,y-((x*7)%5),2,6,0x487172)
				box(x,y+2,2,2,0x638271)
		for i in 7:box(23+i*50,49+j*9+i%4,34+i*3,2,0xffdeb8,.15)
	for j in 4:
		var x := 152+13*j+24*t
		var y := 19+5*absf(j-1)+sin(t*2+j)*3
		var flap := roundi(sin(j+t*22)*2)
		stroke(x-2,y-flap,x,y,1,0x724b48)
		stroke(x+2,y-flap,x,y,1,0x724b48)

func _pine(x:int,y:int,h:int) -> void:
	box(x-1,y-h,2,h,0x624339)
	for i in range(4,h-2,4):
		var w := 2+i/4
		box(x-w,y-h+i,2*w,4,0x203e38)
		box(x-w,y-h+i,w,2,0x457356)
		box(x-w+1,y-h+i-2,w,2,0x61844e)

func _ride() -> void:
	_hills()
	box(0,78,320,20,0x8a9a62)
	for i in 7:
		var x := i*51-8+roundi(2*t)
		box(x,76,42,9,0xddc07c)
		box(x-2,78,39,8,0xbacc84)
		for k in 5:box(x+2+7*k,79,2,4,0x73a168)
	box(0,87,320,13,0x78a399)
	for i in 35: box(fposmod(i*33-t*9+324,327),87+i*13%11,6+i%11,1,0xffefae,.65)
	box(0,100,320,14,0x3f4140)
	box(0,99,320,2,0x706559)
	for i in 12: box(fposmod(330+32*i-t*30,330),110,15,1,0xd4bd88)
	# A little county bus and a destination plate.
	var x := roundi(15+180*t)
	box(x+6,65,95,1,0xffdf9a)
	box(x+3,66,99,4,0xffedba)
	box(x,70,104,34,0xf3d7a4)
	box(x+1,71,103,18,0x263b47)
	for i in 7:
		var left := x+3+i*11
		box(left,73,9,14,0x6b9596)
		box(left,74,9,3,0x91b7ac)
		if i in [0,2,3,6]:
			oval(left+5,82,2,3,0x223f47)
			box(left+2,85,7,3,0x223f47)
		stroke(left+2,75,left+1,84,1,0xd7dcaf,.5)
	box(x+2,90,102,12,0x287773)
	box(x+2,92,102,2,0x7fac73)
	box(x+1,102,103,3,0x233a42)
	box(x+89,72,13,16,0x7ca09e)
	box(x+89,73,13,3,0xb2b589)
	box(x+80,72,8,31,0x203b43)
	box(x+81,74,5,22,0x48737e)
	box(x+102,95,2,4,0xffd88e)
	box(x+1,95,2,3,0xda724d)
	box(x+26,90,43,11,0xffe4af)
	words(x+26,98,43,"솔내마을",11,0x274451)
	for wheel in [15,87]:
		oval(x+wheel,104,6,6,0x16272f)
		oval(x+wheel,104,3,3,0x8e9a8e)
		box(x+wheel+1.5*sin(t*54),104+1.5*cos(t*54),1,1,0xffe6bb)
	box(0,114,320,20,0x516547)
	for i in 90:
		var u:=fposmod(i*109+338-t*106,338)
		var y:=116+(i*i*37+i*127)%17
		oval(u,y,5,4,[0x688143,0x92a24d,0x385944][i%3])
		box(u+1,y-2,2,2,0xffc165)
	for trunk in [64,336]:
		_pine(roundi(trunk-t*103),132,37+trunk%5)

func _home() -> void:
	_hills()
	box(0,77,320,57,0xb5bd69)
	for i in 29: box(i*47%319,77+i*17%26,8+i%12,2,0xe6d078,.46)
	# Two small, neatly tilled beds and the fenced yard.
	for x in [8,211]:
		box(x,88,102,28,0x799a57)
		box(x+1,89,100,25,0x926346)
		for j in 4:
			box(x+1,90+6*j,100,2,0xbc8452)
			for k in 9:
				var left:int = x+6+k*11
				var y := 89+6*j
				box(left,y,4,2,0x3b663f)
				box(left-1,y-1,3,2,0x72a14a)
				box(left+2,y-2,3,2,0xc7ce5c)
	for x in [0,197]:
		box(x,78,120,3,0xd19b5c)
		box(x,81,120,1,0x865d44)
		for j in range(0,122,15):
			box(x+j,74,4,13,0xb3764b)
			box(x+j,74,2,13,0xffd591)
	for j in [226,235,247,279,294,306,318]:_pine(j,83-j%3,21+j*3%22)
	for j in range(184,240,3):
		var y := 34+5*sin(t*6+j*.05)
		box(j,y,6,2,0xffedc7,.75)
	# Small family home, smoke from the kitchen over tiled eaves.
	box(189,33,8,24,0x6a5342)
	box(188,32,10,3,0x503939)
	box(117,50,100,33,0xf2c386)
	box(183,52,34,30,0xc58c58)
	box(120,57,61,26,0xebac6c)
	for j in [117,144,179,214]:
		box(j,55,4,28,0x794e3a)
		box(j,56,2,24,0xa56846)
	for j in [123,151,189]:
		var h := 21 if j==151 else 14
		box(j,61,18,h,0x734b3d)
		box(j+1,62,16,h-2,0xffe6a3)
		for i in [3,8,13]:box(j+i,62,1,h-1,0xab7046)
		box(j,68,18,1,0x936043)
	box(110,81,111,4,0x65503e)
	box(111,81,106,1,0xeab16b)
	for k in 3: box(146-k*3,85+k*3,28+6*k,3,0xbb905f if k%2==0 else 0xd0b075)
	for j in 19:
		var w := 33+int(j*1.55)
		var y := 37+j
		box(163-w,y,2*w,1,0x355358 if j<16 else 0x243e42)
		box(163-w,y,w,1,0x4e7070)
		for i in range(-6,7):
			var x := 163+roundi(i*(5+j*.2))
			box(x,y,1,1,0x739187)
	for j in range(96,231):
		var y:=55-roundi(4*pow((j-164.0)/68,4))
		box(j,y,1,3,0x172d38)
		box(j,y,1,1,0xa7a475 if j%4 else 0xedce83)
	box(128,35,70,3,0x405257)
	box(128,35,70,1,0xddbb76)
	# Warm spring blossom; repeated clusters split into highlights and shade.
	stroke(14,113,36,29,8,0x5f4032)
	stroke(24,53,58,16,5,0x5a3c32)
	stroke(14,106,34,30,2,0x946143)
	stroke(18,79,8,36,4,0x5c3a32)
	stroke(45,32,106,20,3,0x694039)
	for i in 34:
		var x := (i*43)%121-16
		var y := (i*77)%42-x/4
		var w := 10+i*7%11
		oval(x,y,w,9,0xbb7170)
		oval(x-2,y-4,w,8,0xef9990)
		oval(x+4,y-8,w-4,6,0xffc5a0)
		for k in 4: box(x-8+4*k,y+i*7%10-12,3,2,0xffe5bd)
	# On the porch, the same worker in a plain shirt with the same old phone.
	box(0,116,320,18,0x9a5c3c)
	box(0,116,320,2,0xffcd83)
	box(0,122,320,2,0x603d32)
	box(0,131,320,1,0x63362c)
	for k in 27:box(k*79%315,118+k*11%15,11,1,0xae764b)
	oval(84,118,44,7,0x623c34)
	var bob := roundi(sin(t*12))
	oval(78,100,22,23,0x2f6258)
	box(58,99,42,18,0x31564e)
	box(59,96,4,17,0x54875d)
	box(72,82,14,8,0xb27058)
	oval(79,66+bob,20,20,0x352333)
	oval(91,69+bob,9,13,0xf6b87a)
	box(89,70+bob,13,4,0xf3bc81)
	box(95,67+bob,2,2,0x613438)
	box(95,74+bob,4,1,0x9b5243)
	oval(76,56+bob,20,11,0x362835)
	oval(89,55+bob,13,8,0x352333)
	box(68,49+bob,16,2,0x755049)
	box(60,53+bob,9,2,0x64453e)
	box(79,88,10,9,0xffd99a)
	box(90,99,4,11,0x749360)
	stroke(85,68+bob,91,88+bob,6,0x1e2931)
	stroke(90,71+bob,94,85+bob,1,0x89adb2)
	oval(91,81+bob,6,5,0xffb47e)
	stroke(93,85+bob,103,99,6,0xea9f66)
	stroke(76,96,94,109,10,0x427c64)
	stroke(94,110,102,100,10,0x508961)
	stroke(94,97,104,92,3,0xecdfa2)
	# A fresh shoot in the old mug.
	oval(201,125,17,3,0x613a2d)
	box(194,107,17,18,0xe58f41)
	box(195,108,10,16,0xffb741)
	box(194,107,17,2,0xffed92)
	box(210,111,7,10,0xf0a740)
	box(211,113,4,6,0x927442)
	stroke(203,107,203,96,1,0x456a36)
	oval(198,96,5,2,0x5a8b40)
	oval(208,94,5,3,0x628e37)
	box(203,94,2,4,0x68832d)
	box(206,92,7,1,0xbcd363)
	for i in 23:
		var x := fposmod(i*37+t*(28+i%4)+sin(t*9+i)*3,316)
		var y := fposmod(i*89+t*(35+i%10),131)
		box(x,y,2+i%2,1,0xffceb1)
		box(x+1,y+1,1,1,0xfff3da)
