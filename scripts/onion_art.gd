extends RefCounted
## Copper onions on a 24-pixel grid. Draw each stage directly, without reusing
## the crop atlas's final two frames (shared germination and sprout sprites).
const LEAF:=Color("276049")
const SHOOT:=Color("78ab53")
const SUN:=Color("bfda68")
const HUSK:=Color("86422e")

static func _block(c:CanvasItem,b:Rect2,x:int,y:int,w:int,h:int,col:Color)->void:
	var scale:=b.size/24.0
	var pos:=(b.position+Vector2(x,y)*scale).round()
	var end:=(b.position+Vector2(x+w,y+h)*scale).round()
	c.draw_rect(Rect2(pos,(end-pos).max(Vector2.ONE)),col)

static func _leaves(c:CanvasItem,b:Rect2,stage:int)->void:
	var tip:=(6 if stage==0 else 1)
	var base:=(20 if stage<2 else 13)
	_block(c,b,10,tip,3,base-tip,LEAF)
	_block(c,b,10,tip,1,base-tip-3,SUN)
	for i in (4 if stage==0 else 7):
		var y:=base-i-4
		_block(c,b,9-i,y,3,4,LEAF)
		_block(c,b,9-i,y,2,2,SHOOT)
		_block(c,b,12+i,y-2,3,5,LEAF)
		_block(c,b,12+i,y-2,1,3,SUN)
	if stage==1:
		_block(c,b,14,3,2,11,LEAF)
		_block(c,b,7,6,2,10,SHOOT)
		_block(c,b,9,16,5,4,Color("d4d775"))

static func _bulb(c:CanvasItem,b:Rect2,buried:bool)->void:
	# An uneven outline, dry neck, papery layers and a little reflected light.
	var widths:=[2,3,5,7,8,9,9,9,8,7,5,3]
	for i in (9 if buried else widths.size()):
		var w:int=widths[i]
		var y:=10+i
		_block(c,b,12-w,y,w*2,1,HUSK)
		if i==0 or i==11:continue
		_block(c,b,13-w,y,w*2-2,1,Color("c66b32"))
		_block(c,b,13-w,y,w+1,1,Color("efab48") if i<9 else Color("d98a39"))
		if i>=2 and i<=8:
			_block(c,b,16-w,y,2,1,Color("ffdd85"))
			_block(c,b,13+int(w/4.0),y,1,1,Color("f2a344"))
	_block(c,b,7,14,3,2,Color("fff0b6"))
	if buried:
		_block(c,b,2,19,20,2,Color("674032"))
		_block(c,b,5,19,5,1,Color("ad7140"))
		_block(c,b,15,19,4,1,Color("966239"))
	else:
		_block(c,b,9,22,2,1,HUSK)
		_block(c,b,12,22,1,2,HUSK)
		_block(c,b,14,22,2,1,HUSK)

static func field(c:CanvasItem,p:Vector2,stage:int)->void:
	var side:float=[14,19,32][stage]
	var b:=Rect2(p+Vector2(-side*0.5,9-side),Vector2.ONE*side)
	_block(c,b,3,19,18,3,Color("5f3e31"))
	_leaves(c,b,stage)
	if stage==2:_bulb(c,b,true)

static func icon(c:CanvasItem,id:String,b:Rect2)->void:
	if id=="onion_seed":
		_block(c,b,2,0,20,24,Color("865936"))
		_block(c,b,3,1,18,22,Color("fff0be"))
		_block(c,b,3,2,18,4,LEAF)
		_block(c,b,4,3,8,1,SUN)
		_block(c,b,3,21,18,2,SHOOT)
		b=Rect2(b.position+b.size*Vector2(0.20,0.25),b.size*0.60)
	_leaves(c,b,2)
	_bulb(c,b,false)
