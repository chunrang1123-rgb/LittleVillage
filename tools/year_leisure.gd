extends RefCounted
## Real mouse and key events. The small ring is visible only in the recording.
const D=preload("res://scripts/district.gd")
const Cursor=preload("res://tools/year_sport.gd")
func play(r,id:int)->void:
	if not r.area.open_region(r.farm,"village"):
		r.verify(false,"마을에 들어가기")
		return
	var c=r.area.leisure
	var cursor:=Cursor.new()
	r.place(D.entrance(D.ARTS[id])+Vector2(67,3))
	await r.wait_frames(6)
	await r.walk(KEY_LEFT,11)
	await r.wait_frames(7)
	await r.press(KEY_F,23)
	r.verify(c.visible and c.site==id,D.VENUES[id])
	if c.visible and c.site==id:
		cursor.attach(r)
		await r.press(KEY_ENTER)
		var game=c.pastimes
		match id:
			0:
				await r.wait_frames(8)
				var profile:=[36,42,57,69,74,71,62,51,38]
				var start:=Vector2(356,74)
				await cursor.glide(r,start,6)
				cursor.mouse(r,start,1)
				for j in range(1,9):
					await cursor.glide(r,Vector2(320+profile[j-1],74+17*j),2)
					await cursor.glide(r,Vector2(320+profile[j],74+17*j),4)
				cursor.mouse(r,Vector2(358,210),0)
				await r.wait_frames(9)
				r.verify(game.fit()>92,"물레에서 빚은 달항아리")
				await r.press(KEY_ENTER,6)
				for index in [1,1,2]:
					var slot:Vector2=c._slot(index).get_center()
					await cursor.glide(r,slot,8)
					cursor.mouse(r,slot,1)
					await r.wait_frames(2)
					cursor.mouse(r,slot,0)
					await r.wait_frames(9)
				r.verify(c._choice==[1,1,2],"비취빛 매화와 팥빛 테두리")
			1:
				await r.wait_frames(60)
				for k in c._pattern():await r.press(KEY_1+k,7)
				r.verify(c.progress==6,"장단 여섯 번")
			2:
				await r.wait_frames(68)
				await r.press(KEY_2,80)
				r.verify(c._target==1,"영화 속 여름 계곡")
			5:
				await r.press(KEY_1,22)
				for i in 3:await r.press(KEY_ENTER,21)
				r.verify(c.progress==3,"설화 한 권")
			3:
				for i in 12:
					for f in 36:
						if c.elapsed>=game.beat(c,i)-0.04:break
						await r.wait_frames(1)
					var k:int=game.KEYS[game.LANES[i]]
					r.key(k,true)
					await r.wait_frames(10 if i%3==2 else 2)
					r.key(k,false)
				await r.wait_frames(11)
				r.verify(c.points==12,"고갯길 작은 노래 완곡")
			4:
				cursor.mouse(r,Vector2(500,154))
				for i in 10:
					for f in 19:
						if c.elapsed>=c.TURN*i+0.09:break
						await r.wait_frames(1)
					var target:Vector2=game.center(game.hole(c,i))
					await cursor.glide(r,target,6,15)
					cursor.mouse(r,target,1)
					await r.wait_frames(2)
					cursor.mouse(r,target,0)
				await r.wait_frames(8)
				r.verify(c.points==10,"감자밭 다람쥐 피하기")
		cursor.detach()
		r.verify(c.mode=="done","마친 체험 "+D.VENUES[id])
		await r.wait_frames(22)
		await r.press(KEY_ESCAPE,6)
	if r.area.visible:await r.press(KEY_ESCAPE,3)
	r.verify(not r.area.visible and not c.visible,"마을에서 돌아오기")
