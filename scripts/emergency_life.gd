extends RefCounted
## Each vignette is painted over its own furnishing, in the same depth pass.
const INK:=Color("29212b")
const P:={
	"#":INK,"h":Color("514047"),"s":Color("e29467"),"f":Color("ffca8a"),
	"a":Color("ffe0a7"),"r":Color("ef7252"),"x":Color("a84739"),
	"o":Color("ef7927"),"y":Color("ffc632"),"l":Color("fff58d"),
	"n":Color("203359"),"b":Color("34578c"),"d":Color("628abb"),
	"m":Color("a5bbc2"),"w":Color("fff9e6"),"k":Color("454659"),
	"g":Color("2c6164"),"t":Color("518888"),"u":Color("96bdb1")
}
const HELMET:=[
	".....######.....",
	"...##yyyyyo#....",
	"..#yyllyyoyy#...",
	".#oyllyyooy#y#..",
	".#oyyyyooy#ly#..",
	".#oooooooy#yy#..",
	"##xxx###########",
	"#yyyyyyyyyyyyyo#",
	"######ssfffff##.",
	".#kk#sf#aff#f#..",
	".#kh#fffaffff#..",
	"..###ssfffhs#...",
	"...###hssss#....",
]
const FIRE:=[
	"..#####.#####...",
	".#mwww###ykko#..",
	".#mmd#ooykkyo#..",
	".#kkk#kyykkyy#..",
	".#mmd#ollkklly#.",
	".#mmd#kkkkkkkk#.",
	".#mmd#yyyyyyyy#.",
	".#mwd#llllllll#.",
	"..###kkkkkkkkk#.",
	"....###########.",
	"....#kkk##kkk#..",
	"...#yyyy##yyyy#.",
	"...#llll##llll#.",
	"...#kkk####kkk#.",
	"..#kkkkk##kkkkk#",
	"..##############"
]
const POLICE:=[
	"....#########...",
	"..##bbbbbyybn#..",
	".#nbddbb#ly#bn#.",
	".#nbbbbbnyybn#.",
	"..#nnnyyyyyyyy#.",
	"..##############",
	".#hh##sssffff#..",
	".#hh#sffaafff#..",
	"##hh#sf#aff#f#..",
	"#hh#ssffaffff#..",
	".###hrfffsff#...",
	"...##ssfffss#...",
	"..#no##ssss#n#..",
	"..#ybb#w#ww#y#..",
	".#bbbbbwnwdbbn#.",
	".#dbbnbb#bbybn#.",
	".#bbbnnb#bbnbn#.",
	".#nbbnnb#bbbn#..",
	"..#nn#nn#nnnn#..",
	"..#fs###y#####..",
	"...###nnnnnn#...",
	"....#nbb##nbb#..",
	"....#nbb##nbb#..",
	"...#nnbb##nbb#..",
	"...#nnb##.####..",
	"...#hkkk##hkkk#.",
	"...############."
]
const UNCLE:=[
	".....#######....",
	"...##hhhkhhh#...",
	"..#hhkhhhhhkh#..",
	".#hh##ssss##hh#.",
	".#h#sffffafs#h#.",
	".#m#hhffahhfs##.",
	".#hsffffffffsh#.",
	".#f#h#ffh#ffsf#.",
	".#rrrffssrrrfs#.",
	"..#fffsxssffs#..",
	"..#shh####hhs#..",
	"...#shfssfhs#...",
	"...##ssssss##...",
	"..#tt#ssss#tt#..",
	".#tuut#ww#tuut#.",
	".#tgttgwggtttg#.",
	".#ggttgwgtggtg#.",
	".#tgutgwgttttg#.",
	".#gtttgwgt#ggg#.",
	"..#ss#gwg#fss#..",
]
const LEGS:=[
	"..############..",
	"#kmkkh#kmkkkh#..",
	"#kkk#h#kkk#hh#..",
	"#kkk###kkk###...",
	"#hhh##hhhk#.....",
	"#####hhhhh#.....",
	"#hhkh#hhhhh#....",
	"############...."
]

static func _sprite(c,x:int,y:int,art:Array)->void:
	for row in art.size():
		var line:String=art[row]
		var col:=0
		while col<line.length():
			var key:=line[col]
			var start:=col
			col+=1
			while col<line.length() and line[col]==key:col+=1
			if key!=".":c.draw_rect(Rect2(x+2*start,y+2*row,2*(col-start),2),P[key])

static func _shadow(c,p:Vector2,w:int,h:int)->void:
	c.draw_set_transform(p,0,Vector2(w*.5,h*.5))
	c.draw_circle(Vector2.ZERO,1,Color("2415284a"))
	c.draw_set_transform(Vector2.ZERO)

