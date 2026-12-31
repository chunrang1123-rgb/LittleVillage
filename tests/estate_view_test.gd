extends SceneTree
const View=preload("res://scripts/estate_view.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var view:=View.new()
var checks:=0
var fails:=0
var closes:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL ",label)

func key(code:Key,echo:=false)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.echo=echo
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(box:Rect2,double:=false)->void:
	var e:=InputEventMouseButton.new()
	e.position=view.get_global_transform_with_canvas()*box.get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.double_click=double
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run()->void:
	var f:=Farm.new()
	f.coins=1200000
	root.add_child(view)
	view.closed.connect(func(): closes+=1)
	await process_frame
	view.open_view(f,6)
	check(not view.visible,"invalid visit rejected")
	var old:=f.snapshot()
	for i in 6:
		view.open_view(f,i)
		await process_frame
		check(view.visible and view.index==i and view.step==0,"open local property "+str(i))
		key(KEY_U)
		key(KEY_ENTER)
		check(not view.confirming and f.snapshot()==old,"apprentice cannot buy yet")
		key(KEY_SPACE)
		key(KEY_SPACE,true)
		click(View.ACTION,true)
		check(view.step==1 and f.snapshot()==old,"first task and key repeat never pay twice")
		key(KEY_ESCAPE)
		key(KEY_SPACE)
		check(not view.visible and view.step==0 and f.snapshot()==old,"leave partial work at no cost")
		view.open_view(f,i)
		click(View.ACTION)
		click(View.ACTION)
		check(view.step==0 and f.coop.rows(f)[i].shifts==1,"two tasks count as one shift")
		old=f.snapshot()
		key(KEY_SPACE)
		key(KEY_SPACE)
		check(old==f.snapshot(),"can't repeat shift today")
		click(View.CLOSE)
	check(closes==12,"close by mouse or keyboard")
	for _weekday in 6:
		f.sleep_until_morning()
		for i in 6: f.coop.act(f,i)
	f.sleep_until_morning()
	f.day=561
	for i in 6:
		view.open_view(f,i)
		key(KEY_SPACE)
		key(KEY_SPACE)
		check(f.coop.rows(f)[i].can_upgrade,"ready to buy")
		old=f.snapshot()
		key(KEY_U)
		key(KEY_U,true)
		key(KEY_SPACE)
		click(View.UPGRADE)
		check(view.confirming and f.snapshot()==old,"separate handoff confirmation")
		key(KEY_ESCAPE)
		check(view.visible and not view.confirming and f.snapshot()==old,"Esc cancels without leaving")
		click(View.UPGRADE)
		click(View.CANCEL)
		key(KEY_ENTER)
		check(view.visible and not view.confirming and f.snapshot()==old,"mouse cancel blocks Enter")
		click(View.UPGRADE)
		click(View.ACCEPT,true)
		check(view.confirming and f.snapshot()==old,"double click suppressed")
		if i%2: click(View.ACCEPT)
		else: key(KEY_ENTER)
		check(f.coop.stage(i)==1 and f.coins==old.coins-f.coop.SITES[i].price*[1,1,3,5,8,12][i],"purchase exactly once")
		view.close_view()
	view.open_view(f,5)
	old=f.snapshot()
	key(KEY_SPACE)
	check(view.step==1 and old==f.snapshot(),"harvest first action")
	key(KEY_SPACE)
	check(view.step==0 and f.item_count("potato")==1,"two gestures to collect crop")
	view.close_view()
	view.open_view(f,4)
	key(KEY_SPACE)
	check(view.shop_view.visible and view.shop_view.staffing,"staff screen before first sale")
	key(KEY_ENTER)
	key(KEY_TAB)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(view._row.processing and f.item_count("potato")==0 and not view.shop_view.visible,"list produce with staff")
	view.close_view()
	f.rest_outside()
	view.open_view(f,4)
	var coins:=f.coins
	var payout:int=view._row.payout
	click(View.ACTION)
	check(f.coins==coins+payout and not view._row.ready,"one press to sell")
	f.add_item("wood",5)
	view.open_view(f,4)
	key(KEY_U)
	check(view.confirming,"eligible owner can expand")
	f.coop.upgrade(f,4)
	old=f.snapshot()
	key(KEY_ENTER)
	check(f.snapshot()==old and not view.confirming,"stale confirmation cancelled")
	view.close_view()
	var other:=Farm.new()
	view.open_view(other,0)
	key(KEY_SPACE)
	other.vitals.stamina=0
	old=other.snapshot()
	key(KEY_SPACE)
	check(view.step==0 and old==other.snapshot(),"recheck stamina before commit")
	view.close_view()
	view.queue_free()
	await process_frame
	Art.clear_cache()
	print("ESTATE VIEW ",checks," checks, ",fails," failures")
	quit(int(fails>0))
