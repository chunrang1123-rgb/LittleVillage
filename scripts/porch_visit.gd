extends "res://scripts/workplace.gd"
## Visitors can chat and explore. These rooms never start or settle paid work.
const Tales=preload("res://scripts/porch_stories.gd")
const VisitPlan=preload("res://scripts/porch_plan.gd")
const Villas:=[1,4,5,6,7,10,11,14,15,18,19]
var news:=""

func _init()->void:
	_plan=VisitPlan.new()

func door(town,i:int)->Vector2:
	if i==15: return town.SHOPS[3][1]
	if i==13:
		var b:Rect2=town.BLOCKERS.village[3]
		return District.entrance(Vector2(b.get_center().x,b.end.y))
	var row:Array=District.VILLAS[Villas[i]] if i<Villas.size() else town.TOWN_PROPS[2 if i==14 else i-11]
	return District.entrance(Vector2(row[1],row[2]))

func _change(next:String)->void:
	if next=="offer":
		_plan.talked=true
		_facing=foot.direction_to(_plan.guest)
		super._change("chat")
		return
	super._change(next)

func _approach()->void:
	var greeting:Vector2=_plan.service_point()
	if foot.distance_to(greeting)<14: _change("offer")
	else: _route=_plan.route(foot,greeting)

func _accept()->void:
	if mode=="walk": _approach()
	elif mode=="chat": _change("walk")

func _talk()->void:
	_accept()

func _draw()->void:
	if _farm==null or not visible: return
	var row:Array=Tales.ROOMS[site]
	var color:=Color(TINT[site])
	draw_rect(Rect2(0,0,640,360),INK.darkened(0.32))
	_plan.draw(self,foot,_facing,_moving,_phase,labels and mode=="walk",color)
	draw_rect(Rect2(0,0,640,34),color)
	draw_rect(Rect2(0,33,640,2),GOLD)
	line(row[0],16,23,190,17,Color.WHITE)
	line("장터 산책" if site==15 else "마을 쉼터" if site>=13 else "이웃집 마실",210,22,105,13,GOLD)
	var t:int=_farm.minute_of_day
	line("%02d:%02d     기력 %d     %d원"%[(t/60)%24,t%60,_farm.vitals.stamina,_farm.coins],315,22,202,13,CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc  "+("닫기" if mode=="chat" else "나가기"),color.darkened(0.25),CREAM,12)
	if mode=="walk":
		line("V  안내 끄기" if labels else "V  공간 안내",14,340,92,13,GOLD)
		line(_plan.hint(foot) if _route.is_empty() else "이웃에게 가는 중  ·  방향키로 멈추기",119,340,320,13,CREAM)
		_button(ACTION,"T   "+row[1]+" 만나기",GOLD,INK)
	else:
		var actor:String=["grandma","elder","customer","cook","customer","farmer","customer","market","smith","farmer","grandma","seeds","market","customer","elder","market"][site]
		Chat.panel(self,actor,row[1],news if news!="" else row[3]+"  "+row[4],room_time,false,"warm",209,room_time-said_at)
		_button(ACTION,"Enter   둘러보기",GOLD,INK)
