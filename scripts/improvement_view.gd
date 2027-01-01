extends Control
## Order a single improvement from the farm. A quote is local to this page.
const INK:=Color("#153b34")
const LEAF:=Color("#236449")
const MINT:=Color("#b4d8ad")
const GOLD:=Color("#ffd074")
const PAPER:=Color("#f6ebce")
const LIGHT:=Color("#fff9e9")
const RIM:=Color("#d6be95")
const MUTED:=Color("#735d48")
const RUST:=Color("#a84623")
const CLOSE:=Rect2(536,23,72,25)
const ACCEPT:=Rect2(451,269,147,29)
const CANCEL:=Rect2(302,269,139,29)
var host:Node
var selected:=0
var confirming:=false
var notice:=""
var _offer:={}
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()
var _celebrate:=0.0

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	set_process(false)
	hide()

func _process(delta:float)->void:
	_celebrate=maxf(0.0,_celebrate-delta)
	if _celebrate==0.0 or not visible:set_process(false)
	queue_redraw()

func open_board()->void:
	_hover=Vector2(-1,-1)
	_select(0)
	show()

func _select(index:int)->void:
	selected=posmod(index,9)
	notice=""
	confirming=false
	_offer.clear()
	_celebrate=0
	set_process(false)
	queue_redraw()

func _tile(i:int)->Rect2:
	return Rect2(27+87*(i%3),62+82*(i/3),81,77)

func _accept()->void:
	var f=host.state
	var service=f.improvements
	var id:String=service.IDS[selected]
	var row:Dictionary=service.row(f,id)
	if row.maxed or row.reason!="":
		_select(selected)
		notice="마지막 단계까지 갖추었어요." if row.maxed else row.reason
		return
	var quote:={"id":id,"level":row.level,"price":row.price,"needs":row.needs.duplicate(),"coins":f.coins,"name":row.name}
	if not confirming:
		confirming=true
		_offer=quote
		notice=""
		return
	if _offer!=quote:
		_select(selected)
		notice="조건이 달라졌어요. 비용을 다시 확인해 주세요."
		return
	_select(selected)
	notice=service.buy(f,id)
	if service.row(f,id).level>row.level:
		if id=="house" and host.has_method("_home_changed"):host._home_changed(notice)
		_celebrate=0.85
		set_process(true)

func _click(p:Vector2)->int:
	if CLOSE.has_point(p):return KEY_BRACKETRIGHT
	if ACCEPT.has_point(p):return KEY_ENTER
	if confirming:
		if CANCEL.has_point(p):return KEY_ESCAPE
		return 0
	for i in 9:
		if _tile(i).has_point(p):return KEY_1+i
	return 0

func handle(event:InputEvent)->void:
	if not visible:return
	var k:=0
	if event is InputEventMouseMotion:
		_hover=get_local_mouse_position()
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:k=_click(get_local_mouse_position())
		elif event.button_index==MOUSE_BUTTON_RIGHT:k=KEY_ESCAPE
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP:k=KEY_LEFT
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:k=KEY_RIGHT
	elif event is InputEventKey and event.pressed and not event.echo:
		k=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	else:return
	if k==KEY_F12 and (OS.has_environment("SteamAppId") or OS.has_environment("SteamGameId")):return
	if k in [KEY_F12,KEY_BRACKETRIGHT] or (k==KEY_ESCAPE and not confirming):
		_select(selected)
		hide()
	elif k==KEY_ESCAPE:_select(selected)
	elif k in [KEY_ENTER,KEY_KP_ENTER]:_accept()
	elif confirming:return
	elif k in [KEY_UP,KEY_W]:_select(selected-3)
	elif k in [KEY_DOWN,KEY_S]:_select(selected+3)
	elif k in [KEY_LEFT,KEY_A]:_select(selected-1)
	elif k in [KEY_RIGHT,KEY_D]:_select(selected+1)
	elif k>=KEY_1 and k<=KEY_9:_select(k-KEY_1)
	queue_redraw()

