extends SceneTree
const World=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const Store=preload("res://scripts/save_store.gd")
var checks:=0
var errors:=0
var w

func _initialize()->void:run.call_deferred()

func check(value:bool,detail:String)->void:
	checks+=1
	if not value:
		errors+=1
		printerr("FAIL ",detail)

func tap(k:int,shift:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	e.shift_pressed=shift
	root.push_input(e,true)

func click(at:Vector2)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=at
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run()->void:
	w=World.instantiate()
	w.options_path="user://check_plan_%d.cfg"%OS.get_process_id()
	w.summer_manual="user://check_plan_%d.json"%OS.get_process_id()
	w.summer_night="user://check_plan_%d_dawn.json"%OS.get_process_id()
	root.add_child(w)
	w._present_title()
	tap(KEY_INSERT)
	check(not w.site_editor.active,"제목에서는 편집 불가")
	tap(KEY_V)
	tap(KEY_V)
	var f=w.state
	var ed=w.site_editor
	var anchor:Vector2=w._ranch_marker(19)
	var old:Dictionary=f.snapshot()
	check(w.visiting and f.interior.tier==3 and f.interior.count_placed()==57,"완공 별채")
	check(anchor==Vector2(360,92) and w._target_at(anchor)==19,"옮겨진 현관")
	w.player=anchor
	tap(KEY_V)
	tap(KEY_I)
	check(w.home_view._rooms.editor.visible,"현관에서 인테리어")
	tap(KEY_INSERT)
	check(not ed.active,"가구 편집 도중 이전 불가")
	for i in 3:tap(KEY_ESCAPE)
	check(not w._modal_open(),"집 나가기")
	var zoom:Vector2=w.camera.zoom
	var edge:int=w.camera.limit_right
	tap(KEY_INSERT)
	check(ed.active and ed.id=="home" and not w.hud_clock.get_parent().visible,"목록 열기")
	var minutes:int=f.minute_of_day
	w._physics_process(5)
	check(f.minute_of_day==minutes,"편집하는 동안 시계 정지")
	tap(KEY_2)
	tap(KEY_ENTER)
	check(f.snapshot()==old and ed.active,"부적합한 대지 거절")
	tap(KEY_ESCAPE)
	check(ed.active and ed.target==anchor,"미리보기 취소")
	tap(KEY_RIGHT,true)
	check(ed.target==anchor+Vector2.RIGHT,"정밀 이동")
	tap(KEY_R)
	tap(KEY_ENTER)
	check(w._ranch_marker(19)==w.SLEEP and not w._is_blocked(w.player),"원위치 및 플레이어 끼임 방지")
	check(w._target_at(w.SLEEP)==19 and w._is_blocked(w.SLEEP-Vector2(0,45)),"문과 충돌 영역")
	tap(KEY_U)
	check(w._ranch_marker(19)==anchor and f.snapshot()==old,"이전 취소")
	tap(KEY_E)
	check(ed.id=="well","다음 시설")
	tap(KEY_SPACE)
	var dest:Vector2=ed.target
	check(dest!=w._site("well") and dest.is_finite(),"우물 추천")
	tap(KEY_ESCAPE)
	click(w.get_global_transform_with_canvas()*dest)
	check(ed.target==dest,"마우스와 지도 좌표 일치")
	click(ed.OK.get_center())
	check(w._ranch_marker(39)==dest and w._target_at(dest)==39,"옮긴 우물 급수")
	check(w._is_blocked(dest-Vector2(0,13)),"우물 충돌도 이전")
	click(ed.BACK.get_center())
	check(f.snapshot()==old,"마우스로 되돌리기")
	var order:Array=ed.keys.duplicate()
	for id in order:
		ed._select(order.find(id))
		tap(KEY_SPACE)
		var pos:Vector2=ed.target
		var start:Vector2=w._site(id)
		tap(KEY_ENTER)
		check(pos!=start and w._site(id)==pos and f.site_plan.valid(f),"이전 "+id)
		tap(KEY_U)
		check(f.snapshot()==old,"원상복구 "+id)
	ed._select(ed.keys.find("grazing"))
	check((w.get_global_transform_with_canvas()*ed.target).x<500,"동쪽 축사가 편집 메뉴에 가려지지 않음")
	click(Vector2(460,19))
	check(ed.target.y>423,"마우스로 남쪽 구역 보기")
	click(Vector2(540,337))
	check(ed.active and ed.target==w._site("grazing"),"미리보기 마우스 취소")
	tap(KEY_BACKSLASH)
	check(not ed.active and w.camera.limit_right==edge and w.camera.zoom==zoom and w.hud_clock.get_parent().visible,"카메라와 HUD 복원")
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("EDITOR ",checks," checks, ",errors," failures")
	quit(int(errors>0))
