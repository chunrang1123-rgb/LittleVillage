extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
const Paths = preload("res://scripts/heart_path.gd")
const Book = preload("res://scripts/heart_book.gd")
var checks:=0
var failures:=0
class Village:
	var visible:=true
	var id:="village"
	var near:=false
	func heart_location(_state,_who): return {"home":false,"available":true,"label":"학교"}
	func heart_near(_who): return near

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize()->void:
	run.call_deferred()

func readback(f:Farm,where:String):
	var copy:=Farm.new()
	var s:=f.snapshot()
	check(copy.restore(JSON.parse_string(JSON.stringify(s))) and copy.snapshot()==s,where+" save")

func route(i:int,pick:int):
	var f:=Farm.new()
	var kin:=f.family
	var label:=str(i)+"-"+str(pick)
	var episodes:=[]
	check(not kin.reason(f,i,"shared",str(pick)).is_empty(),label+" greet first")
	for d in range(1,25):
		f.day=d
		f.minute_of_day=480
		kin.talk(f,i)
		if d in [1,12,24]:
			var n:=episodes.size()
			var key:String=Paths.ENTRIES[i][n][2]
			if pick==0:
				if key=="pet": f.companion.adopt("cat")
				if key=="dusk": f.minute_of_day=1050
				if key=="forage": f.gather_hillside()
				if key=="sun":
					while f.weather_name()!="Clear": f.day+=1
				if key=="market": f.day=25
				if key=="weekend":
					f.day=27
					f.minute_of_day=700
				if key=="squirrel":
					f.day=57
					while not f.squirrel.eligible(f): f.day+=1
					f.squirrel.encounter(f)
				if key in Paths.ITEMS:
					check(kin.reason(f,i,"shared","0")!="",label+" need item")
					f.add_item(key,1)
				if key in Paths.SHIFTS:
					check(kin.reason(f,i,"shared","0")!="",label+" need shift")
					f.minute_of_day=600
					check(f.jobs.begin(f,Paths.SHIFTS[key]),label+" begin")
					for _j in 3:
						var answer:int=f.jobs.card().choices.find(f.jobs._case()[2])
						check(f.jobs.answer(f,answer).correct,label+" job")
			var no:=kin.reason(f,i,"shared",str(pick))
			check(no=="",label+" eligible "+key+no)
			if no!="":return
			var o:=Paths.offer(f,i,n,pick)
			var t:=f.minute_of_day
			var points:=kin.points(i)
			var count:=f.item_count(key)
			check(kin.share(f,i,pick)==o.text,label+" dialogue")
			episodes.append([f.day,pick])
			check(kin.journal(i)==episodes and f.minute_of_day==t+o.time,label+" progress")
			check(kin.points(i)==points+o.value,label+" affinity")
			check(f.item_count(key)==count-int(pick==0 and key in Paths.ITEMS),label+" item")
			var saved:=f.snapshot()
			kin.share(f,i,1-pick)
			kin.gift(f,i,kin.PEOPLE[i].likes[0])
			check(saved==f.snapshot(),label+" no repeat")
			readback(f,label)
	var final_day:=f.day
	f.day=final_day+1
	check(kin.talk(f,i)==Paths.ECHOES[i][pick],label+" recall ending")
	f.day=final_day+f.DAYS_PER_YEAR
	check(kin.talk(f,i)==Paths.ECHOES[i][pick],label+" recall anniversary")
	var original:=kin.snapshot()
	for bad in [null,[],[[-1,1]],[[1,0],[2,0]],[[1,0],[8,0],[16,1],[23,0]],[[999999,0]],[[1,2]],[[1.1,0]],[[true,1]],[[1,0,0]],["wrong"]]:
		var damaged:=original.duplicate(true)
		damaged.bonds[i].journal=bad
		check(not kin.restore(damaged,f.day) and kin.snapshot()==original,label+" malformed journal")

func run()->void:
	for i in 6:
		for pick in 2: route(i,pick)
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	var kin:=f.family
	var area:=Village.new()
	var book:=Book.new()
	root.add_child(book)
	# Test hints at a distance, then use the actual confirmation flow.
	f.minute_of_day=500
	kin.talk(f,0)
	book.open_view(f,area,0,false,true)
	book._select(1)
	book._select(3)
	check(book.page=="paths" and book._buttons.size()==2,"invitation")
	var old:=f.snapshot()
	book._select(0)
	check(book.page=="paths" and f.snapshot()==old,"proximity")
	area.near=true
	book._select(0)
	check(book.page=="ask" and not book._confirm,"ask")
	book._back()
	check(f.snapshot()==old and not f.snapshot().family.bonds[0].has("journal"),"old schema retained")
	book._select(0)
	book._act("shared","0")
	check(book.page=="scene" and kin.points(0)==8,"receive")
	book._back()
	book._select(2)
	book._select(0)
	check(book.page=="scene" and kin.points(0)==8 and f.minute_of_day==520,"replay read only")
	book.close_view()
	book.queue_free()
	for d in range(2,9):
		f.day=d
		kin.talk(f,0)
		f.add_item("carrot",1)
		kin.gift(f,0,"carrot")
		if d==8: check(kin.reason(f,0,"shared","1")!="","cannot combine with gift")
	kin.story(f,0)
	kin.confess(f,0)
	f.day=9
	kin.date(f,0)
	check(kin.partner==0 and kin.dates(0)==1,"confession with journal")
	readback(f,"confession")
	f.day=10
	f.minute_of_day=1250
	check(kin.reason(f,0,"shared","1")!="","late hour")
	await process_frame
	print("HEART PATHS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