# The dark roof tiles, brass guard, work belts and straps change as a set.
const PIXELS:=[
	[
	"......####......",
	".....#ssbb#.....",
	".#..#ssbbbb#..#.",
	".###ssssbbbb###.",
	".#bbbnbbbnbbbb#.",
	"..#nbbnnbbnnb#..",
	".##############.",
	"...#oaa#ooaa#...",
	"...#o++#o+c+#...",
	"...#occ#occc#...",
	"...#o++#o+c+#...",
	"...#o++#o+c+#...",
	"..#ooaa#ooaa+#..",
	".##############.",
	".#ssnbbsnnbbbb#.",
	"..############.."],
	[
	"...........##...",
	"....####..#yo#..",
	"..##ssss##yo#...",
	".#ssnbbbb#o#....",
	".#nbb###oo#.....",
	"..###..#ya#.....",
	".......#o#......",
	".####.#yo#......",
	".#ssc#yo###.....",
	".#bssyo#snb#....",
	"..#byo#.#snb#...",
	"..#yo#...#sb#...",
	".#yo#.....#sb#..",
	".#oa#......#b#..",
	"..##.......##...",
	"................"],
	[
	".........#####..",
	".......##ssbb#..",
	"......#bb##..#..",
	".....#sn#....#..",
	"....#sn#.....#..",
	"....#bn#.....#..",
	"...#sn#......#..",
	"...#bn#.....#r#.",
	"..#ny#......#r#.",
	"..#ya###....#s#.",
	".#yo#ssb#....#..",
	".#o##nnb#....#..",
	"#yo#.###.##..#..",
	"#aa#...##.#.#...",
	".##.......##....",
	"................"],
	[
	".....#######....",
	"....#ssnnnb##...",
	".....##snnnow#..",
	".......##yo#n#..",
	"........#o##n#..",
	".......#yo##b#..",
	"......#yo#.#b#..",
	".....#yo#..#b#..",
	"....#yo#...#b#..",
	"...#yo#....##...",
	"..#ro#..........",
	".#ro#...........",
	"#yo#............",
	"#oa#............",
	".##.............",
	"................"],
	[
	".............##.",
	"............#s#.",
	"...........#sn#.",
	"..........#snb#.",
	".........#snb#..",
	"........#snb#...",
	"....##.#snb#....",
	"...#yy#snb#.....",
	"....#yybb#......",
	".....#yy#.......",
	"....#r#yy#......",
	"...#a#.#yy#.....",
	"..#r#...##......",
	".#yo#...........",
	".#ya#...........",
	"..##............"],
	[
	".....######.....",
	".....#yyoo#.....",
	".....######.....",
	"....#snnbbb#....",
	"...#ssnnnnnb#...",
	"...#snnnbbnb#...",
	"..##rrrrrrrr##..",
	"..#oyy##yyooa#..",
	"..#oy#++#yooa#..",
	"..#o#++++#yoa#..",
	"..#oy#cc#yooa#..",
	"..#oyy##yyooa#..",
	"..##rrrrrrrr##..",
	"...#nnnnbbbb#...",
	"....########....",
	"................"],
	[
	"................",
	"................",
	"...##########...",
	"..#ssnnnnbbbb#..",
	".#ssnnnnbbbbbn#.",
	".#yyyyyoaooooo#.",
	".#oaaa####aaao#.",
	".#####yssy#####.",
	".#n#oy#oo#oa#b#.",
	".#n#oy#yy#oa#b#.",
	".#n#oa####aa#b#.",
	".#n#oyyyoooo#b#.",
	".#n#oaaaaaaa#b#.",
	".##############.",
	"..##........##..",
	"................"],
	[
	"......####......",
	".....#rrro#.....",
	"...##rrryyr##...",
	".##rrroooooor##.",
	".##############.",
	"...#y#...#.#o#..",
	"...#o#####y#o#..",
	"...#y#...#.#o#..",
	"..##o#...#.#o##.",
	".#ss#++++++#nn#.",
	".#nss#cccc#nnb#.",
	".#bsnnsnnnnnbb#.",
	".#nbbbb#bbbnbb#.",
	"..#nnsnnnbnbb#..",
	"...##########...",
	"................"],
	[
	"......####......",
	"....##rrrw##....",
	"..##rrryyrrr##..",
	".#rrroooooooor#.",
	".##############.",
	"...#yyaaaya##...",
	"...#yo###yo#....",
	"...#so#+#ro#....",
	"...#yo##rs##....",
	"...#yoa#ssy#....",
	"...#ra#wws##....",
	"..#rsswwssa#....",
	"..#wsssssso#....",
	"..##brr#r###....",
	"....##..##......",
	"................"]]
