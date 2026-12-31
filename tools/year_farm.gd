extends RefCounted
## Opening farm sequence, recorded at 15 fps. The four beds are already tilled
## on a new save. All tools, crops and proceeds come from the playable scene.
func _move(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _walk(r,dest:Vector2)->void:
	var last:=Vector2.ZERO
	for i in 60:
		var diff:Vector2=dest-r.world.player
		var dir:=Vector2(signf(diff.x) if absf(diff.x)>6 else 0,signf(diff.y) if absf(diff.y)>6 else 0)
		if dir==Vector2.ZERO:break
		if dir.x!=last.x:
			if last.x!=0:_move(KEY_D if last.x>0 else KEY_A,false)
			if dir.x!=0:_move(KEY_D if dir.x>0 else KEY_A,true)
		if dir.y!=last.y:
			if last.y!=0:_move(KEY_S if last.y>0 else KEY_W,false)
			if dir.y!=0:_move(KEY_S if dir.y>0 else KEY_W,true)
		last=dir
		await r.wait_frames(1)
	for k in [KEY_A,KEY_D,KEY_W,KEY_S]:_move(k,false)
	await r.wait_frames(2)
	r.verify(r.world.player.distance_to(dest)<13,"걸어서 이동 "+str(dest))

func _round(r,k:int,plots:Array)->void:
	await r.press(k,4)
	for n in plots:
		var p:Vector2=r.world.PLOTS[n]
		await _walk(r,p+Vector2(-11 if n%2==0 else 11,5))
		r.verify(r.world._target()==n,"텃밭 %d번"%n)
		await r.press(KEY_R,9)

func _sell(r,text:String)->void:
	for button in r.world.book.find_children("*","Button",true,false):
		if button.text==text and button.is_visible_in_tree():
			button.grab_focus()
			await r.wait_frames(3)
			await r.press(KEY_ENTER,3)
			return
	r.verify(false,"판매대 "+text)

func play(r)->void:
	var farm=r.farm
	var world=r.world
	var starting_coins:int=farm.coins
	await r.wait_frames(7)
	for i in 3:await r.press(KEY_EQUAL,4)
	await r.press(KEY_U,11)
	await _round(r,KEY_2,[0,2,3,1])
	r.verify(farm.seeds==0,"당근 네 포기 파종")
	await _round(r,KEY_3,[1,3,2,0])
	for i in 4:r.verify(farm.crop_care.plots[i].last==1,"물 주기")
	await _walk(r,Vector2(372,269))
	r.next_day()
	await r.wait_frames(11)
	r.verify(farm.weather_name()=="Rain" and farm.crop_care.plots[0].last==2,"봄비로 물을 먹은 텃밭")
	await _walk(r,Vector2(372,380))
	await _walk(r,Vector2(405,470))
	await r.press(KEY_8,5)
	await r.press(KEY_R,13)
	r.verify(farm.tree_states[0]==farm.TreeState.GROWING,"묘목 심기")
	await _walk(r,Vector2(372,379))
	await _walk(r,Vector2(372,264))
	r.next_day()
	await r.wait_frames(7)
	await _round(r,KEY_3,[2,0,1,3])
	for i in 4:r.verify(farm.crop_care.plots[i].count==3,"사흘 돌본 당근")
	r.next_day()
	await r.wait_frames(7)
	await r.press(KEY_U,15)
	r.next_day()
	await r.wait_frames(7)
	await _round(r,KEY_4,[3,1,0,2])
	r.verify(farm.carrots>=4,"수확한 당근 "+str(farm.carrots))
	await _walk(r,Vector2(372,309))
	await _walk(r,Vector2(372,384))
	await _walk(r,Vector2(407,469))
	if farm.harvest_ready(8):
		await r.press(KEY_7,5)
		await r.press(KEY_R,13)
		r.verify(farm.item_count("wood")>0,"목재 수확")
	await _walk(r,Vector2(655,486))
	await r.press(KEY_E,20)
	await _sell(r,"전량 판매 (다시 확인)")
	await r.wait_frames(14)
	await _sell(r,"정말 모두 판매")
	await r.wait_frames(25)
	r.verify(farm.coins>starting_coins and farm.carrots==0,"농산물 판매 +%d원"%(farm.coins-starting_coins))
	await r.press(KEY_ESCAPE,5)
	for i in 3:await r.press(KEY_MINUS,4)
	await r.press(KEY_1,4)
	r.verify(not world._modal_open() and farm.day==5,"농장으로 복귀")
