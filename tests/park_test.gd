extends SceneTree
const Park=preload("res://scripts/park.gd")
const Farm=preload("res://scripts/game_state.gd")
const Travel=preload("res://scripts/local_travel.gd")
class Context:
	var id:="village"
	var avatar:=Vector2.ZERO
	var transport:={"kind":"walk"}
	var _farm=Farm.new()
var c:=Context.new()
var park:=Park.new()
var checks:=0
var failures:=0

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<10: printerr("FAIL ",note)
		failures+=1

func play(p:Vector2,name_:String,wins:int)->void:
	c.avatar=p
	check(not Park.blocked(p),"interaction space "+name_)
	check(park.interact(c) and park.playing and park.sport==name_,"start "+name_)
	for i in 3:
		var ideal:=park.target()*(1.18-0.11*i)
		if i<wins: park.advance(c,ideal)
		park.key(c,KEY_SPACE)
		park.key(c,KEY_SPACE)
		check(not park.finished and park.tries==i,"input during playback ignored")
		park.advance(c,0.9)
		check(park.tries==i+1 and park.score==mini(i+1,wins),"score "+name_)
	check(park.finished and park.playing,"receipt "+name_)
	park.key(c,KEY_ENTER)
	check(not park.playing,"leave "+name_)

func run_lap()->void:
	c.avatar=Park.ENTRY
	check(park.interact(c) and park.laps==1,"start lap")
	for j in range(1,Park.TRACK.size()):
		var p:Vector2=Park.TRACK[j]
		while c.avatar.distance_to(p)>0.5:
			c.avatar=c.avatar.move_toward(p,8.0)
			check(not Park.blocked(c.avatar),"unobstructed track")
			park.advance(c,0.05)
		if j<Park.TRACK.size()-1: check(park.laps==j+1,"next checkpoint "+str(j))
	check(park.laps==-1 and "완주" in park.hint(c),"finish lap")

func _initialize()->void:
	c._farm.vitals.stamina=58
	var old:=c._farm.snapshot()
	c.id="farm"
	c.avatar=Park.ENTRY
	check(park.hint(c)=="" and not park.interact(c),"only village")
	c.id="village"
	c.transport.kind="bike"
	check(park.interact(c) and park.laps<0 and not park.playing,"dismount")
	c.transport.kind="walk"
	park.interact(c)
	c.avatar=Park.TRACK[3]
	park.advance(c,0.03)
	check(park.laps<0,"no shortcuts by teleport")
	c.avatar=Park.ENTRY
	park.interact(c)
	c._farm.rider.mounted=true
	park.advance(c,0.03)
	check(park.laps<0,"abandon when mounting")
	c._farm.rider.mounted=false
	c.avatar=Vector2(3550,775)
	park.interact(c)
	park.advance(c,0.72)
	park.key(c,KEY_SPACE)
	park.key(c,KEY_ESCAPE)
	park.advance(c,2)
	check(not park.playing and c._farm.snapshot()==old,"cancelled exercise leaves farm unchanged")
	play(Vector2(3550,775),"basket",1)
	check(c._farm.snapshot()==old,"practice misses never cost resources")
	play(Vector2(3550,775),"basket",2)
	check(c._farm.vitals.stamina==65 and c._farm.travel.sport_day==1,"earned recovery")
	var paid:=c._farm.snapshot()
	play(Park.BARS+Vector2(0,18),"bars",3)
	play(Park.STEPPER+Vector2(0,18),"step",3)
	run_lap()
	check(c._farm.snapshot()==paid,"one recovery shared by all activities")
	park.reset()
	var restored:=Travel.new()
	check(restored.restore(c._farm.travel.snapshot(),1) and restored.sport_day==1,"saved completion")
	c._farm.day+=1
	run_lap()
	check(c._farm.vitals.stamina==72 and c._farm.travel.sport_day==2,"new day new lap recovery")
	park.reset()
	check(not park.playing and park.laps<0 and not park.finished,"reset")
	print("PARK ",checks," checks, ",failures," failures")
	quit(int(failures>0))
