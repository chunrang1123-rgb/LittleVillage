extends SceneTree
## Election → council priority → village effect → handover and reload.
const Game=preload("res://scripts/game_state.gd")
var n:=0
var bad:=0

func check(ok:bool,what:String)->void:
	n+=1
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func date(f,d:int)->void:
	f.day=d
	f.minute_of_day=600
	f.vitals.refill()

func blocked(f,key:String)->void:
	var before:Dictionary=f.snapshot()
	f.council.act(f,key)
	check(before==f.snapshot(),"ineligible change "+key+" "+str(f.day))

func _initialize()->void:
	var f:=Game.new()
	f.start_farm()
	f.companion.adopt("dog")
	var c=f.council
	f.coins=120000
	date(f,113)
	c.act(f,"join")
	blocked(f,"focus1")
	for d in range(114,118):
		for id in c.RESIDENTS:
			c.greet(id,d)
	for i in 28:
		date(f,114+7*i)
		c.act(f,"work"+str(i%2))
	date(f,325)
	c.act(f,"work0")
	c.act(f,"vote")
	check(c.won_year==3 and c.chief(325) and c.direction(325)=="","new chief has free choice")
	var legacy:Dictionary=f.snapshot()
	check(not legacy.council.has("industry"),"legacy format has no industry")
	for i in 4:
		check(f.restore(legacy),"old ledger restore")
		c=f.council
		var action:="focus"+str(i)
		var id:String=c.TRACKS[i]
		f.minute_of_day=1080
		blocked(f,action)
		f.minute_of_day=600
		blocked(f,"focus4")
		var cash:int=f.coins
		var fund:int=c.funds
		c.act(f,action)
		check(c.direction(325)==id and c.direction(324)=="","choice starts today "+id)
		check(f.minute_of_day==630 and f.coins==cash and c.funds==fund,"one public meeting")
		var plan:int=c.PRIORITIES[i]
		check(c.cost(plan,325)==1920,"selected project discount does not stack "+id)
		c.act(f,"plan"+str(plan))
		check(fund-c.funds==1920 and c.levels[plan]==1,"actual public works "+id)
		var snapshot:=f.snapshot()
		var g:=Game.new()
		check(g.restore(JSON.parse_string(JSON.stringify(snapshot))) and g.snapshot()==snapshot and g.council.direction(325)==id,"direction persists "+id)
		for row in [{"id":"bogus","day":325},{"id":id,"day":323},{"id":id,"day":326},{"id":id,"day":324.5},{"day":325},false]:
			var invalid:=snapshot.duplicate(true)
			invalid.council.industry=row
			check(not g.restore(invalid) and g.snapshot()==snapshot,"atomic rejection "+str(row))
		date(f,436)
		var other:="focus"+str((i+1)%4)
		blocked(f,other)
		date(f,437)
		blocked(f,action)
		c.act(f,other)
		check(c.direction(437)==c.TRACKS[(i+1)%4],"change after one year")
		check(c.direction(546)!="" and c.direction(547)=="","term ends, project survives")
		date(f,547)
		blocked(f,action)
		check(g.restore(f.snapshot()) and g.council.levels[plan]==1 and g.council.direction(547)=="","expired policy reload")
		c.act(f,"work0")
		c.act(f,"vote")
		check(c.wins==2 and c.direction(f.day)=="","new term requires fresh choice")
		c.act(f,action)
		check(c.direction(f.day)==id and g.restore(f.snapshot()),"renew after election")
	print("COUNCIL DIRECTION ",n," checks, ",bad," failures")
	quit(int(bad>0))
