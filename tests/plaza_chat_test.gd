extends "res://tests/shore_access_test.gd"
const Chat=preload("res://scripts/village_chat.gd")
const Square=preload("res://scripts/spring_square.gd")
const Plan=preload("res://scripts/room_plan.gd")
const Farm=preload("res://scripts/game_state.gd")

func run()->void:
	var path:="user://solnae_walk_%d_"%OS.get_process_id()
	world=Main.instantiate()
	world.options_path=path+"options.cfg"
	world.manual_path=path+"manual.json"
	world.night_path=path+"auto.json"
	root.add_child(world)
	world.set_physics_process(false)
	world.title_screen.hide()
	world.music.stop()
	town=world.regions
	town.listen(false)
	farm=world.state
	farm.start_farm()
	farm.guardians.choose("hyeonmu",1)
	farm.companion.adopt("cat")
	farm.minute_of_day=631
	world._refresh_land()
	var legacy:Dictionary=farm.snapshot()
	town.open_region(farm,"village")
	for zoom in [.5,.67,1.2]:
		town.lens=zoom
		town._zoom=zoom
		for p in [District.TOWN.position,District.TOWN.end,Square.CENTER]:
			town.avatar=p
			town.view=town.sight()
			var canvas:Rect2=town.scenery_bounds()
			check(District.TOWN.grow(.1).encloses(canvas) and canvas.encloses(town.view),"safe expanded camera")
	for p in [town.GATES.village[0][1],Vector2(800,96),District.entrance(District.public_foot(0)),District.entrance(District.public_foot(5))]:
		town.avatar=p
		tap(KEY_M)
		check(town.guide.visible,"open map")
		tap(KEY_J)
		check(town.guide.strolling and not town.suspended,"start a real walk")
		for j in 450:
			if not town.guide.strolling:break
			town.guide.step_walk(86,.07)
		check(town.Alley.at_water(town.avatar) and not town.blocked(town.avatar),"arrival from "+str(p)+" at "+str(town.avatar))
	check(town.blocked(Square.CENTER),"fountain collision")
	town.avatar=Square.CENTER+Vector2(0,25)
	farm.fields.water=0
	tap(KEY_E)
	check(farm.fields.water==farm.can_capacity() and farm.coins==legacy.coins,"spring refill")
	for p in Square.BENCHES:
		town.avatar=p+Vector2(0,10)
		var minute:int=farm.minute_of_day
		tap(KEY_B)
		check(town.pause_seat.sitting and town.pause_seat.foot==p and farm.minute_of_day==minute+10,"rest on both seats")
		tap(KEY_UP)
		check(not town.pause_seat.sitting,"leave bench")
	town._process(0.2)
	for who in town.residents():
		if who.id!="spring_0":continue
		for key in [KEY_1,KEY_2]:
			town.avatar=who.pos+Vector2(16,9)
			tap(KEY_T)
			check(town.chat.name_tag==who.name and town.chat.turn==0,"talk to spring keeper")
			var data:Dictionary=farm.snapshot()
			tap(key)
			check(town.chat.turn==1 and town.browsing(),"follow-up selected")
			town._process(12)
			check(town.chat.turn==1,"take time reading")
			tap(KEY_ENTER)
			check(town.chat.turn==2 and town.chat.topic==int(key==KEY_2),"reply to selected topic")
			tap(KEY_ENTER)
			check(not town.browsing() and town.chat.name_tag=="" and farm.snapshot()==data,"no duplicate training or gift")
		tap(KEY_T)
		tap(KEY_2)
		tap(KEY_ESCAPE)
		check(town.visible and not town.browsing(),"cancel follow-up")
		tap(KEY_T)
		tap(KEY_LEFT)
		check(town.chat.name_tag=="","walk away")
		visits+=1
	check(visits==1,"keeper present")
	for index in 17:
		town._enter_work(index)
		var room=town.workplace
		room.foot=room._plan.guest+Vector2(0,-29)
		tap(KEY_T)
		check(room.mode=="chat" and room.reply==0,"guest available")
		tap(KEY_1)
		tap(KEY_1)
		check(room.reply==2 and not farm.jobs.active(),"local anecdote "+str(index))
		tap(KEY_ENTER)
		check(room.mode=="walk","quick goodbye")
		tap(KEY_ESCAPE)
		check(not room.visible and not town.suspended,"exit")
		var guest:Array=Plan.GUESTS[index]
		for words in [guest[2]+"  "+guest[3]]+Chat.INSIDE[index]:
			check(Chat.fold_text(room._font,words,10,381).size()<=2,"text fits")
	for key in Chat.TOPICS:
		for line in Chat.TOPICS[key]:
			check(Chat.fold_text(town._font,line,15,381).size()<=3,"fits "+str(key))
	for day in [1,29,57,85]:
		farm.day=day
		for minute in range(360,1390,11):
			farm.minute_of_day=minute
			for who in town.Alley.people(farm):
				check(not town.blocked(who.pos),"neighbour clear of railing")
	for season in 4:
		farm.day=1+season*28
		farm.minute_of_day=602
		town._memo_area=""
		var destination:int=Chat.NEWS[season][0]
		for person in town.residents():
			if person.id=="spring_1":town.avatar=person.pos+Vector2(0,12)
		tap(KEY_T)
		tap(KEY_2)
		tap(KEY_ENTER)
		check(town.chat.story==season,"seasonal street gossip")
		tap(KEY_J)
		check(town.guide.strolling and not town.browsing(),"invitation to walk")
		for j in 140:
			if not town.guide.strolling:break
			town.guide.step_walk(86,.05)
		check(town._porch_site()==destination,"news destination "+str(town.avatar))
		if town._porch_site()!=destination:continue
		tap(KEY_F)
		check(town.porch_visit.visible and town.porch_visit.news==Chat.NEWS[season][3],"related visit")
		tap(KEY_ESCAPE)
		town.close_region()
		town.open_region(farm,"village")
		check(town.chat.story<0,"new visit reset")
	var restored=Farm.new()
	check(restored.restore(legacy) and restored.snapshot()==legacy,"no new save fields")
	town.close_region()
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("마중샘 ",checks," checks, ",errors," failures")
	quit(int(errors>0))