const METAL:=[
	[Color("#ecf1e0"),Color("#8fbab8"),Color("#496c75")],
	[Color("#ffedb5"),Color("#df9460"),Color("#94583f")],
	[Color("#fffdf0"),Color("#88c7df"),Color("#446e9c")],
	[Color("#fffde3"),Color("#f2c453"),Color("#b3612b")]]
const INKS:={"#":Color("#322932"),"r":Color("#dc503c"),"y":Color("#fcca6a"),"o":Color("#bf743c"),"a":Color("#754333"),"+":Color("#a2efdc"),"c":Color("#3e999e"),"w":Color("#fffbed")}

func _icon(index:int,level:int,p:Vector2)->void:
	var colors:=INKS.duplicate()
	colors["s"]=METAL[level][0]
	colors["n"]=METAL[level][1]
	colors["b"]=METAL[level][2]
	var lines:Array=PIXELS[index]
	for y in lines.size():
		var x:=0
		var row:String=lines[y]
		while x<row.length():
			var end:=x+1
			while end<row.length() and row[end]==row[x]:end+=1
			if row[x]!=".":
				draw_rect(Rect2(p+Vector2(x*2,y*2),Vector2((end-x)*2,2)),colors[row[x]])
			x=end

func _won(n:int)->String:
	var txt:=str(n)
	for i in range(txt.length()-3,0,-3):txt=txt.insert(i,",")
	return txt+"원"

func _panel(r:Rect2,c:Color,b:Color,radius:=7)->void:
	var s:=StyleBoxFlat.new()
	s.set_corner_radius_all(radius)
	s.bg_color=c
	s.border_color=b
	s.set_border_width_all(1)
	draw_style_box(s,r)

