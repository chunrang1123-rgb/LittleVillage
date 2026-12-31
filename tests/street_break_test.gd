extends SceneTree
const Main=preload("res://scenes/main.tscn")
const D=preload("res://scripts/district.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var world=Main.instantiate()
	var prefix:="user://seat_%d_"%OS.get_process_id()
	world.options_path=prefix+"options.cfg"
	world.night_path=prefix+"dawn.json"
	world.manual_path=prefix+"manual.json"
	root.add_child(world)
	world.title_screen.hide()
	world.music.stop()
	var f=world.state
	f.guardians.choose("hyeonmu",1)
	var c=world.regions
	f.minute_of_day=470
	c.open_region(f,"village")
	c.listen(false)
	var pauses=c.pause_seat
	for seat in pauses.SEATS+pauses.PARK+pauses.FLOWERS+D.STOPS:
		var spot:Vector2=seat+Vector2(0,9)
		check(not c.blocked(spot),"seat access "+str(spot))
		c.avatar=spot
		f.vitals.stamina=46
		f.vitals.health=9
		f.vitals.mana=13
		var minute:int=f.minute_of_day
		tap(KEY_B)
		check(pauses.sitting and pauses.roof==D.STOPS.has(seat),"type "+str(seat))
		check(f.minute_of_day==minute+10 and f.vitals.stamina==52 and f.vitals.health==10 and f.vitals.mana==15,"ten minutes "+str(seat))
		c._process(10.0)
		check(f.minute_of_day==minute+10 and f.vitals.stamina==52,"no passive double credit")
		tap(KEY_B)
		check(f.minute_of_day==minute+20 and f.vitals.stamina==58,"explicit extra interval")
		tap(KEY_ESCAPE)
		check(not pauses.sitting and c.avatar==spot and c.visible,"stand up "+str(seat))
	for i in D.STOPS.size():
		c.avatar=c.Vending.foot(D,i)+Vector2(0,8)
		check(not c.blocked(c.avatar) and c._machine()==i,"vending access "+str(i))
		f.coins=120
		f.vitals.stamina=60
		f.vitals.mana=20
		c._clock+=2
		tap(KEY_E)
		tap(KEY_E)
		check(f.coins==90 and f.vitals.stamina==68 and f.vitals.mana==23,"one payment "+str(i))
		f.coins=10
		c._clock+=2
		tap(KEY_E)
		check(f.coins==10 and f.vitals.mana==23,"insufficient funds")
		f.vitals.refill()
		f.coins=120
		tap(KEY_E)
		check(f.coins==120,"full stats free")
	c.avatar=Vector2(80,180)
	f.vitals.stamina=12
	var t:int=f.minute_of_day
	tap(KEY_C)
	check(f.minute_of_day==t+10 and f.vitals.stamina==16,"outdoor interval")
	var day:int=f.day
	f.minute_of_day=117
	c.avatar=D.STOPS[2]
	tap(KEY_B)
	check(f.day==day+1 and f.minute_of_day==360 and not c.visible and not pauses.sitting,"02:00 safe return")
	check(FileAccess.file_exists(world.night_path),"morning saved")
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("STREET BREAK ",checks," checks, ",failures," failures")
	quit(int(failures>0))