static func _fire(c,t:float)->void:
	var lift:=roundi((1.0+sin(t*2.4))*3)
	var nozzle:=Vector2(525,229-lift)
	# The length uncoils from the equipment rack and loops back to the coupling.
	var hose:=PackedVector2Array([Vector2(542,221),Vector2(545,237),Vector2(543,244),Vector2(539,248),Vector2(527,248),Vector2(521,243),nozzle-Vector2(6,-4)])
	c.draw_polyline(hose,INK,6)
	c.draw_polyline(hose,Color("e6b77b"),3)
	_shadow(c,Vector2(504,248),32,7)
	_sprite(c,487,216,FIRE)
	var head:=Vector2(489+floori(lift/2.0),192+floori(lift/3.0))
	_sprite(c,head.x,head.y,HELMET)
	c.draw_rect(Rect2(head+Vector2(9,4),Vector2(7,1)),P["w"])
	c.draw_rect(Rect2(head+Vector2(2,14),Vector2(28,1)),P["l"])
	c.draw_rect(Rect2(head+Vector2(10,16),Vector2(16,1)),P["s"])
	c.draw_rect(Rect2(head+Vector2(16,18),Vector2(1,1)),P["w"])
	c.draw_rect(Rect2(head+Vector2(22,18),Vector2(1,1)),P["w"])
	c.draw_rect(Rect2(490,226,1,8),P["w"])
	c.draw_rect(Rect2(492,226,4,2),P["k"])
	var arm:=Vector2(505,232)
	c.draw_line(arm,nozzle,INK,11)
	c.draw_line(arm,nozzle,P["k"],7)
	c.draw_rect(Rect2(nozzle.x-14,nozzle.y-1,4,8),P["l"])
	c.draw_rect(Rect2(nozzle.x-9,nozzle.y-4,14,10),INK)
	c.draw_rect(Rect2(nozzle.x-6,nozzle.y-2,11,4),P["m"])
	c.draw_rect(Rect2(nozzle.x+2,nozzle.y-5,5,11),INK)
	c.draw_rect(Rect2(nozzle.x+3,nozzle.y-3,3,6),P["d"])
	c.draw_rect(Rect2(nozzle.x-12,nozzle.y-4,5,9),P["h"])
	c.draw_rect(Rect2(nozzle.x-6,nozzle.y-2,6,1),P["w"])
	c.draw_rect(Rect2(nozzle.x+3,nozzle.y-3,3,1),P["w"])
	c.draw_rect(Rect2(nozzle.x-11,nozzle.y-3,3,1),P["m"])

static func _police(c,t:float)->void:
	# A tired adult sits on the middle seat. The officer brings a paper cup.
	var lean:=roundi(sin(1.8*t)*2.5)
	var nod:=roundi(1.5+sin(3.6*t)*1.5)
	_shadow(c,Vector2(414,271),25,6)
	_sprite(c,399,255,LEGS)
	_sprite(c,399+lean,217+nod,UNCLE)
	_shadow(c,Vector2(376,273),28,7)
	_sprite(c,360,219,POLICE)
	c.draw_rect(Rect2(379,222,1,5),P["l"])
	c.draw_rect(Rect2(366,227,16,1),P["d"])
	c.draw_rect(Rect2(372,231,14,1),P["s"])
	c.draw_rect(Rect2(374,235,1,1),P["w"])
	c.draw_rect(Rect2(382,235,1,1),P["w"])
	c.draw_rect(Rect2(367,247,5,1),P["l"])
	c.draw_rect(Rect2(369,251,3,1),P["m"])
	c.draw_rect(Rect2(369,252,4,1),P["y"])
	c.draw_rect(Rect2(405+lean,235+nod,4,1),P["x"])
	c.draw_rect(Rect2(418+lean,235+nod,4,1),P["x"])
	c.draw_rect(Rect2(409+lean,221+nod,5,1),P["k"])
	var cup:=Vector2(397+roundi(cos(1.8*t)*2),249+nod)
	c.draw_line(Vector2(384,255),cup,INK,10)
	c.draw_line(Vector2(384,255),cup,P["b"],6)
	c.draw_rect(Rect2(cup.x-4,cup.y-8,10,13),INK)
	c.draw_rect(Rect2(cup.x-3,cup.y-7,8,10),P["w"])
	c.draw_rect(Rect2(cup.x-2,cup.y-6,6,2),P["d"])
	c.draw_rect(Rect2(cup.x-5,cup.y,7,5),P["f"])

static func draw(c,site:int,_foot:Vector2)->void:
	if site==3:
		_fire(c,c.room_time)
	elif site==4:
		_police(c,c.room_time)
