extends "res://tools/record_year.gd"
## Three days of actual key input. Fast-forward the days between seasons.
var bank

func encounter(day:int,id:int)->void:
	date(day,584 if id!=2 else 1021)
	await press(KEY_F6,13)
	await press(KEY_M,20)
	verify(bank.visible and bank.mode==bank.PICK,"논둑 수첩")
	await press(KEY_1+id,8)
	verify(bank.idx==id and bank.available(),bank.Record.NAMES[id]+" 만나기")
	await press(KEY_SPACE,8)
	match id:
		0:
			for n in 3:
				await wait_frames(6)
				await press([KEY_LEFT,KEY_UP,KEY_RIGHT][bank.target_pad()],14)
		1:
			var sign_:=0
			for i in 100:
				if bank.band:break
				var x:float=bank.fish().x-bank.net
				var a:=0 if absf(x)<11 else 1 if x>0 else -1
				if a!=sign_:
					if sign_!=0:key(KEY_LEFT if sign_<0 else KEY_RIGHT,false)
					if a!=0:key(KEY_LEFT if a<0 else KEY_RIGHT,true)
					sign_=a
				await process_frame
			if sign_!=0:key(KEY_LEFT if sign_<0 else KEY_RIGHT,false)
			verify(bank.band,"뜰채에 들어온 미꾸라지")
			await wait_frames(12)
			await press(KEY_SPACE,4)
		2:
			await wait_frames(29)
			key(KEY_SPACE,true)
			for i in 70:
				if bank.focus>=.99 and absf(bank.jumper().x-320)<25:break
				await process_frame
			key(KEY_SPACE,false)
			await wait_frames(5)
	verify(bank.mode==bank.CAUGHT and bank.journal.total()==id,"잠시 관찰")
	await wait_frames(29)
	await press(KEY_SPACE,29)
	verify(bank.mode==bank.FREE and bank.journal.total()==id+1,"돌려보내고 수첩에 적기")
	await press(KEY_SPACE,26 if id==2 else 10)
	await press(KEY_ESCAPE,3)
	await press(KEY_ESCAPE,3)
	verify(not world._modal_open(),"농장으로")

func run()->void:
	seed(3856)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	bank=world.paddy_view.marsh
	await encounter(14,0)
	await encounter(35,1)
	await encounter(65,2)
	var saved:=Farm.new()
	verify(saved.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and saved.paddy.marsh.first==[14,35,65],"세 계절에 만난 논둑 친구들")
	await finish()
