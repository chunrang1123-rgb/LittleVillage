extends RefCounted
## Frame order for each animal: watching, walking, sniffing, sleeping.
const BOXES:=[[76,59,303,331],[478,67,357,313],[935,120,339,258],[1385,166,331,218],[63,508,325,324],[475,520,363,301],[928,528,355,293],[1396,617,325,201]]
const SHEET=preload("res://assets/minhwa/companions.webp")

static func pic(c:CanvasItem,kind:String,pose:int,r:Rect2,face:=1)->void:
	var sheet:=SHEET as Texture2D
	var i:=pose+int(kind=="cat")*4
	var box:=Rect2((i%4)*sheet.get_width()/4.0,floori(i/4.0)*sheet.get_height()/2.0,sheet.get_width()/4.0,sheet.get_height()/2.0)
	if i<BOXES.size():
		var v:Array=BOXES[i]
		box=Rect2(v[0],v[1],v[2],v[3])
	var sz:=box.size*minf(r.size.x/box.size.x,r.size.y/box.size.y)
	var dest:=Rect2(Vector2(r.get_center().x-sz.x*0.5,r.end.y-sz.y),sz)
	if face<0:dest.size.x=-dest.size.x
	c.draw_texture_rect_region(sheet,dest,box)

static func draw(c:CanvasItem,p:Vector2,buddy)->void:
	if buddy.kind.is_empty():return
	var moving:bool=buddy.pose==1
	var lift:=absf(sin(buddy.phase))*2.9 if moving else 0.0
	var breath:=0.75*sin(buddy.phase) if not moving else 0.0
	var w:=39.0 if buddy.kind=="dog" else 34.0
	var h:=w*0.86+breath
	var shade:=PackedVector2Array()
	for i in 16:
		var t:=TAU*i/16.0
		shade.append(p+Vector2(cos(t)*w*0.34,sin(t)*3.0+1.0))
	c.draw_colored_polygon(shade,Color("15282156"))
	pic(c,buddy.kind,buddy.pose,Rect2(p.x-w*0.5,p.y-h-lift,w,h),buddy.face)
	if buddy.pose==3:
		var f:Font=c.get_theme_font("font") if c is Control else ThemeDB.fallback_font
		c.draw_string(f,p+Vector2(9,-h-1+2*breath),"z",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("f1f9fe"))
