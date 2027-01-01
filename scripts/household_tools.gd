extends RefCounted
## Small-scale room furniture, drawn around a bottom-centre footpoint.
## The cooking fires are in the yard. These stations are for making,
## serving and storing food.
const ART=preload("res://scripts/minhwa_art.gd")
enum {RICE=16,MILL,BATTER,CUPBOARD}
const INK:=Color("442c32")
const RED:=Color("9b422f")
const TOP:=Color("e3a05c")
const RIM:=Color("ffcf84")
const WHITE:=Color("fff6d2")

static func _r(c,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),col)

static func _oval(c,x:int,y:int,rx:int,ry:int,col:Color)->void:
	for i in range(-ry+1,ry):
		var half:=maxi(1,roundi(rx*sqrt(1.0-float(i*i)/float(ry*ry))))
		_r(c,x-half,y+i,half*2,1,col)

static func _tray(c)->void:
	# Low trestle, planed top and worn front edge.
	for x in [-34,26]:
		_r(c,x,-15,8,15,INK)
		_r(c,x+2,-11,4,9,RED)
		_r(c,x+2,-12,1,9,TOP)
	_r(c,-37,-19,74,10,INK)
	_r(c,-34,-17,68,6,RED)
	_r(c,-40,-35,80,21,INK)
	_r(c,-38,-33,76,16,TOP)
	_r(c,-38,-18,76,2,RIM)
	for x in [-29,-6,22]:
		_r(c,x,-21+x%5,9,1,Color("b97440"))

static func _rice(c)->void:
	_tray(c)
	# Traditional carved stamp and a tray of patterned rice cakes.
	_r(c,-33,-38,31,12,INK)
	_r(c,-32,-37,29,8,Color("a26436"))
	_r(c,-31,-37,27,1,RIM)
	for i in 3:
		var x:=-28+i*10
		_r(c,x-3,-34,7,3,INK)
		_r(c,x-1,-36,3,7,INK)
		_r(c,x,-34,1,3,RIM)
	_oval(c,17,-30,17,9,INK)
	_oval(c,17,-31,16,8,Color("9fc5a9"))
	_oval(c,17,-31,14,6,WHITE)
	for i in 5:
		var x:=9+i%3*8+int(i>=3)*4
		var y:=-34+int(i>=3)*6
		_oval(c,x,y,4,4,INK)
		_oval(c,x,y-1,4,3,[Color("ef9494"),Color("9cb555"),WHITE][i%3])
		_r(c,x-1,y-2,2,2,RED)
	_r(c,-29,-24,19,2,WHITE)
	_r(c,-24,-23,6,1,Color("f6ded3"))

static func _mill(c)->void:
	# Straw mat, two granite stones, central feed hole and upright handle.
	_oval(c,0,-10,40,11,INK)
	for i in range(5):
		_oval(c,0,-11,39-i*3,10-i,[Color("b98249"),Color("f4c574")][i%2])
	for i in 2:
		var y:=-10-i*14
		_oval(c,0,y,26,8,INK)
		_r(c,-26,y-12,52,12,INK)
		_r(c,-24,y-12,48,13,Color("756868"))
		_oval(c,0,y,24,6,Color("756868"))
		_oval(c,0,y-12,26,9,INK)
		_oval(c,0,y-12,24,7,Color("bfb8a8"))
		for j in 9:
			_r(c,-21+j*5,y-2+(j*7+i)%5,2,2,Color("9b9489") if j%3 else Color("544b51"))
	_oval(c,0,-36,6,3,INK)
	_oval(c,0,-34,3,1,RIM)
	_r(c,13,-59,7,25,INK)
	_r(c,14,-57,4,22,Color("9f5e31"))
	_r(c,14,-57,2,21,RIM)
	_r(c,12,-59,9,3,INK)
	_r(c,14,-59,5,2,TOP)

static func _batter(c)->void:
	_tray(c)
	_oval(c,-10,-30,20,11,INK)
	_oval(c,-10,-31,18,10,Color("789885"))
	_oval(c,-10,-37,21,9,INK)
	_oval(c,-10,-37,19,7,WHITE)
	_oval(c,-10,-36,17,5,Color("b28962"))
	for j in 15:
		_r(c,-9+j,-38-j,4,4,INK)
		_r(c,-8+j,-38-j,2,2,RIM)
	ART.sprite(c,"bapsang",11,Rect2(8,-51,31,30))

static func _cupboard(c)->void:
	for x in [-31,24]:
		_r(c,x,-10,7,9,INK)
		_r(c,x+1,-9,5,7,RED)
	_r(c,-35,-67,70,61,INK)
	_r(c,-33,-64,66,56,Color("80442f"))
	for y in [-65,-45,-25,-10]:
		_r(c,-38,y,76,5,INK)
		_r(c,-37,y+1,74,2,TOP)
	for y in [-51,-31]:
		for j in 3:
			var x:=-22+j*22
			for k in 1+posmod(y+j,3):
				var t:int=y-k*3
				_r(c,x-5,t,10,5,INK)
				_r(c,x-8,t-3,16,5,INK)
				_r(c,x-5,t,10,3,Color("afd4cf"))
				_r(c,x-7,t-2,14,3,WHITE)
	_r(c,-1,-20,2,11,INK)
	for x in [-7,5]:_r(c,x,-17,3,4,RIM)

static func draw(c,id:int,x:int,y:int,width:int)->void:
	var scale:=width/84.0
	c.draw_set_transform(Vector2(x,y),0,Vector2(scale,scale))
	_oval(c,0,-3,41,5,Color("51353050"))
	match id:
		RICE:_rice(c)
		MILL:_mill(c)
		BATTER:_batter(c)
		CUPBOARD:_cupboard(c)
	c.draw_set_transform(Vector2.ZERO)
