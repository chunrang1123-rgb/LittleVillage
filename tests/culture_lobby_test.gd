extends SceneTree
const Lobby=preload("res://scripts/culture_lobby.gd")
const Farm=preload("res://scripts/game_state.gd")
var c:=Lobby.new()
var farm:=Farm.new()
var checks:=0
var errors:=0
var plays:=0
var exits:=0

func _initialize()->void:
	run.call_deferred()

func verify(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<20: push_error("culture lobby %d %s at %s"%[c.room,what,c.foot])

func keyboard(k:Key,down:=true)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func tap(k:Key)->void:
	keyboard(k)
	keyboard(k,false)

func click(pos:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=c.get_global_transform_with_canvas()*pos
		e.pressed=down
		root.push_input(e,true)

func walk()->void:
	for tick in 160:
		if not c.visible or c._route.is_empty():break
		c._process(0.03)
		if c.visible: verify(c._plan.free_at(c.foot),"walk through furniture")

func floor_check()->void:
	var hall=c._plan
	verify(hall.free_at(c.START) and hall.free_at(c.counter),"main path")
	verify(not hall.free_at(c.counter-Vector2(0,36)),"desk")
	verify(not hall.free_at(Vector2(5,166)),"west wall")
	for obj in hall.furniture:
		verify(not hall.free_at(Vector2(obj[1],obj[2])),"prop is solid")
	for side in [-1,1]:
		if not c._neighbor(side): continue
		var target:=c._stair(side)
		verify(hall.free_at(target),"stair landing")
		for start in [Vector2(160,204),Vector2(320,204),Vector2(480,204)]:
			var steps:Array[Vector2]=hall.to_stairs(start,target)
			verify(not steps.is_empty() and steps.back()==target,"stair route")
	for x in range(110,531,35):
		var start:=Vector2(x,200)
		var route:Array[Vector2]=hall.route(start,c.counter)
		verify(not route.is_empty() and route.back()==c.counter,"cross aisle")

func run()->void:
	root.add_child(c)
	c.set_process(false)
	c.play.connect(func():plays+=1)
	c.closed.connect(func():exits+=1)
	farm.minute_of_day=780
	var before:=[farm.coins,farm.minute_of_day,farm.vitals.stamina]
	for bad in [-1,8,100]:
		c.open_view(farm,bad,false)
		verify(not c.visible,"invalid id")
	var count:=0
	for i in 8:
		c.open_view(farm,i,false)
		verify(c.visible and c.level==1 and c.foot==c.START,"spawn")
		tap(KEY_V)
		verify(c.labels,"key guide")
		tap(KEY_V)
		keyboard(KEY_A)
		for f in 9: c._process(0.05)
		keyboard(KEY_A,false)
		verify(c.foot.x<300,"walk")
		var first:=plays
		tap(KEY_E)
		walk()
		verify(not c.visible and plays==first+1,"main activity")
		for n in range(c.LOW[i],c.HIGH[i]+1):
			if n==0:continue
			count+=1
			c.open_view(farm,i,false)
			var moves:=0
			while c.level!=n and moves<3:
				tap(KEY_R if n>1 else KEY_Q)
				walk()
				moves+=1
			verify(c.level==n,"keyboard stair access")
			verify(c._plan.guests,"day visitors")
			floor_check()
			await process_frame
			if n!=1 and i<6:
				var side:=-1 if n>1 else 1
				var dest:=c._neighbor(side)
				tap(KEY_E)
				walk()
				verify(c.level==dest,"return via nearby stairs")
				click(c._stair(-side)-Vector2(0,53))
				walk()
				verify(c.level==n,"click stairs")
				click(c.counter-Vector2(0,50))
				walk()
				verify(c.visible and c._exhibit.get(c.room,-1)==0,"exhibit")
				for next in [1,2,0]:
					tap(KEY_E)
					verify(c._exhibit.get(c.room,-1)==next and not c._announcement.is_empty(),"cycle exhibit")
				await process_frame
			first=plays
			tap(KEY_T)
			walk()
			verify(plays==first+1 and not c.visible,"shortcut")
			verify(c.activity==(i if i<6 else (5 if i==6 else 8)+n),"activity identity")
			c.close_view()
		var last:=exits
		c.open_view(farm,i,false)
		c._keys.clear()
		tap(KEY_E)
		c._process(0.03)
		keyboard(KEY_D)
		c._process(0.03)
		keyboard(KEY_D,false)
		verify(c._route.is_empty(),"manual interrupt")
		tap(KEY_ESCAPE)
		verify(not c.visible and exits==last+1,"Esc exit")
		farm.minute_of_day=1270
		c.open_view(farm,i,false)
		verify(not c._plan.guests,"quiet night")
		await process_frame
		keyboard(KEY_S)
		for f in 4: c._process(0.05)
		keyboard(KEY_S,false)
		verify(not c.visible and exits==last+2,"door exit")
		farm.minute_of_day=780
	verify(count==18,"room count")
	verify(exits==16 and plays==26,"no duplicate signals")
	verify(before==[farm.coins,farm.minute_of_day,farm.vitals.stamina],"no skill or clock charges")
	c.queue_free()
	await process_frame
	Lobby.Art.clear_cache()
	print("CULTURE_LOBBY ",count," floors ",checks," checks ",errors," failed")
	quit(int(errors!=0))
