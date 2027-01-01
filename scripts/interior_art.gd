extends RefCounted
## Cache individual textures on the panel. When the room viewer is freed
## nothing is retained on the shared script or in the simulation state.
const Shell=preload("res://scripts/interior_shell.gd")
const Furniture=preload("res://scripts/interior_furniture.gd")
const Interior=preload("res://scripts/interior.gd")

static func _bank(c:CanvasItem)->Dictionary:
	if not c.has_meta(&"solnae_rooms"):c.set_meta(&"solnae_rooms",{})
	return c.get_meta(&"solnae_rooms")

static func room(c:CanvasItem,box:Rect2,tier:int,room_id:int,season:int=0,minute:int=720)->Rect2:
	var ratio:=box.size/Vector2(360,216)
	var phase:=2 if minute>=1200 or minute<360 else (1 if minute>=1000 or minute<435 else 0)
	var bank:=_bank(c)
	var key:=Vector4i(tier,room_id,season,phase)
	if not bank.has(key):
		if bank.size()>130:bank.clear()
		bank[key]=ImageTexture.create_from_image(Shell.new().bake(tier,room_id,season,phase))
	c.draw_texture_rect(bank[key],box,false)
	return Rect2(box.position+Vector2(18,98)*ratio,Vector2(324,100)*ratio)

static func _sprite(c:CanvasItem,id:String,rotation:int,palette:int)->Texture2D:
	var bank:=_bank(c)
	var key:=id+str(rotation)+str(palette)
	if not bank.has(key):
		var size:=Interior.size_of(id,rotation)
		bank[key]=ImageTexture.create_from_image(Furniture.new().bake(id,size.x*36,size.y*25,rotation,palette))
	return bank[key]

static func item(c:CanvasItem,id:String,footprint:Rect2,rotation:int=0,palette:int=0,scale:float=1.0)->void:
	var tex:=_sprite(c,id,rotation,palette)
	var size:=tex.get_size()*scale
	var pos:=footprint.get_center()+Vector2(-size.x*.5,footprint.size.y*.5-size.y)
	c.draw_texture_rect(tex,Rect2(pos.round(),size),false)

static func icon(c:CanvasItem,id:String,box:Rect2,palette:int=0)->void:
	var tex:=_sprite(c,id,0,palette)
	var size:=tex.get_size()
	size*=minf(box.size.x/size.x,box.size.y/size.y)
	c.draw_texture_rect(tex,Rect2((box.get_center()-size*.5).round(),size.round()),false)
