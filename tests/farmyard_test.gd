extends SceneTree
## XDG_DATA_HOME=/tmp/yqa godot --headless --script res://tests/farmyard_test.gd
const Farm=preload("res://scripts/game_state.gd")
const Yard=preload("res://scripts/farmyard.gd")
const Art=preload("res://scripts/farmyard_art.gd")
const P:=Vector2(75,498)
var checks:=0
var failures:=0

class Brush:
	var lines:=0
	var lights:=0
	var scale:=Vector2.ONE
	func draw_rect(_r:Rect2,_c:Color)->void:lines+=1
	func draw_line(_p:Vector2,_q:Vector2,_c:Color,_w:float)->void:lines+=1
	func draw_circle(_p:Vector2,_r:float,_c:Color)->void:lights+=1
	func draw_set_transform(_p:Vector2,_a:float,s:Vector2)->void:scale=s

func check(test:bool,label:String)->void:
	checks+=1
	if not test:
		printerr("FAIL ",label)
		failures+=1

func paving(f)->void:
	var y:=Yard.new()
	f.coins=130
	check(y.speed(P)==1.0 and y.at(P)=="","흙바닥")
	for index in 4:
		var id:String=Yard.PATHS[index]
		check(y.act(f,P+Vector2(10,-4),id)=="" and y.speed(P)==Yard.SPEED[index] and y.cells()==[P],"포장 "+id)
		check(f.coins==130-Yard.PRICES[index] and y.stock(id)==0 and y.snapshot().spares.is_empty(),"차액 적용")
		check(y.act(f,P,id)!="","중복 시공 거절")
	var same:=y.snapshot()
	check(y.act(f,P,"lamp")!="" and y.snapshot()==same and f.coins==0,"교체 비용 부족")
	check(y.overlaps(Rect2(P,Vector2.ONE)) and not y.overlaps(Rect2(P,Vector2.ONE),false),"길 제외 검사")
	check(not y.overlaps(Rect2(P+Vector2(12,0),Vector2.ONE)),"경계선 접촉 허용")
	check(y.act(f,P,"")=="" and y.stock("concrete")==1 and y.speed(P)==1.0,"길 걷기")
	f.coins=15
	check(y.act(f,P,"wood")=="" and y.act(f,P,"concrete")=="" and y.stock("wood")==1 and f.coins==0,"차액 없이 보관품 교체")
	check(y.act(f,P+Vector2(24,0),"wood")=="" and y.stock("wood")==0 and y.stock("concrete")==0,"옮겨 놓기")
	check(Art.mask_for(y,P,"concrete")==2 and Art.mask_for(y,P+Vector2(24,0),"wood")==1,"서로 다른 길 연결")
	check(y.speed(P+Vector2(10,0))==1.28 and y.speed(P+Vector2(14,0))==1.1,"보행자 접지")
	check(y.act(f,P,"dirt")=="" and y.act(f,P,"")=="" and y.stock("dirt")==0 and y.stock("concrete")==1,"무료 길 회수")

func barriers(f)->void:
	var y:=Yard.new()
	f.coins=50000
	var ring:=[]
	for x in range(-2,3):
		for z in range(-2,3):
			if maxi(absi(x),absi(z))==2:ring.append(P+Vector2(x,z)*24)
	var corner:Vector2=ring[0]
	for tier in 4:
		for p in ring:check(y.act(f,p,Yard.FENCES[tier])=="","경계 시공")
		check(y.defense(P)==Yard.DEFENSE[tier] and y.defense(P+Vector2(0,25))==Yard.DEFENSE[tier],"등급 방어")
		check(y.defense(P+Vector2(0,80))==0 and y.defense(corner)==0,"울타리 밖")
		check(y.act(f,corner,"")=="" and y.defense(P)==0,"대각선 틈새")
		check(y.act(f,corner,Yard.FENCES[tier])=="" and y.defense(P)==Yard.DEFENSE[tier],"회수 후 수리")
	check(y.act(f,corner,"cord")=="" and y.defense(P)==30 and y.stock("electric")==1,"약한 고리")
	check(y.act(f,corner,"electric")=="" and y.defense(P)==100 and y.stock("cord")==1,"보관품 재사용")
	var saved:=y.snapshot()
	check(y.restore(JSON.parse_string(JSON.stringify(saved))) and y.snapshot()==saved and y.defense(P)==100,"저장 복원")
	check(y.restore({}) and y.defense(P)==0 and y.stock("cord")==0,"기존 저장 호환")
	# The fixed eastern upgrade pen is reserved while the starter coop still
	# stands in the yard. Cut the interfering wild sapling before enclosing it.
	f.fields.wild.erase(Vector2(880,223))
	for x in range(891,1132,24):
		for z in range(186,379,24):
			if x in [891,1131] or z in [186,378]:
				check(y.act(f,Vector2(x,z),"mesh")=="","확장 닭장 가장자리 "+str(Vector2(x,z)))
	check(y.defense(Vector2(1020,292))==80,"확장 닭장 보호")
	check(y.defense(Vector2(1260,292))==0,"다른 축사 독립")

