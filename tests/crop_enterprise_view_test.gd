extends SceneTree
## Integration through the region's real input dispatcher. No save-slot writes.
const State=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
var f:=State.new()
var region:=Region.new()
var checks:=0
var failures:=0
var exits:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:printerr("FAIL ",msg)

func key(code:int,echo:=false)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code as Key
	event.echo=echo
	root.push_input(event,true)
	var release:=InputEventKey.new()
	release.keycode=code as Key
	root.push_input(release,true)

func click(rect:Rect2)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=rect.get_center()
	event.pressed=true
	root.push_input(event,true)
	event=event.duplicate()
	event.pressed=false
	root.push_input(event,true)

func run()->void:
	f.start_farm()
	root.add_child(region)
	check(region.open_region(f,"westfield"),"enter westfield")
	var ui=region.enterprise_view
	ui.closed.connect(func():exits+=1)
	var original:=region.avatar
	key(KEY_F10)
	check(region.suspended and ui.visible and region.browsing(),"F10 from westfield")
	if not ui.visible:
		quit(1)
		return
	var cash:=f.coins
	check(ui._row.tier==0,"beginner plot")
	key(KEY_U)
	check(ui._confirm=="" and f.coins==cash,"year one blocked")
	for n in 7:
		key(KEY_1+n)
		check(ui._preview==(-1 if n==0 else n),"preview "+str(n))
		check(f.enterprise.empty() and f.coins==cash,"preview cannot buy")
	key(KEY_ESCAPE)
	check(ui.visible and ui._preview==-1,"preview back")
	key(KEY_ESCAPE)
	check(not ui.visible and not region.suspended and exits==1,"Esc resumes region")
	check(region.avatar==original and region.id=="westfield","return to same place")
	f.day=f.DAYS_PER_YEAR+1
	f.coins=99000
	f.minute_of_day=510
	region.avatar=region.FIELD_SIGN
	check(not region.blocked(region.avatar),"sign reachable")
	key(KEY_E)
	check(ui.visible and region.suspended,"E at plot sign")
	click(ui.BUILD)
	check(ui._confirm=="upgrade","buy quote")
	check(ui._reserve_tip()=="","no warning if working capital remains")
	click(ui.CANCEL)
	check(ui._confirm=="" and f.coins==99000 and f.enterprise.tier==0,"cancel payment")
	key(KEY_U)
	f.coins-=1
	key(KEY_ENTER)
	check(f.enterprise.tier==0 and ui._confirm=="" and f.coins==98999,"stale quote rejected")
	var quote:int=ui._row.next_price
	key(KEY_U)
	key(KEY_ENTER,true)
	check(f.coins==98999,"ignore repeated key")
	key(KEY_ENTER)
	check(f.enterprise.tier==1 and f.coins==98999-quote,"purchase debited once")
	var first:String=ui._pick
	click(ui.NEXT)
	check(ui._pick!=first,"mouse changes crop")
	key(KEY_LEFT)
	check(ui._pick==first,"key changes crop")
	var fee:int=ui._row.cost
	var minutes:int=ui._row.minutes
	var energy:int=ui._row.energy
	var stamina:int=f.vitals.stamina
	cash=f.coins
	key(KEY_SPACE)
	check(not ui._row.planted and ui._confirm=="act","plant quote")
	click(ui.ACCEPT)
	check(ui._row.planted and f.coins==cash-fee,"sowing")
	check(f.vitals.stamina==stamina-energy and f.minute_of_day==510+minutes,"spend time and energy")
	key(KEY_SPACE)
	check(ui._row.reason!="" and f.coins==cash-fee,"no second action on same day")
	var finish:int=f.day+ui._row.days
	f.day+=1
	ui._refresh()
	if ui._row.care<2:
		var care:int=ui._row.care
		click(ui.ACTION)
		check(ui._row.care==care+1,"care improves")
	f.day=finish
	ui._refresh()
	var sale:int=ui._row.sale
	key(KEY_F)
	check(ui._confirm=="ship" and ui._row.ready,"ship quote")
	key(KEY_ENTER)
	check(not ui._row.planted and f.coins==cash-fee+sale and f.enterprise.cycles==1,"settlement")
	check(region.avatar==region.FIELD_SIGN,"no movement under dialog")
	key(KEY_R)
	check(not f.enterprise.auto,"automation locked")
	f.day=225
	f.enterprise.cycles=ui.Tech.CUTS[2]
	f.enterprise.in_tier=1
	f.coins=ui.Tech.PRICE[2]+500
	ui._refresh()
	key(KEY_U)
	check(ui._confirm=="upgrade" and ui._reserve_tip().contains("9,600"),"working capital warning for plastic tunnel")
	key(KEY_ENTER)
	check(f.coins==500 and ui._row.tier==2,"reserve is only advice")
	check(ui._row.reason!="","cannot afford seeds")
	f.coins=350000
	ui._refresh()
	key(KEY_SPACE)
	key(KEY_ENTER)
	var planted_id:String=f.enterprise.crop
	var count_before:int=f.item_count(planted_id)
	f.day+=ui._row.days
	ui._refresh()
	cash=f.coins
	var amount:int=ui._row["yield"]
	click(ui.BAG)
	check(f.coins==cash and f.item_count(planted_id)==count_before+amount,"bag, no sale")
	for i in range(5):
		check(ui._num([0,1,1000,-1000,999999999][i])==["0","1","1,000","-1,000","999,999,999"][i],"money formatting")

	f.day=f.DAYS_PER_YEAR*8+1
	f.enterprise.tier=5
	ui._refresh()
	click(ui.AUTO)
	check(f.enterprise.auto,"smart harvest enabled")
	key(KEY_R)
	check(not f.enterprise.auto,"manual harvest restored")
	f.enterprise.tier=6
	ui._refresh()
	check(ui._row.advice!="","AI advice")
	click(ui.EXIT)
	check(exits==2 and not region.suspended and not ui.visible,"close with mouse")
	region.close_region()
	region.queue_free()
	await process_frame
	print("CROP ENTERPRISE VIEW  ",checks," checks, ",failures," failures")
	quit(int(failures>0))
