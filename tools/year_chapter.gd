extends Control
## A seasonal divider for the input replay only. This never intercepts gameplay.
const Art=preload("res://scripts/minhwa_art.gd")
const STAMPS:=["봄","여름","가을","겨울","이듬해"]
const TITLES:=["흙 묻은 첫날","물가에서 한나절","고갯길에 단풍 들면","눈 내린 마당","다시, 씨앗을 심을 시간"]
const LINES:=["당근을 심고 새싹에 물을 주던 아침","방파제에서 낚싯줄을 던지고 계곡에서 물수제비를 떴다","숲에서 만난 다람쥐와 저수지의 손맛","눈사람을 만들고 따뜻한 동지팥죽을 한 그릇","올해는 어떤 작물을 키워 볼까?"]
const TINT:=[Color("ffccbf"),Color("8de5cc"),Color("ffbf6a"),Color("bee9ff"),Color("ffe09d")]
var face:=SystemFont.new()
var part:=0
var frame:=0
var caption:Array=[]
func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	face.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	face.font_weight=700
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func line(s:String,y:int,sz:int,col:Color)->void:
	draw_string(face,Vector2(16,y+1),s,HORIZONTAL_ALIGNMENT_CENTER,608,sz,Color("112e3b"))
	draw_string(face,Vector2(16,y),s,HORIZONTAL_ALIGNMENT_CENTER,608,sz,col)

func _draw()->void:
	var color:Color=TINT[part]
	var back:=Color("122736")
	var cream:=Color("fff2d6")
	draw_rect(Rect2(0,0,640,360),back)
	Art.sprite(self,"season_places",part%4,Rect2(0,0,640,360),Color.WHITE,false)
	draw_rect(Rect2(0,0,640,360),Color("14253625"))
	for i in 17:
		var p:=Vector2(fposmod(39.0*i+12*sin(0.08*frame+i),640),fposmod(67*i+frame*(0.53+0.15*(i%5)),360))
		draw_circle(p,1.4+0.3*(i%3),Color(color,0.86))
	draw_rect(Rect2(0,105,640,151),Color("102632e8"))
	for y in [107,252]:
		draw_rect(Rect2(0,y,640,1),Color(color,0.75))
	line(caption[0] if caption else "솔내마을에서 보낸 1년     /     "+STAMPS[part],137,14,color)
	line(caption[1] if caption else TITLES[part],184,31,cream)
	line(caption[2] if caption else LINES[part],220,14,Color.WHITE)
	draw_rect(Rect2(0,325,640,35),Color("122736ed"))
	line("LittleVillage    ·    %s     /     게임 입력 재생     ·     반복 일과와 이동, 날짜를 줄여 담았습니다"%ProjectSettings.get_setting("application/config/version") if caption else "LittleVillage     ·     0.3.3      /      실제 게임 입력 재생     ·     날짜와 이동 구간을 줄여 담았습니다",347,11,cream)
