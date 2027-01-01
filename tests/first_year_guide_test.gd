extends SceneTree
const Main=preload("res://scenes/main.tscn")
var failed:=0
var checked:=0

func verify(ok:bool,what:String)->void:
	checked+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func key(code:int)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	for b in [true,false]:
		e.pressed=b
		root.push_input(e,true)

func _initialize()->void:run.call_deferred()
func run()->void:
	var host=Main.instantiate()
	var prefix:="user://guide_%d_"%OS.get_process_id()
	host.options_path=prefix+"prefs.cfg"
	host.manual_path=prefix+"manual.json"
	host.night_path=prefix+"night.json"
	root.add_child(host)
	host.set_physics_process(false)
	host._present_title()
	await process_frame
	key(KEY_ENTER)
	key(KEY_ESCAPE)  # Skip the return to Solnae.
	key(KEY_1)
	key(KEY_ENTER)
	var f=host.state
	var guide=host.guide_panel
	verify(f.frontier and f.companion.kind=="dog" and f.guardians.pet_count()==0,"개와 첫해 시작")
	var first:Dictionary=f.snapshot()
	for i in 8:
		key(KEY_F1)
		verify(guide.visible and host._modal_open(),"생활 수첩")
		key(KEY_1+i/2)
		if i%2:key(KEY_RIGHT)
		verify(guide.selected==i,"분야 선택")
		key(KEY_E)
		key(KEY_ENTER)
		verify(not guide.visible and host.pin_name==["나무밭","뒷산","우물","닭장","연못","계곡","광산","광산"][i],"길 안내 "+str(i))
		verify(first==f.snapshot(),"분야 선택으로 상태 및 숙련 변경 없음")
	host.player=Vector2(230,260)
	key(KEY_E)
	key(KEY_F1)
	key(KEY_2)
	key(KEY_ENTER)
	verify(f.fields.water>0 and host.pin_name=="텃밭","물을 뜨면 텃밭 안내")
	key(KEY_F1)
	key(KEY_LEFT)
	verify(guide.selected==1,"왼쪽 순환")
	key(KEY_ESCAPE)
	verify(not guide.visible and not host.book.visible,"닫기")
	key(KEY_J)
	verify(host.book.visible and host.book._tab_buttons[5].text=="장터 안내","마을 상점 안내")
	host.book.close_book()
	key(KEY_F1)
	key(KEY_C)
	verify(not guide.confirm and f.pathways.focus=="","첫해는 체험")
	key(KEY_TAB)
	verify(guide.page==1,"성장 안내")
	key(KEY_G)
	verify(guide.page==3,"이웃 탭 바로 열기")
	f.tick(90.0)
	var before_ask=f.snapshot()
	key(KEY_1)
	verify(guide.confirm and before_ask==f.snapshot(),"확정 전 품앗이 소비 없음")
	key(KEY_ESCAPE)
	verify(not guide.confirm and before_ask==f.snapshot(),"품앗이 취소")
	key(KEY_1)
	key(KEY_ENTER)
	verify(f.neighborhood.help==1 and not guide.confirm,"품앗이 확정")
	key(KEY_ESCAPE)
	f.day=113
	key(KEY_F1)
	key(KEY_3)
	key(KEY_RIGHT)
	key(KEY_C)
	verify(guide.confirm and f.pathways.focus=="","잠수 선택 전 확인")
	key(KEY_ESCAPE)
	verify(not guide.confirm and guide.visible and f.pathways.focus=="","주특기 취소")
	key(KEY_C)
	key(KEY_ENTER)
	verify(f.pathways.focus=="dive","잠수 선택")
	key(KEY_LEFT)
	key(KEY_C)
	verify(not guide.confirm and f.pathways.focus=="dive","같은 날 변경 방지")
	f.add_item("onion",1)
	f.add_item("egg",1)
	f.vitals.spend(40)
	key(KEY_M)
	verify(guide.page==2 and guide.dish=="onion","집밥 재료")
	var untouched:Dictionary=f.snapshot()
	key(KEY_ENTER)
	verify(guide.confirm and f.snapshot()==untouched,"밥상 확인")
	key(KEY_ESCAPE)
	verify(f.snapshot()==untouched and not guide.confirm,"식사 취소")
	key(KEY_ENTER)
	key(KEY_ENTER)
	verify(f.item_count("egg")==0 and f.item_count("onion")==0 and f.table_day==113,"아침밥 확정")
	key(KEY_ESCAPE)
	key(KEY_F4)
	verify(host.household_view.visible and host._modal_open(),"아침 일손 화면")
	key(KEY_ESCAPE)
	verify(not host._modal_open(),"일손 화면 닫기")
	print("FIRST YEAR ",checked," checks, ",failed," failures")
	host.queue_free()
	await process_frame
	quit(int(failed>0))
