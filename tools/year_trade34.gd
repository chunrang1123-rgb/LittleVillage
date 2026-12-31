extends RefCounted
## Village stops for the farm film. Movements off camera cut to the street,
## purchases and sales are all verified through the normal shop controls.
func _visit(r,n:int)->bool:
	var a=r.area
	if not a.open_region(r.farm,"village"):return false
	r.place(a.SHOPS[n][1]+Vector2(0,63))
	await r.wait_frames(5)
	for j in 17:
		if a.avatar.distance_to(a.SHOPS[n][1])<14:break
		r.key(KEY_UP,true)
		await r.wait_frames(1)
	r.key(KEY_UP,false)
	await r.wait_frames(6)
	await r.press(KEY_E,15)
	r.verify(a.trade.active(a) and a.serves(r.farm,[a.SHOPS[n][2]]),"마을 가게에 도착 "+str(n))
	return a.trade.active(a)

func _trade(r,id:String,amount:int)->void:
	var a=r.area
	var t=a.trade
	var f=r.farm
	var idx:int=t.stock(a).find(id)
	r.verify(idx>=0,"거래 품목 "+id)
	if idx<0:return
	for j in 100:
		if t.index==idx:break
		await r.press(KEY_DOWN if t.index<idx else KEY_UP,3)
	var before:int=f.coins
	var grade:int=f.tool_grade
	var stock:int=f.item_count(id)
	var n:int=stock if amount<0 else amount
	if amount<0:await r.press(KEY_END,6)
	else:
		for i in range(amount-1):await r.press(KEY_RIGHT,5)
	await r.press(KEY_ENTER,10)
	r.verify(f.coins==before,"확인 전 유지")
	await r.press(KEY_ENTER,18)
	if id=="new_grade":r.verify(f.tool_grade==grade+1 and f.coins<before,"호미·낫·물조리개 개량")
	elif t.selling:r.verify(f.item_count(id)==stock-n and f.coins>before,"판매 "+id)
	else:r.verify(f.item_count(id)==stock+n and f.coins<before,"구매 "+id)

func _leave(r)->void:
	await r.press(KEY_ESCAPE,7)
	await r.press(KEY_ESCAPE,3)
	r.verify(not r.area.visible,"마을 거래 마치기")

func play(r,first:=true)->void:
	if not await _visit(r,0):return
	await r.press(KEY_TAB,8)
	for id in ["carrot","wood"]:
		if r.farm.item_count(id)>0:await _trade(r,id,-1)
	await r.press(KEY_TAB,5)
	if first:await _trade(r,"fruit_sapling",1)
	await _trade(r,"carrot_seed",2)
	await _leave(r)

func forge(r)->void:
	if not await _visit(r,1):return
	var f=r.farm
	if f.tool_grade<3 and f.coins>=f.grade_cost(true):await _trade(r,"new_grade",1)
	if f.item_count("saw")==0 and f.coins>=1400:await _trade(r,"saw",1)
	elif f.item_count("irrigator")==0 and f.coins>=1000:await _trade(r,"irrigator",1)
	else:await _trade(r,"feed",1)
	await _leave(r)