func validation(f)->void:
	var y:=Yard.new()
	for p in [Vector2(372,165),Vector2(458,247),Vector2(164,149),Vector2(1020,292),Vector2(-85,286),Vector2(750,305),Vector2(790,180),Vector2(2000,450),Vector2.INF]:
		check(not y.allowed_site(f,p,"wood"),"시설·물·경계 "+str(p))
	for tree in f.fields.wild:check(not y.allowed_site(f,tree,"wood"),"장작나무")
	f.coins=2000
	for i in 4:
		var p:=P+Vector2(24*i,0)
		var id:String=Yard.IDS[i+8]
		check(y.act(f,p,id)=="" and y.near(p+Vector2(0,42),id) and not y.near(p+Vector2(0,43),id),"설치물 반경")
	var saved:=y.snapshot()
	for bad in [null,[],{"other":1},{"tiles":3,"spares":{}},{"tiles":[[75,498,"lamp"],[75,498,"cord"]],"spares":{}},{"tiles":[],"spares":{"wood":-2}},{"tiles":[],"spares":{"wood":2000,"lamp":305}},{"tiles":[],"spares":{"dirt":20}},{"tiles":[[75,498,"tree"]],"spares":{}},{"tiles":[[75,498.1,"lamp"]],"spares":{}},{"tiles":[[76,498,"lamp"]],"spares":{}},{"tiles":[[-800,498,"lamp"]],"spares":{}}]:
		check(not y.restore(bad) and y.snapshot()==saved,"잘못된 저장 거절")
	check(y.restore({"tiles":[],"spares":{"lamp":Yard.MAX_CELLS}}) and y.act(f,P,"wood")!="" and y.act(f,P,"lamp")=="","한도에서 보관품 우선")
	check(y.act(f,P,"")=="" and y.stock("lamp")==Yard.MAX_CELLS,"회수는 항상 가능")

func artwork(f)->void:
	var brush:=Brush.new()
	var y:=Yard.new()
	f.coins=10000
	for i in Yard.IDS.size():
		var id:String=Yard.IDS[i]
		var before:=brush.lines
		for mask in [0,1,2,4,8,15]:
			Art.piece(brush,P,id,mask,0.4,true,0.87)
		check(brush.lines>before and brush.scale==Vector2.ONE,"미리 보기 "+id)
		check(y.act(f,P+Vector2(i%6,floori(i/6.0))*24,id)=="","도안 일괄 설치")
	var before:=brush.lights
	for layer in 2:Art.draw(brush,y,Rect2(0,390,320,215),0.0,false,layer)
	check(brush.lights==before,"낮 소등")
	Art.draw(brush,y,Rect2(0,390,320,215),0.0,true,1)
	check(brush.lights>before,"밤 점등")

func integration()->void:
	var f:=Farm.new()
	f.start_farm()
	f.coins=50000
	f.add_item("wood",30)
	check(not f.yard.allowed_site(f,Vector2(150,370),"wood"),"고정 울타리 보전")
	for x in [363,387]:
		for z in range(210,403,24):
			check(f.yard.act(f,Vector2(x,z),"wood")=="","대문을 지나는 나무 길")
	check(f.yard.act(f,P,"bench")=="" and f.yard.act(f,P,"")=="","보관품 저장 준비")
	check(f.yard.act(f,P,"flowers")=="" and f.site_plan.blocked_for_field(f,P),"화단과 개간지 구분")
	check(f.site_plan.move(f,"plot0",P)!="","기존 설치물 위에 밭 이전 불가")
	f.fields.wild.erase(Vector2(880,223))
	check(f.yard.act(f,Vector2(891,234),"rail")=="","닭장 부근에 울타리")
	f.fields.spawn(2,7,f.yard)
	check(not f.fields.wild.has(Vector2(880,223)),"이미 둔 시설에 나무가 자라지 않음")
	f.housing_buy(12)
	f.housing_upgrade("coop")
	check(f.housing_level("coop")==2,"닭장 확장")
	check(f.yard.act(f,Vector2(-85,286),"lamp")=="","닭장이 비운 자리 활용")
	var saved:=f.snapshot()
	var other:=Farm.new()
	check(other.restore(JSON.parse_string(JSON.stringify(saved))) and other.yard.snapshot()==f.yard.snapshot(),"통합 저장과 복원")
	saved.yard.tiles.append([363,138,"dirt"])
	check(not other.restore(saved),"집 아래 포장 복원 차단")

func _initialize()->void:
	var f:=Farm.new()
	f.start_farm()
	paving(f)
	barriers(f)
	validation(f)
	artwork(f)
	integration()
	print("farmyard ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
