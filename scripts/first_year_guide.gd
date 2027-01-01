extends Control
## A field notebook. A bookmark only changes the normal map waypoint.
const Art = preload("res://scripts/minhwa_art.gd")
const Career = preload("res://scripts/career.gd")
const INK := Color("#203e35")
const PALE := Color("#fff4d6")
const GOLD := Color("#ffd17c")
const TIPS := [
	["물조리개부터 채워 볼까요?", "우물에서 E로 물을 떠요. 밭에서 E로 씨앗을", "심고 한 번 더 눌러 물을 줘요. 첫 수확 뒤엔", "F3으로 새 밭을 일구고 과수도 심을 수 있어요."],
	["닭장에 아침밥을 주러 가요", "닭장 앞에서 E를 눌러 사료를 주세요.", "달걀은 모아 마트에 팔거나 요리에 쓸 수 있어요.", "두 마리가 되면 마당 밖으로 넓혀 봐요."],
	["작은 묘목이 자라면", "대문 남쪽 나무밭에서 E로 묘목을 심어 봐요.", "다 자란 나무를 베면 목재를 얻어요.", "목재를 모아 두면 축사를 지을 때 요긴해요."],
	["광맥을 읽는 첫걸음", "연못 위쪽 광산 입구에서 E로 들어가요.", "곡괭이로 광맥을 캐고, 얻은 광물은", "동쪽 마을의 철물점에서 도구 개량에 써요."],
	["뒷산 길을 익혀요", "북쪽 뒷산에서 야생동물의 움직임을 살펴요.", "필드 전투에서 이기면 사냥 솜씨가 늘어요.", "준비가 덜 됐다면 산나물만 캐고 돌아와도 돼요."],
	["연못에서 첫 입질을 기다려요", "물가에서 F5를 눌러 낚시를 시작해요.", "개울과 바다에도 저마다 다른 물고기가 살아요.", "낚은 물고기는 F8 어탁 수첩에서 다시 봐요."]
]
const SEASON := ["봄  /  우물에서 물을 뜨고 첫 씨앗을 심어요.","여름  /  복숭아가 익으면 따고 계곡에 가요.","가을  /  사과를 따고 뒷산에 올라 봐요.","겨울  /  F11로 빙상장과 스키장을 찾아봐요."]
var selected := 0
var host:Node
func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func browse()->void:
	show()
	queue_redraw()

func bookmark()->void:
	var f=host.state
	var well:bool=f.frontier and f.fields.water==0
	var points:=[f.fields.WELL if well else host.PLOTS[0],host._ranch_marker(12),host.FOREST_PLOTS[0],host.MINE_GATE,host.EXITS.backmountain,host.FISHING_SPOT]
	var names:=["우물" if well else "텃밭","닭장","나무밭","광산","뒷산","연못"]
	hide()
	host._set_pin(points[selected],names[selected])

func card(i:int)->Rect2:
	return Rect2(51+99*(i%2),91+49*floori(i/2.0),93,43)

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p:=get_local_mouse_position()
		if Rect2(416,242,165,27).has_point(p):bookmark()
		elif Rect2(541,36,58,30).has_point(p):hide()
		else:
			for i in 6:
				if card(i).has_point(p):selected=i
	elif event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if k>=KEY_1 and k<=KEY_6:selected=k-KEY_1
		elif k==KEY_LEFT:selected=posmod(selected-1,6)
		elif k==KEY_RIGHT:selected=(selected+1)%6
		elif k==KEY_UP:selected=posmod(selected-2,6)
		elif k==KEY_DOWN:selected=(selected+2)%6
		elif k==KEY_O:
			hide()
			host._open_skills()
		elif k in [KEY_F1,KEY_ESCAPE]:hide()
		elif k in [KEY_ENTER,KEY_KP_ENTER]:bookmark()
	queue_redraw()

func box(r:Rect2,c:Color,radius:=6)->void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(radius)
	style.bg_color=c
	draw_style_box(style,r)

