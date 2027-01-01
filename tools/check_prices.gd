extends SceneTree
## A reproducible balancing report. No saves, scene changes or input playback.
const Game = preload("res://scripts/game_state.gd")
const Rates = preload("res://scripts/market_rates.gd")
const FARMS := 20
const DAYS := 1120
const WATCH := ["carrot","potato","onion","apple","fish_red_bream"]

func _initialize()->void:
	var f:=Game.new()
	f.start_farm()
	var base:=f.base_prices()
	var stats:={}
	var phases:={}
	for id in WATCH:
		stats[id]={"sum":0.0,"squares":0.0,"under":0,"doubles":0}
	for i in FARMS:
		f.fields.seed=1+i*412883
		for d in range(1,DAYS+1):
			f.day=d
			var notes:=[Rates.news(f,d,true),Rates.news(f,d,false)]
			for note in notes:
				if d==note.onset:phases[note.phase]=int(phases.get(note.phase,0))+1
			for id in WATCH:
				var unit:int=Rates.quote(f,id,d,base[id],notes).unit
				var row:Dictionary=stats[id]
				row.sum+=unit
				row.under+=int(unit<Game.CROPS.get(id,{}).get("seed_price",0))
				row.doubles+=int(unit>=2*int(base[id]))
				row.squares+=unit*unit
	print(FARMS," farms / ",FARMS*DAYS," days ",phases)
	for id in WATCH:
		var row:Dictionary=stats[id]
		var avg:float=row.sum/(FARMS*DAYS)
		var cv:=sqrt(row.squares/(FARMS*DAYS)-avg*avg)/avg
		print(id," avg ",snappedf(avg,.01)," cv ",snappedf(cv,.001)," days below seed ",row.under," days double ",row.doubles)
	quit()
