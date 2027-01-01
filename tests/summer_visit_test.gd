extends SceneTree
const World=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var prefix:="user://summer_test_%d_"%OS.get_process_id()
var checks:=0
var errors:=0
var w

func _initialize()->void:run.call_deferred()

func check(value:bool,detail:String)->void:
	checks+=1
	if not value:
		errors+=1
		printerr("FAIL ",detail)

func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)

func setup()->void:
	w=World.instantiate()
	w.manual_path=prefix+"story.json"
	w.night_path=prefix+"dawn.json"
	w.summer_manual=prefix+"summer.json"
	w.summer_night=prefix+"summer_dawn.json"
	w.options_path=prefix+"prefs.cfg"
	root.add_child(w)
	w._present_title()

func run()->void:
	setup()
	var story:String=w.manual_path
	var dawn:String=w.night_path
	w.state.start_farm()
	check(w._save_game(),"본편 저장")
	w._save_morning()
	var story_sum:=FileAccess.get_sha256(story)
	var dawn_sum:=FileAccess.get_sha256(dawn)
	check(story_sum!="" and dawn_sum!="","본편 두 파일 검사")
	w.queue_free()
	await process_frame
	setup()
	tap(KEY_V)
	check(w.title_screen.visible and not w.visiting and w.manual_path==story,"견학 재확인")
	tap(KEY_V)
	check(w.visiting and not w.title_screen.visible and w.state.day==1153,"11년 차 별채")
	check(w.state.garden.levels==[3,3,3] and w.state.fields.trees.size()==7,"정원과 과일나무")
	check(w.night_path==w.summer_night and w.manual_path==w.summer_manual,"슬롯 독립")
	check(not w._save_game(story) and not w._load_game(story),"주소 전환 차단")
	w.player=w.state.garden.JARS+Vector2(0,18)
	check(not w._is_blocked(w.player),"장독대 접근")
	tap(KEY_E)
	check(w.heirloom_view.visible and w.heirloom_view.tab==0,"장독대 확인")
	tap(KEY_ESCAPE)
	w.state.garden.cycle("lane")
	check(w._save_game(),"별채 수동 저장")
	var marker:int=w.state.garden.styles[0]
	w.queue_free()
	await process_frame
	setup()
	w.title_screen.visit_button.pressed.emit()
	w.title_screen.visit_button.pressed.emit()
	check(w.visiting and w.state.garden.styles[0]==marker,"별채 수동 이어 하기")
	w.state.sleep_until_morning()
	w._save_morning()
	check(FileAccess.file_exists(w.summer_night),"별채 자동 저장")
	check(FileAccess.get_sha256(story)==story_sum and FileAccess.get_sha256(dawn)==dawn_sum,"기존 저장 보존")
	DirAccess.remove_absolute(w.summer_manual)
	w.queue_free()
	await process_frame
	setup()
	tap(KEY_V)
	tap(KEY_V)
	check(w.visiting and w.state.day==1154,"별채 취침 후 복원")
	w.queue_free()
	await process_frame
	setup()
	w.title_screen.resume_manual.emit()
	check(not w.visiting and w.state.day==1 and w.manual_path==story,"본편 그대로 이어 하기")
	w.queue_free()
	await process_frame
	for ext in ["story.json","dawn.json","summer.json","summer_dawn.json","prefs.cfg"]:
		for ending in ["",".rollback",".bak"]:
			var path:=prefix+str(ext)+str(ending)
			if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	Art.clear_cache()
	print("SUMMER ",checks," checks, ",errors," failures")
	quit(int(errors>0))
