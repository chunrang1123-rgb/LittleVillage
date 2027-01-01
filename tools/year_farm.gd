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
	r.verify(r.world.player.distance_to(dest)<13,"걸어서 이동 "+str(dest)+" 도착 "+str(r.world.player))

func _round(r,k:int,plots:Array)->void:
	await r.press(k,4)
	for n in plots:
		var p:Vector2=r.world.PLOTS[n]
		await _walk(r,p+Vector2(-11 if n%2==0 else 11,5))
		r.verify(r.world._target()==n,"텃밭 %d번"%n)
		await r.press(KEY_R,9)

func caption(r,title:String)->void:
	if r.has_method("spring_mark"):r.spring_mark(title)

func arrival(r)->void:
	r.verify(r.world.title_screen.visible and not r.farm.frontier,"제목 화면에서 새 게임")
	await r.wait_frames(37)
	# Separate takes of the improvements tour should start with the same
	# weather-independent scenery, market and farm events.
	if "--improvements" in OS.get_cmdline_user_args():seed(48001)
	await r.press(KEY_ENTER,31)
	r.verify(r.world.guardians_view.choosing_friend,"강아지 또는 고양이 선택")
	await r.press(KEY_2,23)
	await r.press(KEY_1,19)
	if "--improvements" in OS.get_cmdline_user_args():seed(48002)
	await r.press(KEY_ENTER,32)
	r.verify(not r.world._modal_open() and r.farm.frontier and not r.farm.buildings.legacy and r.farm.companion.kind=="dog" and r.farm.guardians.starter=="","강아지와 첫날")
	r.verify(r.farm.housing_count("coop")==1 and r.farm.fields.trees.size()==2 and r.farm.fields.beds.is_empty(),"첫날 농장")
	r.verify(r.world._target_at(r.world.SEEDS)!=4 and r.world._target_at(r.world.SELL)!=5,"마당에 상점 없음")

func invitation(r)->void:
	r.verify(r.farm.day==113 and r.farm.guardians.starter=="","사방신을 선택하기 전")
	await r.press(KEY_P,46)
	r.verify(r.world.guardians_view.initial and r.world.guardians_view.visible,"두 번째 봄의 초대")
	await r.press(KEY_4,32)
	await r.press(KEY_ENTER,26)
	await r.press(KEY_U,34)
	r.verify(r.farm.guardians.starter=="hyeonmu" and r.farm.companion.kind=="dog","아기 현무와 강아지")

func market(r)->void:
	var a=r.area
	var f=r.farm
	var before:int=f.coins
	a.open_region(f,"village")
	a.lens=1.07
	r.place(a.SHOPS[0][1]+Vector2(0,70))
	await r.wait_frames(14)
	await r.walk(KEY_UP,11)
	await r.wait_frames(7)
	await r.press(KEY_E,20)
	r.verify(a.trade.active(a),"동네 마트")
	if a.trade.active(a):
		await r.press(KEY_TAB,18)
		var idx:int=a.trade.stock(a).find("carrot")
		r.verify(idx>=0,"당근 판매 목록")
		for i in idx:await r.press(KEY_DOWN,3)
		await r.press(KEY_END,13)
		await r.press(KEY_ENTER,12)
		await r.press(KEY_ENTER,27)
		r.verify(f.coins>before and f.carrots==0,"마을에서 수확물 판매")
		await r.press(KEY_TAB,13)
		await r.press(KEY_RIGHT,8)
		await r.press(KEY_ENTER,11)
		await r.press(KEY_ENTER,19)
		r.verify(f.seeds==2,"당근 씨앗 두 봉지 구입")
		await r.press(KEY_ESCAPE,7)
	a.close_region()

# The henhouse now sits beyond the vegetable beds. Use the open strip
# south of the plots and walk through the centre of the run's front rails.
func to_yard_coop(r)->void:
	var door:Vector2=r.world._ranch_entrance("coop")
	await _walk(r,Vector2(r.world.SLEEP.x,334))
	await _walk(r,Vector2(157,333))
	await _walk(r,Vector2(door.x,334))
	await _walk(r,door)

