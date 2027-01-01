extends SceneTree
## Exercise the same quote and commit flow for keyboard and pointer users.
const Board:=preload("res://scripts/improvement_view.gd")
const Game:=preload("res://scripts/game_state.gd")
class Host:
	extends Node
	var state:=Game.new()
var host:=Host.new()
var board:=Board.new()
var checks:=0
var failures:=0

func check(test:bool,label:String)->void:
	checks+=1
	if not test:
		failures+=1
		printerr("FAIL ",label)

func press(k:int,echo:=false)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=k
	event.echo=echo
	board.handle(event)

func _initialize()->void:run.call_deferred()

func run()->void:
	var f=host.state
	var service=f.improvements
	f.start_farm()
	f.companion.adopt("dog")
	root.add_child(host)
	host.add_child(board)
	board.setup(host)
	var original:Dictionary=f.snapshot()
	press(KEY_5)
	check(not board.visible and board.selected==0,"hidden inputs ignored")
	board.open_board()
	check(board.visible and not board.confirming and board.selected==0,"first opening")
	press(KEY_LEFT)
	check(board.selected==8,"wrap left")
	press(KEY_RIGHT)
	press(KEY_UP)
	check(board.selected==6,"three column grid up")
	press(KEY_DOWN)
	check(board.selected==0,"three column grid down")
	for i in 9:
		var key:int=board._click(board._tile(i).get_center())
		check(key==KEY_1+i,"tile hotkey %d"%i)
		press(key)
		check(board.selected==i,"selected %d"%i)
		var row:Dictionary=service.row(f,service.IDS[i])
		if not row.reason.is_empty():
			press(KEY_ENTER)
			check(not board.confirming and board.notice==row.reason,"locked quote shows prerequisite")
	check(original==f.snapshot(),"browsing does not spend or train")
	press(KEY_ESCAPE)
	check(not board.visible,"escape closes")
	f.coins=900000
	f.day=1120
	f.home_level=3
	f.tool_grade=3
	for id in service.MATERIALS:f.add_item(id,200)
	board.open_board()
	var target:=""
	for i in 9:
		var id:String=service.IDS[i]
		var item:Dictionary=service.row(f,id)
		if item.maxed or not item.reason.is_empty():continue
		press(KEY_1+i)
		target=id
		break
	check(target!="","eligible late game item")
	if not target.is_empty():
		var row:Dictionary=service.row(f,target)
		var before:Dictionary=f.snapshot()
		var selection:int=board.selected
		press(board._click(board.ACCEPT.get_center()))
		check(board.confirming and before==f.snapshot(),"only a quote")
		press(KEY_ENTER,true)
		press(KEY_RIGHT)
		check(board.confirming and board.selected==selection and before==f.snapshot(),"echo and changes blocked")
		press(board._click(board.CANCEL.get_center()))
		check(board.visible and not board.confirming and before==f.snapshot(),"cancel without payment")
		press(KEY_ENTER)
		press(KEY_F12)
		check(not board.visible and not board.confirming and before==f.snapshot(),"close cancels order")
		board.open_board()
		press(KEY_1+selection)
		press(KEY_ENTER)
		f.coins-=1
		before=f.snapshot()
		press(KEY_ENTER)
		check(not board.confirming and f.snapshot()==before and board.notice!="","stale quote rejected")
		var cash:int=f.coins
		var materials:={}
		for id in row.needs:materials[id]=f.item_count(id)
		press(KEY_ENTER)
		press(KEY_KP_ENTER)
		check(not board.confirming and board.visible and board.notice!="","receipt")
		check(f.coins==cash-row.price and service.row(f,target).level==row.level+1,"one upgrade")
		for id in row.needs:
			check(f.item_count(id)==materials[id]-row.needs[id],"quoted material "+id)
		before=f.snapshot()
		press(KEY_ENTER,true)
		check(f.snapshot()==before,"held Enter never repeats purchase")
	check(board._won(1234567)=="1,234,567원","won grouping")
	host.queue_free()
	await process_frame
	await farm_controls()
	print("IMPROVEMENT BOARD ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func tap(k:int)->void:
	var event:=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	for down in [true,false]:
		event.pressed=down
		root.push_input(event,true)

func farm_controls()->void:
	var world=load("res://scenes/main.tscn").instantiate()
	var prefix:="user://improve_%d_"%OS.get_process_id()
	world.options_path=prefix+"prefs.cfg"
	world.manual_path=prefix+"manual.json"
	world.night_path=prefix+"night.json"
	root.add_child(world)
	world.set_physics_process(false)
	world._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_1)
	tap(KEY_ENTER)
	var f=world.state
	var panel=world.improvement_view
	check(f.frontier and not world._modal_open(),"first morning")
	var offer:Dictionary=f.improvements.row(f,"canteen")
	f.coins=offer.price
	for id in offer.needs:f.add_item(id,offer.needs[id])
	var before:Dictionary=f.snapshot()
	tap(KEY_F12)
	check(panel.visible and world._modal_open(),"F12 opens the board on farm")
	tap(KEY_6)
	tap(KEY_F4)
	tap(KEY_F1)
	tap(KEY_ENTER)
	check(panel.confirming and panel.selected==5 and not world.household_view.visible and not world.guide_panel.visible and f.snapshot()==before,"no underlying input while ordering")
	tap(KEY_ENTER)
	check(f.improvements.level("canteen")==1 and f.coins==0,"first item bought for exact price")
	tap(KEY_ESCAPE)
	check(not panel.visible and not world._modal_open(),"Esc leaves the board")
	tap(KEY_F1)
	tap(KEY_F12)
	check(world.guide_panel.visible and not panel.visible,"cannot overlay guide")
	tap(KEY_ESCAPE)
	world.queue_free()
	await process_frame
