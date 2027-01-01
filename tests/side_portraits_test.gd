extends SceneTree
## Verify every market and school walker gets a distinct face and optional story.
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Chat=preload("res://scripts/village_chat.gd")
const Street=preload("res://scripts/side_street.gd")
var errors:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func check(yes:bool,what:String)->void:
	if not yes:errors.append(what)

func run()->void:
	var c:=Region.new()
	var f:=Farm.new()
	f.start_farm()
	root.add_child(c)
	c.open_region(f,"village")
	var identities:={}
	var faces:Array[PackedByteArray]=[]
	var topics:={}
	for i in Street.FOLKS.size():
		var row:Array=Street.FOLKS[i]
		var key:="lane_"+str(i)
		f.day=6 if row[2]==2 else 1
		f.minute_of_day=int(row[0])+12
		var before:=f.snapshot()
		for person in Street.people(f):
			if person.id!=key:continue
			identities[key]=true
			c.avatar=person.pos+Vector2(2,6)
			c._talk(person)
			check(c.chat.face==key and c.chat.name_tag==row[3],key+" matching portrait")
			var pose:String=Chat.feeling(key,c.chat.words,0,0)
			check(pose in Chat.Face.MOODS,key+" valid mood")
			var frame:=Chat.Face.new()
			frame._portrait(key,false,0,"warm")
			var pixels:=frame.img.get_data()
			check(not faces.has(pixels),key+" distinct portrait at rest")
			faces.append(pixels)
			var second:=Chat.Face.new()
			second._portrait(key,false,1,"concern")
			check(second.img.get_data()!=pixels,key+" reaction")
			var topic:String=c.chat.replies[0][0]
			check(not topics.has(topic),key+" personal question")
			topics[topic]=true
			c.chat.input(c,KEY_1)
			check(c.chat.turn==1,key+" player question")
			c.chat.input(c,KEY_ENTER)
			check(c.chat.turn==2 and c.chat.replies[0]==Chat.TOPICS[key],key+" private anecdote")
			c.chat.input(c,KEY_ENTER)
			check(c.chat.name_tag=="",key+" close")
			check(f.coins==before.coins and f.minute_of_day==int(row[0])+12,key+" no payment or time jump")
	check(identities.size()==Street.FOLKS.size(),"all scheduled residents encountered")
	check(Chat.portrait_id({"id":"firefighter"})=="firefighter","distinct rescue uniform")
	check(Chat.feeling("farmer","바람이 걱정이네요.",2,0)=="concern","story tone")
	c.queue_free()
	await process_frame
	for s in errors:push_error(s)
	if errors.is_empty():print("SIDE PORTRAITS PASS: %d identities, moods and conversations"%identities.size())
	quit(0 if errors.is_empty() else 1)
