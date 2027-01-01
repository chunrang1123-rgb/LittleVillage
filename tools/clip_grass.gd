extends "res://tools/record_year.gd"
## Travel and days shortened. Take a real walk and swing the sickle at each patch.
var grass
func visit(day:int,region:String,i:int,bearing:int,zoom:float=1.0)->void:
	date(day,500 if day<56 else 915)
	verify(area.open_region(farm,region),"마실 "+region)
	area.lens=zoom
	var row:Array=grass.STANDS[region][i]
	var pos:=Vector2(row[0],row[1])
	place(pos+Vector2(7,75) if day==17 else pos-Vector2(108*bearing,-5))
	await wait_frames(8)
	var k:=KEY_UP if day==17 else KEY_RIGHT if bearing>0 else KEY_LEFT
	key(k,true)
	for step in 43:
		if area.avatar.distance_to(pos)<23:break
		await process_frame
	key(k,false)
	await wait_frames(14)
	verify(grass.nearest(area)==i,"걸어가서 풀 고르기  "+str(area.avatar))
	var item:String="feed" if row[2]==0 else "compost"
	var count:int=farm.item_count(item)
	if day==15:
		await press(KEY_Y,27)
		verify(farm.item_count(item)==count and grass.left(area,i)==2,"밑동이 남아 있어요")
		await press(KEY_ESCAPE,3)
		return
	await press(KEY_Y,27)
	verify(farm.item_count(item)==count+1 and grass.left(area,i)==grass.REGROW[row[2]],"낫으로 한 줌  "+item)
	await press(KEY_ESCAPE,3)

func run()->void:
	seed(3810)
	setup()
	farm.start_farm()
	farm.companion.adopt("cat")
	world._refresh_land()
	grass=farm.wildgrass
	await visit(14,"meadow",1,1)
	await visit(15,"meadow",1,-1)
	await visit(17,"meadow",1,1)
	await visit(34,"village",10,-1,1.15)
	await visit(62,"range",3,1,1.09)
	await visit(74,"westfield",6,-1,1.10)
	var g:=Farm.new()
	verify(g.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and g.wildgrass.snapshot()==grass.snapshot(),"풀베기 기록 복원")
	await finish()
