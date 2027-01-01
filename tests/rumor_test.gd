extends SceneTree
## Real T dialogue, field controls, all three sequences and their save boundaries.
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const R=preload("res://scripts/rumors.gd")
const NOTES:=[[KEY_SPACE,KEY_SPACE,KEY_SPACE],[KEY_LEFT,KEY_UP,KEY_RIGHT],[KEY_2,KEY_1,KEY_3]]
var f:=Farm.new()
var r:=Region.new()
var errors:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func test(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<12:printerr("FAIL story ",label)

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)

func talk(i:int,n:int)->void:
	var id:String=R.TELLERS[i][n]
	r.open_region(f,"village" if n==0 else R.LANDS[i])
	for who in r.residents():
		if who.id!=id:continue
		r.avatar=who.pos
		test(r._nearest().get("id","")==id,"near "+id)
		tap(KEY_T)
		test((f.rumors.clues[i]&(1<<n))>0 and r.clue_line==R.WHISPERS[i][n],"dialogue "+id)
		test(r.message.contains(who.name),"ordinary introduction "+id)
		r._process(.1)
		test(r.clue_line==R.WHISPERS[i][n] and r._speech_left>5,"hint stays visible "+id)
		var state:=f.rumors.snapshot()
		tap(KEY_T)
		test(f.rumors.snapshot()==state and r.clue_line=="","duplicate "+id)
		tap(KEY_F7)
		test(r.story_view.visible and r.story_view.idx==i,"book "+id)
		tap(KEY_ESCAPE)
		test(not r.story_view.visible and not r.suspended,"return to walk")
		r.close_region()
		return
	test(false,"cannot meet "+id)
	r.close_region()

func sequence(i:int)->void:
	var p:Vector2=R.POINTS[i]
	var id:String=R.LANDS[i]
	f.minute_of_day=R.RANGE[i][1]
	test(not f.rumors.ready(f,id,p,i),"closed at end time")
	f.minute_of_day=R.RANGE[i][0]
	test(not f.rumors.ready(f,id,p+Vector2(41,0),i),"not nearby")
	test(not f.rumors.ready(f,"village",p,i),"wrong map")
	test(f.rumors.ready(f,id,p,i),"open at start")
	f.minute_of_day=R.RANGE[i][1]+1
	r.open_region(f,id)
	r.avatar=p
	test(not r.blocked(p),"reachable "+id)
	var v=r.story_view
	tap(KEY_E)
	test(v.visible and v.idx==i and v.page==0,"find spot "+id)
	tap(KEY_ENTER)
	test(v.page==0 and v.notice!="","time notice")
	tap(KEY_ESCAPE)
	f.minute_of_day=R.RANGE[i][0]+10
	tap(KEY_E)
	tap(KEY_ENTER)
	test(v.visible and v.page==1 and v.step==0,"start puzzle")
	tap(KEY_9)
	test(v.step==0 and v.notice!="","wrong input")
	tap(NOTES[i][0])
	tap(NOTES[i][1])
	test(v.step==1,"cooldown")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	test(f.rumors.clues[i]==3 and not r.suspended,"leave unfinished")
	tap(KEY_E)
	tap(KEY_ENTER)
	var skill:="forest" if i==0 else "water"
	var xp:=f.career.xp(skill)
	f.vitals.damage(12)
	f.vitals.spend(32,12)
	var old:=f.vitals.snapshot()
	for n in 3:
		tap(NOTES[i][n])
		v._process(.54)
	test(f.rumors.clues[i]==7 and v.page==2,"ending "+id)
	test(f.career.xp(skill)==xp+2,"class daily cap")
	test(f.vitals.stamina==old.stamina+10 and f.vitals.health==old.health+4 and f.vitals.mana==old.mana+8,"recovery")
	tap(KEY_ENTER)
	test(not v.visible and not r.suspended,"back to play")
	test(not f.rumors.ready(f,id,p,i) and not f.rumors.seal(f,id,p,i),"one prize")
	var before:=f.snapshot()
	tap(KEY_F7)
	tap(KEY_1+i)
	tap(KEY_ENTER)
	test(v.page==2 and v.idx==i and before==f.snapshot(),"reread ending without reward")
	tap(KEY_ESCAPE)
	r.close_region()

func journal()->void:
	var data:Dictionary=JSON.parse_string(JSON.stringify(f.snapshot()))
	var copy:=Farm.new()
	test(copy.restore(data) and f.rumors.snapshot()==copy.rumors.snapshot(),"all bookmarks restored")
	var expected:=copy.snapshot()
	for k in ["count","value","range","unused","type","fraction","recent_fraction"]:
		var d:Dictionary=data.duplicate(true)
		match k:
			"count":d.rumors.clues.pop_back()
			"value":d.rumors.clues[1]=5
			"range":d.rumors.recent=-1
			"unused":d.rumors.clues[d.rumors.recent]=0
			"type":d.rumors.clues[2]="7"
			"fraction":d.rumors.clues[1]=1.25
			"recent_fraction":d.rumors.recent=0.75
		test(not copy.restore(d) and copy.snapshot()==expected,"atomic reject "+k)
	data.erase("rumors")
	test(copy.restore(data) and copy.rumors.snapshot()=={},"legacy save")

func underwater()->void:
	var a:=Farm.new()
	a.start_farm()
	a.minute_of_day=910
	var id:String=R.LANDS[2]
	var p:Vector2=R.POINTS[2]
	a.dives.commit(a.day,4,4,0)
	a.dive_day=a.day
	test(not a.rumors.ready(a,id,p,2),"bell alone cannot reveal location")
	a.rumors.tell("reservoir")
	test(a.rumors.ready(a,id,p,2),"one teller and bell")
	var data:Dictionary=JSON.parse_string(JSON.stringify(a.snapshot()))
	var copy:=Farm.new()
	test(copy.restore(data) and copy.rumors.ready(copy,id,p,2),"underwater alternative saved")
	test(copy.rumors.seal(copy,id,p,2) and copy.rumors.clues[2]==7,"alternative reward")
	copy.sleep_until_morning()
	copy.minute_of_day=910
	test(not copy.rumors.seal(copy,id,p,2),"bell cannot reopen ending")

func run()->void:
	f.start_farm()
	root.add_child(r)
	r.listen(false)
	test(not f.snapshot().has("rumors"),"empty book")
	for i in 3:
		f.minute_of_day=673
		var first:=i%2
		talk(i,first)
		test(not f.rumors.knows(f,i),"partial clue")
		f.sleep_until_morning()
		var d:Dictionary=JSON.parse_string(JSON.stringify(f.snapshot()))
		test(f.restore(d) and f.rumors.clues[i]==(1<<first),"partial clue overnight")
		f.minute_of_day=653
		talk(i,1-first)
		test(f.rumors.knows(f,i),"gathered both")
		sequence(i)
		f.sleep_until_morning()
	journal()
	underwater()
	r.free()
	Art.clear_cache()
	print("RUMORS ",checks," checks  ",errors," errors")
	quit(int(errors>0))
