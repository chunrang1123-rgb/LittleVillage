extends SceneTree
## Reproducible field pacing probe. Each route starts a new save.
## Shortest trap-free walks, no attacks or healing during the walk.
## Run the clock and enemy AI at 15 ticks per second. Return home
## every ten floors, on defeat, or at bedtime, and use the last lift.
const State=preload("res://scripts/game_state.gd")
var f
var m
var hits:=0
var steps:=0
var seconds:=0.0
var failed:=0
var pause:=0
var attentive:=false
var dodges:=0

func advance(ticks:int)->void:
	for tick in ticks:
		var before:int=m.hp
		var day:int=f.day
		m.advance_field(1.0/15)
		if m.hp<before:hits+=1
		f.tick(1.0/15)
		seconds+=1.0/15
		if day!=f.day:m.end()
		if m.exited:return

func walk(code:String)->bool:
	var queue:=[m.pos]
	var prev:={m.pos:m.pos}
	var k:=0
	while k<queue.size():
		var p:Vector2i=queue[k]
		k+=1
		if m.tile(p)==code:
			var route:Array=[]
			while p!=m.pos:
				route.push_front(p-prev[p])
				p=prev[p]
			for delta in route:
				if attentive:
					# Let an incoming missile pass before crossing its target.
					for mob in m.mobs:
						if mob.volley and mob.charge>0 and mob.charge<0.36 and mob.aim==m.pos+delta:
							advance(ceili(mob.charge*15))
							dodges+=1
							if m.exited:return false
				m.move(delta)
				steps+=1
				advance(2)
				if m.exited:return false
			return true
		for delta in m.STEPS:
			var next:Vector2i=p+delta
			if prev.has(next) or m.tile(next) in ["#","T"]:continue
			prev[next]=p
			queue.append(next)
	return false

func journey(sky:bool,delay:int)->void:
	f=State.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("dog")
	m=f.mine
	hits=0
	steps=0
	dodges=0
	seconds=0
	pause=delay
	var rests:=0
	var deaths:=0
	for run in 25:
		if m.exited:
			if run>0:
				if m.hp==0:deaths+=1
				f.sleep_until_morning()
				rests+=1
			var index:int=m.limit(sky)
			m.begin(f)
			if index>0 or sky:m.transfer(index,sky)
		for stage in 10:
			if m.special() and not m.conquered():
				for i in 2:
					if not walk(m.rare_symbol()):break
					advance(pause)
					m.act(f)
					advance(pause)
			if m.exited:break
			if not walk("Z" if m.floor_index==98 else "D"):break
			advance(6)
			m.act(f)
			if m.crowns!=0:break
		m.end()
		if m.crowns!=0:break
	print("PACE ",sky," dodges=",dodges," wait=",delay," hits=",hits," defeats=",deaths," steps=",steps," stops=",rests," seconds=",roundi(seconds)," reached=",m.limit(sky)+1," seals=",m.seals(sky))
	if m.crowns==0:failed+=1

func _initialize()->void:
	for up in [false,true]:
		for aware in [false,true]:
			attentive=aware
			for delay in [4,12]:journey(up,delay)
	quit(int(failed>0))
