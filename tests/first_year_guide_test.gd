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
	key(KEY_1)
	key(KEY_ENTER)
	var f=host.state
	var guide=host.guide_panel
	verify(f.frontier and f.companion.kind=="dog" and f.guardians.pet_count()==0,"개와 첫해 시작")
	var first:Dictionary=f.snapshot()
	for i in 6:
		key(KEY_F1)
		verify(guide.visible and host._modal_open(),"생활 수첩")
		key(KEY_1+i)
		verify(guide.selected==i,"분야 선택")
		key(KEY_E)
		key(KEY_ENTER)
		verify(not guide.visible and host.pin_name==["우물","닭장","나무밭","광산","뒷산","연못"][i],"길 안내 "+str(i))
		verify(first==f.snapshot(),"분야 선택으로 상태 및 숙련 변경 없음")
	host.player=Vector2(230,260)
	key(KEY_E)
	key(KEY_F1)
	key(KEY_1)
	key(KEY_ENTER)
	verify(f.fields.water>0 and host.pin_name=="텃밭","물을 뜨면 텃밭 안내")
	key(KEY_F1)
	key(KEY_LEFT)
	verify(guide.selected==5,"왼쪽 순환")
	key(KEY_ESCAPE)
	verify(not guide.visible and not host.book.visible,"닫기")
	key(KEY_J)
	verify(host.book.visible and host.book._tab_buttons[5].text=="장터 안내","마을 상점 안내")
	host.book.close_book()
	print("FIRST YEAR ",checked," checks, ",failed," failures")
	host.queue_free()
	await process_frame
	quit(int(failed>0))