func line_at(x:int,y:int,w:int,t:String,px:int,c:Color)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func _draw()->void:
	if not visible:return
	var f=host.state
	var skill=f.career
	var first:bool=f.day<=f.DAYS_PER_YEAR
	box(Rect2(0,0,640,360),Color("#0c211f7e"),0)
	box(Rect2(35,29,570,304),Color("#182626ab"),14)
	box(Rect2(35,25,570,304),Color("#153f37"),14)
	box(Rect2(39,29,562,296),Color("#255344"),11)
	line_at(54,56,300,"첫해 생활 수첩" if first else "솔내 생활 수첩",19,PALE)
	line_at(200,54,332,"해 보고 싶은 일을 골라요. 언제든 바꿀 수 있어요.",12,GOLD)
	line_at(547,53,51,"F1 닫기",11,PALE)
	line_at(54,78,436,SEASON[f._season_index()],12,PALE)
	line_at(453,78,137,"오늘 남은 숙련  %d / 3"%skill.daily_left(f.day),11,GOLD)
	for i in 6:
		var r:=card(i)
		var id:String=Career.IDS[i]
		var active:=i==selected
		box(r,GOLD if active else Color("#3e6a54"))
		Art.sprite(self,Career.ART[i][0],Career.ART[i][1],Rect2(r.position+Vector2(4,8),Vector2(25,25)))
		line_at(int(r.position.x)+31,int(r.position.y)+18,61,"%d  %s"%[i+1,Career.TITLES[i]],12,INK if active else PALE)
		line_at(int(r.position.x)+31,int(r.position.y)+34,59,"숙련 %d"%skill.xp(id),10,INK if active else Color("#cee3be"))
	box(Rect2(254,91,334,185),PALE)
	var key:String=Career.IDS[selected]
	var xp:int=skill.xp(key)
	var rank:int=skill.rank(key)
	var goal:int=Career.THRESHOLDS[mini(rank,4)]
	var tips:Array=TIPS[selected]
	line_at(268,116,310,tips[0],16,INK)
	for j in 3:
		line_at(268,139+19*j,307,tips[j+1],12,INK)
	draw_line(Vector2(268,188),Vector2(574,188),Color("#dccda5"),1)
	line_at(268,207,308,"배울 기술   "+Career.SKILLS[selected]+"     ·     %d단계"%rank,12,INK)
	box(Rect2(268,218,196,6),Color("#dacdaf"),3)
	if xp>0:box(Rect2(268,218,maxf(3,196.0*xp/goal),6),Color("#328356"),3)
	line_at(475,226,97,"숙련  %d / %d"%[xp,goal],11,INK)
	line_at(268,259,144,"한 분야 하루 최대 2점",11,INK)
	box(Rect2(416,242,161,26),Color("#95502b"))
	line_at(430,260,145,"Enter   지도에 표시하기",12,PALE)
	line_at(54,252,190,"1~6  분야 선택    O  성장 보기",11,PALE)
	var job:String=["farm","ranch","forest","explore","",""][selected]
	var help:="마을 마트에서 씨앗과 묘목을 사요."
	if job!="":
		var lesson:Dictionary=f.LifeSkills.INFO[job]
		help=lesson.skill+"  ·  "+lesson.title+" "+str(f.life.points(job,f.progress)) if f.life.learned(job) else "마을에서 "+lesson.teacher+" 곁에 서서 Q"
	line_at(54,272,190,help,11,GOLD)
	line_at(54,297,530,"E 상호작용    G 지도    I 가방    J 수첩    B 도구 배치    1~0 선택    R 사용    Tab 전환    C 휴식",11,PALE)
	line_at(54,315,536,"오전 6시 기상  ·  새벽 2시 취침      F2 인연    F6 논    F7 설화    F10 삼밭과 장독대"+("    P 사방신" if not first else ""),11,Color("#c4dcbc"))
