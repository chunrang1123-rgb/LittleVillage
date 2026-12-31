extends SceneTree
## Daily independent departure fixtures. Keep one real ticket budget, fuel
## gauge and subsidy ledger across the 1,120 calendar dates.
const District=preload("res://scripts/district.gd")
const Light=preload("res://scripts/seasonal_light.gd")
const Civic=preload("res://scripts/civic_service.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var f:=preload("res://scripts/game_state.gd").new()
var town:=preload("res://scripts/region_map.gd").new()
var checks:=0
var errors:=0
var lines:={"bus":{},"taxi":{}}
var costs:={"bus":0,"taxi":0,"fuel":0,"charge":0}
var free_buses:=0
var rides:=0
var samples:=0
var fleet:={}
var walks:={}
var offices:=0
var denied:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<=8:printerr("Day ",f.day," ",label)

func ticket(mode:String,a:int,b:int,discount:bool)->void:
	var ride:=town.transport
	town.avatar=ride._dist(a)
	ride.open_view(town,mode)
	var fare:=ride.ticket(b)
	var dest:=ride._dist(b)
	var full:=40+ceili(town.avatar.distance_to(dest)/93)
	var cost:=(0 if f.day%5==0 and b==1 else 15) if mode=="bus" else (ceili(full*0.5) if discount else full)
	var old:=f.coins
	var clock:=f.minute_of_day
	check(fare[2]=="" and fare[0]==cost and fare[3]==discount,mode+" fare")
	ride._board(b)
	check(ride.page=="trip" and ride.route.size()>=2 and town.avatar==dest,mode+" arrival")
	check(f.minute_of_day==clock+fare[1] and f.coins==old-cost and f.coins>=0,mode+" settlement")
	if ride.page=="trip":
		lines[mode][Vector2i(a,b)]=true
		rides+=1
		costs[mode]+=old-f.coins
		if mode=="bus" and cost==0:free_buses+=1
	ride.close_view()
	town.suspended=false

func service(day:int)->void:
	var src:=day%5
	var i:=day%6
	var target:=District.entrance(District.public_foot(i))
	town.avatar=District.STOPS[src]
	var reached:=town.guide.track(town,-1,District.OFFICES[i],target)
	var path:=town.guide.route
	check(reached and not path.is_empty() and not town.blocked(target),"access "+District.OFFICES[i])
	if not path.is_empty():
		town.avatar=path[-1]
		check(town._office()==i,"entrance "+District.OFFICES[i])
		walks[Vector2i(src,i)]=true
	town.guide.reset()
	for m in [539,540,959,960,1079,1080,30]:
		f.minute_of_day=m
		check(Civic.is_open(f,i)==(i>=3 or (m>=540 and m<(960 if i==2 else 1080))),"office hours")
		offices+=1

func fuel(k:int)->void:
	var v=f.travel
	var kind:String=v.MODES[k%5]
	var old:=f.coins
	var gas:int=v.fuel
	var battery:int=v.charge
	v.spend(kind,340.0+k%150)
	check(v.fuel>=0 and v.charge>=0 and (v.fuel<gas)==(k%5>=2) and (v.charge<battery)==(kind=="kick"),"fuel pools")
	var electric:=kind=="kick"
	var cost:=ceili((v.BATTERY-v.charge)/250.0) if electric else ceili((v.CAP-v.fuel)/100.0)
	v.refill(f,electric)
	v.refill(f,electric)
	check(f.coins==old-cost and f.coins>=0 and v.quote(electric)==0,"refill")
	costs["charge" if electric else "fuel"]+=old-f.coins

func limits()->void:
	var money:=f.coins
	var ride:=town.transport
	for kind in ["bus","taxi"]:
		for poor in [false,true]:
			town.avatar=District.STOPS[0]
			f.minute_of_day=600 if poor else (1260 if kind=="bus" else 119)
			f.coins=0 if poor else money
			var before:=f.coins
			ride.open_view(town,kind)
			ride._board(2)
			check(ride.page==kind and town.avatar==District.STOPS[0] and f.coins==before and ride.note!="","expected denial")
			denied+=1
			ride.close_view()
			town.suspended=false
	f.coins=money

func run()->void:
	root.add_child(town)
	f.start_farm()
	f.coins=500000
	town.open_region(f,"village")
	var lo:=1440
	var hi:=0
	for k in 1120:
		f.day=k+1
		var duration:=Light.daylight_minutes(f.day)
		lo=mini(lo,duration)
		hi=maxi(hi,duration)
		check(Light.sun_times(f.day)==Light.sun_times(k%112+1) and Light.darkness(f.day,720)==0.0 and Light.darkness(f.day,0)==1.0,"daylight")
		service(k)
		if k%28==0:limits()
		f.minute_of_day=600
		ticket("bus",k%5,(k+1+(k/5)%4)%5,false)
		var dst:=(k+1+(k/9)%8)%9
		ticket("taxi",k%9,dst,true)
		ticket("taxi",dst,k%9,false)
		fuel(k)
		town.traffic.advance(0.10,f,town.avatar,[])
		for v in town.traffic.vehicles:
			check(v.pos.is_finite() and v.speed>=0,"vehicle")
			fleet[v.kind]=true
			samples+=1
	check(fleet.size()==11 and walks.size()==30 and lines.bus.size()==20 and lines.taxi.size()==72,"route coverage")
	check(lo==570 and hi==880 and f.coins==500000-costs.bus-costs.taxi-costs.fuel-costs.charge,"final totals")
	print("ROUTES days=",f.day," rides=",rides," pairs=",lines.bus.size(),"/",lines.taxi.size()," denied=",denied," market free=",free_buses," costs=",costs," walks=",walks.size()," hours=",offices," traffic=",samples," kinds=",fleet.size()," daylight=",lo,"..",hi," checks=",checks," failures=",errors)
	town.free()
	Art.clear_cache()
	quit(int(errors>0))

func _initialize()->void:
	run.call_deferred()
