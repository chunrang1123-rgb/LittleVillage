extends Control
## Family stories, freely retold for Solnae. Reading never starts a fight.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const PAPER=Color("#fbefd3")
const INK=Color("#352b20")
const SEAL=Color("#a4402a")
const FOREST=Color("#235040")
const BOOK:=Rect2(31,36,578,286)
const EXIT:=Rect2(520,43,76,29)
const STORY:=[
	["어둑시니","그늘이 키를 재는 밤","광산 1층  ·  그늘의 봉인",
	"“할매, 저 나무가 아까보다 더 커졌어.”",
	"할머니는 발치의 솔방울을 세어 보라 했다.",
	"일곱 개를 줍고 보니 검던 숲이 훤했다.",
	"광산 1층 봉인에서 E로 이야기를 여세요.",
	"두 번째 턴부터 세 턴마다 방어하세요."],
	["타락한 이무기","비가 내리지 않는 못","광산 2층  ·  지하 물길",
	"옛날 가뭄에 비를 불러온 이무기가 있었대.",
	"우리 마을 못도 그 녀석 덕에 마르지 않았지.",
	"그런데 갱도에서 검은 물이 솟던 밤부터…",
	"짝수 턴에 5번 기술로 물살을 끊으세요.",
	"마나가 부족하면 2번 방어로 충격을 줄이세요."],
	["타락한 호랑이","산군이 지키던 고개","광산 3층  ·  산군의 봉인",
	"길 잃은 아이를 마을까지 데려다준 범이야.",
	"보랏빛 불씨가 등에 붙고부터 길을 막더라.",
	"저 눈을 봐. 아직도 애들 걱정을 하는 눈이야.",
	"산줄기의 배고픈 범과는 다른 존재예요.",
	"연속 도약의 첫 타를 방어해 보세요."],
	["도깨비 깨비","솔방울을 세는 친구","뒷산 서쪽 솔숲",
	"어릴 때 뒷산에 떡 한 조각을 두고 왔거든.",
	"이튿날 떡 대신 반짝이는 돌이 있더라.",
	"나중에 보니 방망이 멘 녀석이 웃고 있대.",
	"가까이에서 E로 안부를 물어 보세요.",
	"다른 날 다시 오면 조금씩 마음을 열어요."]
]
var page:=0
var _farm
var font:=SystemFont.new()

func _ready()->void:
	hide()
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func open_view(farm,first:int)->void:
	_farm=farm
	page=clampi(first,0,3)
	show()
	queue_redraw()

func close_view()->void:
	if not visible: return
	hide()
	_farm=null
	closed.emit()

func _tab(n:int)->Rect2:
	return Rect2(48+n*138,81,133,27)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var key:int=event.physical_keycode if event.physical_keycode else event.keycode
		match key:
			KEY_J,KEY_ESCAPE: close_view()
			KEY_LEFT,KEY_A: page=posmod(page-1,4)
			KEY_RIGHT,KEY_D: page=posmod(page+1,4)
			_:
				if key>=KEY_1 and key<=KEY_4: page=key-KEY_1
		queue_redraw()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if EXIT.has_point(p): close_view()
		for i in 4:
			if _tab(i).has_point(p):
				page=i
				queue_redraw()

func _write(t:String,x:int,y:int,w:int,sz:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while sz>10 and font.get_string_size(t,align,-1,sz).x>w: sz-=1
	draw_string(font,Vector2(x,y),t,align,w,sz,c)

func _draw()->void:
	if _farm==null: return
	var tale:Array=STORY[page]
	draw_rect(Rect2(0,0,640,360),Color("#091d21b0"))
	draw_rect(Rect2(35,40,578,286),Color("#130f1690"))
	draw_rect(BOOK,PAPER)
	draw_rect(Rect2(31,36,578,39),FOREST)
	_write("솔내 설화첩",48,62,126,18,PAPER)
	_write("할머니가 들려준 이야기",170,60,214,12,Color("#ded8ad"))
	_write("닫기  J",519,60,78,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		var b:=_tab(i)
		draw_rect(b,SEAL if i==page else Color("#e4d3ae"))
		_write("%d   %s"%[i+1,STORY[i][0]],int(b.position.x),100,133,13,PAPER if i==page else INK,HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(Vector2(133,187),70,Color("#e6d7b5"))
	Art.sprite(self,"legends",page,Rect2(60,118,148,145))
	_write(tale[2],39,282,191,12,FOREST,HORIZONTAL_ALIGNMENT_CENTER)
	_write(tale[1],239,139,347,18,SEAL)
	for i in 3: _write(tale[3+i],239,165+i*22,345,14,INK)
	draw_line(Vector2(238,225),Vector2(586,225),Color("#b69768"))
	_write(tale[6],239,249,345,13,FOREST)
	_write(tale[7],239,271,345,13,FOREST)
	draw_rect(Rect2(31,293,578,29),Color("#e9dbba"))
	_write("← →  이야기 넘기기     1~4  바로 펼치기",47,313,326,12,INK)
	_write(_progress(),355,313,234,11,SEAL,HORIZONTAL_ALIGNMENT_RIGHT)

func _progress()->String:
	if page==3: return "깨비와의 만남  %d / 3"%_farm.goblin.visits
	var earned:bool=not _farm.mine.core_available(_farm,page)
	return "%s  ·  %s"%["이번 계절 획득" if earned else "계절 첫 승리 보상",_farm.mine.CORE_NAMES[page]]
