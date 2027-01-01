extends "res://tools/record_year.gd"
## --fixed-fps 15. Calendar cuts only, all paddy transactions use the live UI.
var plot

func visit(day:int,frames:=17)->void:
	date(day,541)
	await press(KEY_F6,frames)
	verify(world.paddy_view.visible,"논으로 가기")

func leave()->void:
	await press(KEY_ESCAPE,2)
	verify(not world.paddy_view.visible,"농장으로 복귀")

func work_rows()->void:
	await press(KEY_SPACE,13)
	verify(world.paddy_view.work,"고랑 따라 일하기")
	for k in [KEY_RIGHT,KEY_LEFT,KEY_RIGHT,KEY_LEFT]:await press(k,8)
	await wait_frames(17)
	verify(not world.paddy_view.work,"네 고랑 마침")

func gate(day:int,k:int,mode:int)->void:
	await visit(day,15)
	await press(k,24)
	verify(plot.gate==mode,"수문 조절")
	await leave()

func run()->void:
	seed(37006)
	setup()
	farm.start_farm()
	farm.companion.adopt("cat")
	world._refresh_land()
	plot=farm.paddy
	await visit(3,23)
	await press(KEY_H,40)
	await press(KEY_H,7)
	await press(KEY_SPACE,25)
	verify(plot.stage==plot.TRAY,"새벽쌀 못자리")
	await leave()
	await visit(13)
	await work_rows()
	verify(plot.stage==plot.PLANTED,"모내기")
	await leave()
	await gate(30,KEY_1,0)
	await gate(38,KEY_3,2)
	await gate(51,KEY_2,1)
	await gate(55,KEY_1,0)
	await visit(61,25)
	await work_rows()
	verify(plot.stage==plot.STUBBLE and plot.premium>0,"특등미 수확")
	await press(KEY_B,14)
	await press(KEY_ENTER,23)
	verify(plot.premium==plot.previous-1,"따뜻한 솥밥")
	await leave()
	verify(area.open_region(farm,"village"),"마을로")
	place(area.SHOPS[0][1])
	await wait_frames(12)
	await press(KEY_E,20)
	var due:int=plot.proceeds()
	var before:int=farm.coins
	await press(KEY_P,24)
	verify(due>0 and farm.coins==before+due and plot.proceeds()==0,"쌀 출하")
	await press(KEY_ESCAPE,3)
	await press(KEY_ESCAPE,3)
	await visit(85)
	await press(KEY_SPACE,26)
	verify(plot.stage==plot.MULCHED,"볏짚 갈아 넣기")
	await leave()
	await visit(113)
	await press(KEY_X,16)
	await press(KEY_ENTER,32)
	verify(plot.tier==2 and plot.fertile,"이듬해 논을 두 단으로 확장")
	var loaded:=Farm.new()
	verify(loaded.restore(farm.snapshot()) and loaded.paddy.snapshot()==plot.snapshot(),"논 기록 복구")
	await finish()
