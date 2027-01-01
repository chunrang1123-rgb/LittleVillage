extends RefCounted
## The keepsakes use small two-colour, square-pixel motifs.
const Dol=preload("res://scripts/doljabi.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const ICONS:={
	"rice":["    aa   ","   aaaa  "," aaaaaaa ","aaaaaaaaa","bcccccccb"," bbbbbbb ","  bbbbb  ","   bbb   ","  ccccc  "],
	"thread":["   cc    ","  cbbc   "," bccabb  ","bcaaacbc ","cbaccaab "," aacccaab","baacccaab"," bccaabb ","   bbb  b"],
	"book":["  bbbbbbb"," bcccccab"," bcccccab"," bbaabcab"," abbbcabb"," aaaaaaab"," baaaaaab"," bbbbbbbb","         "],
	"bow":["     b  c","   bbc cc"," bba  c c","bba  c  b","c   c  ac","c  c  abb","c c  abb ","cc  bb   ","c   b    "]}
const COLORS:={
	"rice":["#fff4cf","#407582","#94c7cb"],"thread":["#ffb0a5","#a53549","#e76165"],
	"book":["#305848","#193c35","#f7d690"],"bow":["#d5934f","#824331","#35534f"]}

static func icon(view,item:String,x:int,y:int,size:int)->void:
	var pixels:Array=ICONS[item]
	for row in pixels.size():
		for col in pixels[row].length():
			var k:int="abc".find(pixels[row][col])
			if k<0:continue
			view.draw_rect(Rect2(x+col*size,y+row*size,size,size),Color(COLORS[item][k]))

static func box(n:int)->Rect2:
	return Rect2(29+(n%2)*295,110+floori(n/2.0)*94,287,85)

static func draw(view,i:int)->void:
	var kid:Dictionary=view.kin.children[i]
	view._text(kid.name+"의 돌상에 놓인 네 가지 물건",29,77,580,15,view.PINE,true)
	view._text("아이마다 한 번 정해요. 가족과 함께하는 일에 따라 재능을 발휘해요.",29,97,580,12,view.TEA,true)
	for n in 4:
		var item:String=Dol.ITEMS[n]
		var entry:Array=Dol.OPTIONS[item]
		var r:=box(n)
		var x:=int(r.position.x)
		var y:=int(r.position.y)
		var on:bool=view.cursor==n
		if on:view._rect(r.grow(3),Color("#dbad60"))
		view._rect(r,view.PINE if on else view.IVORY,view.MOSS if on else view.EARTH)
		view._rect(Rect2(x+10,y+12,56,60),Color("#ebd3a5"))
		icon(view,item,x+20,y+24,4)
		view._text("%d   %s  ·  %s"%[n+1,entry[0],entry[1]],x+78,y+24,199,14,view.GOLD if on else view.WINE)
		view._text(entry[2],x+78,y+46,199,12,view.IVORY if on else view.INK)
		view._text(entry[3],x+78,y+66,199,12,view.IVORY if on else view.INK)

static func celebration(view,item:String)->void:
	Art.sprite(view,"yeon_home",1,Rect2(286,101,68,70))
	view._heart(Vector2(312,77),2,view.BERRY)
	for x in [246,383]:
		view.draw_rect(Rect2(x,196,11,23),Color("#593825"))
	view._rect(Rect2(233,173,174,31),Color("#79402c"),Color("#452b20"))
	view._rect(Rect2(233,168,174,25),Color("#b46446"),Color("#693524"))
	view._rect(Rect2(295,133,50,53),Color("#f2d39c"),Color("#ffe6a2"))
	icon(view,item,302,142,4)
	for x in [254,367]:
		for n in 3:
			view.draw_rect(Rect2(x+n*2,173-n*7,20-n*2,6),Color(["#e6b05c","#fceccd","#f69988"][n]))
		view.draw_rect(Rect2(x-3,179,27,4),view.IVORY)
