extends SceneTree
const View=preload("res://scripts/dure_view.gd")
const Model=preload("res://scripts/dure.gd")

# A local clock and pantry exercise view-only edge cases without world input.
class Farm:
	const MAX_DAY:=4000000
	const CROPS:=preload("res://scripts/game_state.gd").CROPS
	var dure:=Model.new()
	var neighborhood:=preload("res://scripts/neighborhood.gd").new()
	var day:=5
	var minute_of_day:=650
	var frontier:=true
	var room:=true
	var goods:={"egg":2,"sapling":1,"copper":2}
	func season_day()->int:return posmod(day-1,28)+1
	func _season_index()->int:return Model.season(day)%4
	func item_count(id:String)->int:return goods.get(id,0)
	func remove_item(id:String,n:int)->bool:
		if item_count(id)<n:return false
		goods[id]-=n
		return true
	func add_item(id:String,n:int)->bool:
		if not room:return false
		goods[id]=item_count(id)+n
		return true

class Host extends Node:
	var state:=Farm.new()
	var town:=false
	var gentle:=true
	func dure_at_square()->bool:return town

var checks:=0
var fails:=0
var host:=Host.new()
var ui:=View.new()

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL ",msg)

func tap(k:int,echo:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	e.echo=echo
	ui.handle(e)

func click(r:Rect2,button:=MOUSE_BUTTON_LEFT)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.position=ui.get_global_transform_with_canvas()*r.get_center()
	e.pressed=true
	ui.handle(e)

func run()->void:
	root.add_child(host)
	host.add_child(ui)
	ui.setup(host)
	var f=host.state
	ui.open_board()
	check(ui.visible and ui.selected==0 and ui.slot==1,"select first available egg")
	await process_frame
	click(ui.PREVIEW)
	click(ui.ACTION)
	click(ui.ACTION)
	check(ui.preview and f.item_count("egg")==2 and f.dure.pending()==-1,"preview never spends")
	click(ui.CLOSE)
	check(not ui.visible,"close home")
	host.town=true
	ui.open_board(true)
	click(ui._tab(2))
	tap(KEY_ENTER)
	check(ui.selected==2 and ui._offer.is_empty(),"no eligible fish")
	click(ui._tab(0))
	click(ui.PREV)
	check(ui.slot==0,"previous arrow")
	click(ui.PREV,MOUSE_BUTTON_WHEEL_UP)
	check(ui.slot==ui._info().options.size()-1,"wheel wraps")
	click(ui.NEXT)
	tap(KEY_DOWN)
	click(ui.ACTION)
	tap(KEY_ENTER,true)
	tap(KEY_RIGHT)
	check(not ui._offer.is_empty() and f.item_count("egg")==2 and ui.selected==0,"hold and selection locked")
	click(ui.CANCEL)
	check(ui._offer.is_empty() and ui.visible,"cancel")
	tap(KEY_SPACE)
	f.goods.egg+=1
	click(ui.ACTION)
	check(ui._offer.is_empty() and f.item_count("egg")==3 and f.dure.level(0)==0,"stale count")
	tap(KEY_SPACE)
	f.day+=1
	tap(KEY_ENTER)
	check(f.item_count("egg")==3 and f.dure.level(0)==0,"stale date")
	tap(KEY_SPACE)
	f.dure=Model.new()
	tap(KEY_ENTER)
	check(f.item_count("egg")==3 and f.dure.level(0)==0,"stale model")
	tap(KEY_TAB)
	click(ui.ACTION)
	check(not ui.preview and not ui._offer.is_empty(),"confirm actual progress")
	click(ui.ACTION)
	check(f.dure.level(0)==1 and f.item_count("egg")==2,"commit one")
	tap(KEY_END)
	host.town=false
	f.day=29
	f.room=false
	ui.open_board()
	check(ui.selected==0 and ui._info().action=="claim","open pending")
	click(ui.ACTION)
	check(f.dure.pending()==0 and f.item_count("cucumber_seed")==0,"full inventory")
	f.room=true
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.dure.pending()==-1 and f.item_count("cucumber_seed")==1,"delayed, seasonal claim once")
	tap(KEY_4)
	tap(KEY_D)
	check(ui.selected==0 and ui._clock==0.0,"wrap and reduced movement")
	click(ui.PREV,MOUSE_BUTTON_RIGHT)
	check(not ui.visible,"right click close")
	host.free()
	print("dure view ",checks," checks, ",fails," failures")
	quit(1 if fails else 0)