func _line(x:int,y:int,w:int,t:String,px:=12,c:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>9 and _font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(_font,Vector2(x,y),t,align,w,px,c)

func _center(r:Rect2,t:String,c:=INK,px:=12)->void:
	_line(int(r.position.x)+4,int(r.get_center().y)+int(px*0.36),int(r.size.x)-8,t,px,c,HORIZONTAL_ALIGNMENT_CENTER)

func _button(r:Rect2,t:String,c:Color,txt:=LIGHT)->void:
	_panel(r,c.lightened(0.10) if r.has_point(_hover) else c,c,6)
	_center(r,t,txt,13)

func _card(i:int,row:Dictionary)->void:
	var r:=_tile(i)
	var on:=selected==i
	var ink:=LIGHT if on else INK
	var paper:=LEAF if on else (Color("#fff1b7") if r.has_point(_hover) and not confirming else LIGHT)
	_panel(r,paper,INK if on else RIM,7)
	var x:=int(r.position.x)
	var y:=int(r.position.y)
	_line(x+7,y+15,12,str(i+1),11,GOLD if on else MUTED)
	if on:_panel(Rect2(x+22,y+4,37,34),Color("#daebc1"),Color("#daebc1"),6)
	_icon(i,row.level,r.position+Vector2(24,6))
	_center(Rect2(x,y+38,81,23),row.title,ink,12)
	var count:=6 if i<2 else 3
	var done:int=row.level
	if i==0:done=host.state.improvements.home(host.state)
	elif i==1:done+=int(host.state.tool_grade)
	var spacing:=54.0/count
	for k in count:
		var filled:bool=k<done
		var bar:Color=(GOLD if on else LEAF) if filled else (INK if on else Color("#e6d9bd"))
		draw_rect(Rect2(x+15+spacing*k,y+63,spacing-3,4),bar)
	if row.maxed:_line(x+63,y+16,15,"✓",13,GOLD if on else LEAF)
	elif row.reason=="":
		draw_circle(Vector2(x+68,y+12),4,GOLD if on else LEAF)
	if on and _celebrate>0:
		for j in 7:
			var t:=1.0-_celebrate/0.85
			var q:Vector2=r.position+Vector2(40,27)+Vector2.from_angle(TAU*j/7.0)*(14+t*19)
			var c:=Color(GOLD,1.0-t)
			draw_rect(Rect2(q-Vector2(3,1),Vector2(7,2)),c)
			draw_rect(Rect2(q-Vector2(1,3),Vector2(2,7)),c)

func _details(f,r:Dictionary)->void:
	_panel(Rect2(289,62,322,241),LIGHT,RIM)
	_button(Rect2(302,72,57,21),"현재",INK)
	_line(368,88,188,r.current,15)
	var rank:="%d / 3"%r.level
	if selected==0:rank="%d / 6"%f.improvements.home(f)
	if selected==1:rank="%d / 6"%(f.tool_grade+r.level)
	_line(551,87,46,rank,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(303,112,294,r.active,12,MUTED)
	draw_line(Vector2(302,123),Vector2(598,123),RIM)
	if r.maxed:
		_line(303,154,294,"마지막 단계까지 갖췄어요.",16,LEAF)
		_line(303,179,295,"다른 장비와 시설도 살펴보세요.",12,MUTED)
		_icon(selected,3,Vector2(434,204))
		_button(ACCEPT,"개량 완료",Color("#d2dfbf"),LEAF)
		return
	_button(Rect2(302,135,57,21),"다음",GOLD,INK)
	_line(368,151,172,r.name,15)
	_line(537,150,60,"%d년 차"%r.year,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(303,177,294,r.perk,13,LEAF)
	_panel(Rect2(302,189,296,69),PAPER,PAPER)
	_line(312,207,89,"필요한 돈",12,MUTED)
	_line(396,207,191,_won(r.price),14,RUST if f.coins<r.price else INK,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(312,227,270,"재료   "+(r.cost if r.needs.size()>0 else "필요 없음"),12)
	var stock:=PackedStringArray()
	var enough:=true
	for id in r.needs:
		var qty:int=f.item_count(id)
		if qty<r.needs[id]:enough=false
		stock.append(f.improvements.MATERIALS.get(id,id)+" "+str(qty))
	_line(312,247,277,"보유   "+("   ·   ".join(stock) if not stock.is_empty() else "재료 소모 없음"),11,MUTED if enough else RUST)
	if confirming:
		_button(CANCEL,"Esc  취소",PAPER,INK)
		_button(ACCEPT,"Enter  확정",RUST)
	else:
		_line(303,287,145,"잔액 "+_won(f.coins-r.price) if f.coins>=r.price else _won(r.price-f.coins)+" 부족",12,LEAF if f.coins>=r.price else RUST)
		_button(ACCEPT,"Enter  개량 신청" if r.reason=="" else "조건 확인",LEAF if r.reason=="" else Color("#e2d4b8"),LIGHT if r.reason=="" else MUTED)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var catalog=f.improvements
	draw_rect(Rect2(0,0,640,360),Color("#142824aa"))
	_panel(Rect2(16,10,608,340),PAPER,RIM,13)
	_panel(Rect2(21,15,598,40),INK,INK,10)
	_line(35,42,144,"솔내 개량 수첩",17,LIGHT)
	_line(176,40,143,"%d년 차   ·   1~9  선택"%((f.day-1)/112+1),12,GOLD)
	_line(324,40,195,"소지금   "+_won(f.coins),13,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"]  닫기",PAPER,INK)
	var current:={}
	for i in 9:
		var row:Dictionary=catalog.row(f,catalog.IDS[i])
		_card(i,row)
		if i==selected:current=row
	_details(f,current)
	var tip:String="방향키로 이동    ·    초록 점은 지금 개량할 수 있어요    ·    Esc  닫기"
	var color:=INK
	if confirming:
		tip="개량을 확정할까요?    %s  ·  %s"%[current.name,_won(current.price)]
		color=RUST
	elif notice!="":
		tip=notice
		color=LEAF if _celebrate>0.0 or notice!=current.reason else RUST
	elif current.reason!="" and not current.maxed:
		tip=current.reason
		color=RUST
	_center(Rect2(27,309,586,31),tip,color,13)
