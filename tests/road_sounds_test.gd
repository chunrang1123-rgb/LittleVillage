extends SceneTree
const Road=preload("res://scripts/road_sounds.gd")
const HOME:=Vector2(385,165)
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func vehicle(kind:String,id:=0)->Dictionary:
	return {"kind":kind,"id":id,"speed":55.0,"pos":HOME-Vector2(33,10),"dir":Vector2.RIGHT,"action":""}

func run()->void:
	var node:=Road.new()
	root.add_child(node)
	var bike:=vehicle("bike")
	var car:=vehicle("car",1)
	var bus:=vehicle("bus",2)
	var fleet:=[bike,car,bus]
	var snapshot:=fleet.duplicate(true)
	node.cue("fuel")
	node.advance(1,HOME,fleet)
	check(node._index==0,"muted on creation")
	node.listen(true)
	node.advance(0.10,HOME,fleet)
	check(node._index==0,"short grace period on entering town")
	node.advance(0.40,HOME,fleet)
	check(node._index==1 and node._last=="bell","one voice at a crowded crossing")
	for frame in 2200: node.advance(1.0/60,HOME,fleet)
	check(node._index==1,"no repeated vehicle sounds while riding alongside")
	check(fleet==snapshot,"ambient sound never mutates traffic")
	node.advance(0.2,HOME,[])
	check(node._near.is_empty(),"departed vehicles forgotten")
	node.advance(1,HOME,fleet)
	check(node._index==2,"audible again after a separate trip")
	node.reset()
	for kind in ["pickup","tiller","oil","coop","mart","bus","taxi","kick","scooter","car","bike","unknown"]:
		var v:=vehicle(kind)
		var expected:String=Road.MOVING.get(kind,"")
		check(Road._event(v,HOME-v.pos)==expected,kind+" passing")
		v.speed=0
		check(Road._event(v,HOME-v.pos)=="",kind+" yielding")
		v.speed=51
		v.dir=Vector2.LEFT
		check(Road._event(v,HOME-v.pos)=="",kind+" moving away")
		v.dir=Vector2.RIGHT
		check(Road._event(v,Vector2(0,128))=="",kind+" on the next street")
	bus.speed=0
	bus.action="승하차"
	node.advance(0.5,HOME,[car,bus])
	check(node._last=="bus" and node._index==1,"passengers boarding take priority")
	node.advance(30,HOME,[bus])
	check(node._index==1,"bus chime once per stop")
	var truck:=vehicle("mart",4)
	truck.speed=0
	truck.action="마트 상차"
	node.advance(1,HOME,[truck])
	check(node._index==1,"no package noise for parked delivery truck")
	truck.action="장터 배달"
	node.advance(1,HOME,[truck])
	check(node._last=="parcel" and node._index==2,"package delivered")
	node.advance(1,HOME,[bike])
	check(node._index==2,"quiet interval")
	node.advance(7,HOME,[bike])
	check(node._index==2,"suppressed cues aren't deferred")
	node.advance(3,HOME,[])
	node.advance(0.2,HOME,[bike])
	node.advance(4,HOME,[vehicle("bike",12)])
	check(node._index==3,"bike bell cooldown across bicycles")
	node.advance(1.0,HOME,[])
	node.advance(500.0,HOME,[bike,truck,car,bus])
	check(node._index==4,"no backlog after time jump")
	node.listen(false)
	var previous:=node._time
	node.advance(20,HOME,[bike])
	node.cue("checkout")
	check(node._index==4 and node._time==previous,"muting pauses transient clock")
	node.listen(true)
	node.reset()
	for dt in [NAN,INF,-1.0,0.0]:
		node.advance(dt,HOME,[car])
	node.advance(0.8,Vector2(NAN,0),[bike])
	node.cue("unknown")
	check(node._time==0.0 and node._index==0,"invalid input ignored")
	var far:=[]
	for j in 256:
		var v:=vehicle("scooter",j)
		v.pos=HOME+Vector2(300.0+j*13.0,0)
		far.append(v)
	for j in 240: node.advance(1.0/60,HOME,far)
	check(node._near.is_empty() and node._index==0,"distant traffic never fills the cache")
	for key in ["fuel","parcel","checkout","motor","bell"]:
		var count:=node._index
		node.cue(key)
		node.cue(key)
		check(node._index==count+1 and node._last==key,key+" one player action")
		if node._direct!=null:
			check(node._direct.playing,key+" voice enabled")
			node.listen(false)
			check(not node._direct.playing and not node._road.playing,"mute silences both channels")
			node.listen(true)
		node.advance(0.36,HOME,[])
	node.reset()
	check(node._near.is_empty() and node._ready_at.is_empty() and node._index==0,"region transitions reset ambience")
	node.queue_free()
	await process_frame
	pcm()
	print("ROAD SOUNDS ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func pcm()->void:
	check(Road.sound("unknown")==null,"no fabricated clips")
	var seen:={}
	for id in Road.LENGTH:
		var clip:=Road.sound(id)
		check(clip!=null and clip==Road.sound(id),id+" cache")
		if clip==null: continue
		var rate:=11025 if id in ["car","truck","scooter"] else 22050
		check(clip.mix_rate==rate and clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo,id+" mono PCM")
		check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and absf(clip.get_length()-Road.LENGTH[id])<0.001,id+" short one-shot")
		var data:=clip.data
		check(data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0,id+" no discontinuity at either end")
		var peak:=0
		var mean:=0.0
		for i in range(0,data.size(),2):
			var s:=data.decode_s16(i)
			peak=maxi(peak,absi(s))
			mean+=s
		check(absf(mean*2/data.size())<32.0,id+" limited DC")
		check(peak>=14000 and peak<15000 and Road.DB[id]<=-12.0,id+" headroom")
		var code:=hash(data)
		check(not seen.has(code),id+" unique timbre")
		seen[code]=true
		if id not in ["car","truck","scooter"]: continue
		var right:=Road.sound(id,1)
		var left:=Road.sound(id,-1)
		check(right.stereo and left.stereo and right.get_length()==left.get_length(),id+" stereo duration")
		var a:=right.data
		var b:=left.data
		var mirrored:=true
		var start_energy:=0
		var end_energy:=0
		for j in range(0,a.size(),4):
			var l:=a.decode_s16(j)
			var r:=a.decode_s16(j+2)
			if l!=b.decode_s16(j+2) or r!=b.decode_s16(j) or maxi(absi(l),absi(r))>=15000: mirrored=false
			if j<a.size()/2: start_energy+=absi(l)-absi(r)
			else: end_energy+=absi(l)-absi(r)
		check(mirrored and start_energy>0 and end_energy<0,id+" pass follows vehicle direction")