func water(r)->void:
	if r.world.player.x<335:
		await _walk(r,Vector2(r.world._ranch_entrance("coop").x,334))
		await _walk(r,Vector2(58,338))
		await _walk(r,Vector2(180,330))
		await _walk(r,Vector2(180,260))
	else:
		await _walk(r,Vector2(339,229))
		await _walk(r,Vector2(264,229))
	await _walk(r,Vector2(233,260))
	await r.press(KEY_E,17)
	r.verify(r.farm.fields.water==r.farm.can_capacity(),"우물에서 물 뜨기")
	await _walk(r,Vector2(261,251))
	await _walk(r,Vector2(348,227))
	await _walk(r,r.world.START_POSITION)

func play(r)->void:
	var farm=r.farm
	var w=r.world
	caption(r,"첫해 생활 수첩  ·  네 갈래 진로")
	for i in 3:await r.press(KEY_EQUAL,5)
	await r.wait_frames(30)
	await r.press(KEY_F1,54)
	r.verify(w.guide_panel.visible,"생활 수첩")
	await r.press(KEY_3,32)
	await r.press(KEY_2,16)
	await r.press(KEY_RIGHT,27)
	await r.press(KEY_ENTER,18)
	r.verify(w.pin_name=="닭장","닭장 길 안내")
	caption(r,"마당의 닭 한 마리  ·  아침 사료 주기")
	await to_yard_coop(r)
	await r.press(KEY_E,29)
	r.verify(w.ranch_view.visible,"마당 닭장")
	await r.press(KEY_ENTER,29)
	r.verify(farm.item_count("feed")==2 and farm.career.xp("ranch")>0,"닭에게 먹이 주기")
	await r.press(KEY_ESCAPE,14)
	caption(r,"우물에서 물을 떠 당근 네 포기 심기")
	await water(r)
	await _round(r,KEY_2,[0,2,3,1])
	r.verify(farm.seeds==0,"당근 네 포기 파종")
	await _round(r,KEY_3,[1,3,2,0])
	for i in 4:r.verify(farm.crop_care.plots[i].last==1,"첫 물 주기")
	await _walk(r,w.START_POSITION)
	r.next_day()
	caption(r,"봄비 내리는 날  ·  대문 밖 나무밭")
	await r.wait_frames(20)
	r.verify(farm.weather_name()=="Rain" and farm.crop_care.plots[0].last==2,"봄비로 물을 먹은 텃밭")
	await _walk(r,w.Courtyard.GATE+Vector2(0,24))
	await _walk(r,Vector2(405,470))
	await r.press(KEY_8,5)
	await r.press(KEY_R,19)
	r.verify(farm.tree_states[0]==farm.TreeState.GROWING,"묘목 심기")
	await _walk(r,w.Courtyard.GATE+Vector2(0,24))
	await _walk(r,w.START_POSITION)
	r.next_day()
	caption(r,"셋째 날 아침  ·  다시 물 주기")
	await r.wait_frames(12)
	await water(r)
	await _round(r,KEY_3,[2,0,1,3])
	for i in 4:r.verify(farm.crop_care.plots[i].count==3,"사흘 돌본 당근")
	r.next_day()
	await r.wait_frames(14)
	r.next_day()
	caption(r,"첫 수확  ·  밭을 넓힐 수 있는 날")
	await r.wait_frames(18)
	await _round(r,KEY_4,[3,1,0,2])
	r.verify(farm.carrots>=4 and farm.fields.expanded,"수확한 당근 "+str(farm.carrots))
	await _walk(r,Vector2(372,309))
	await _walk(r,w.Courtyard.GATE+Vector2(0,24))
	await _walk(r,Vector2(407,469))
	if farm.harvest_ready(8):
		await r.press(KEY_7,5)
		await r.press(KEY_R,17)
		r.verify(farm.item_count("wood")>0,"목재 수확")
	await r.press(KEY_1,4)
	caption(r,"F3  ·  대문 서쪽 빈 땅에 밭 한 칸")
	await _walk(r,Vector2(245,425))
	await _walk(r,Vector2(148,478))
	await r.press(KEY_F3,27)
	await r.press(KEY_ENTER,25)
	r.verify(farm.fields.beds.size()==1,"첫 개간")
	for i in 3:await r.press(KEY_MINUS,4)
	caption(r,"동쪽 마을 마트  ·  당근 팔고 씨앗 사기")
	await market(r)
	r.verify(not w._modal_open() and farm.day==5,"농장으로 복귀")
