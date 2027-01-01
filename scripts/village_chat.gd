extends RefCounted
## Short greetings still belong to the usual village clock. Only a deliberate
## follow-up pauses the walk. It never calls the greeting/reward code again.
const Face=preload("res://scripts/folk_portrait.gd")
const INK:=Color("243d39")
const GOLD:=Color("ffdd95")
const PAPER:=Color("fff4d9")
const ALIAS:={"courier":"mail","constable":"officer","firefighter":"officer","cook_5":"barista","spring_0":"grandma","spring_1":"farmer","stroll_0":"grandma","hill_0":"grandma"}
const GUEST:=[ "farmer","elder","farmer","officer","market","elder","customer","customer","customer","market","farmer","customer","grandma","smith","customer","farmer","teacher" ]
const TOPICS:={
	"village":["마을 이야기","처음 이사 오셨을 때도 이 길이 있었어요?","그땐 논둑이었지. 이삿짐을 지고 오던 날, 신발 한 짝이 진흙에 쏙 빠졌다니까."],
	"seeds":["오늘의 채소","저 오이는 왜 따로 빼 두셨어요?","허리가 휘어서요. 얇게 썰어 찬물에 띄우면 반듯한 놈보다 향이 더 진해요."],
	"smith":["축사 소식","아까부터 저쪽에서 뭐가 우는 것 같은데요?","우리 집 송아지요. 내 장화 소리만 들리면 밥때인 줄 안다니까요."],
	"food":["막차 이야기","막차가 떠나도 불을 켜 두세요?","저 고갯길에 가로등이 하나 나갔어요. 마지막 손님이 집에 닿을 때까진 켜 두려고요."],
	"grandma":["산나물 이야기","산에 들 때 제일 먼저 뭘 챙기세요?","빈 보자기 하나. 빈손으로 내려오면 그 위에 앉아 경치라도 실컷 보고 오지."],
	"mail":["배달길","이 많은 집을 어떻게 다 외우셨어요?","집마다 짖는 개 소리가 달라요. 이젠 눈 감아도 어느 집 앞인지 알 것 같아요."],
	"farmer":["논둑 이야기","논둑에 작은 의자를 두셨던데요.","아버지가 앉아 계시던 자리야. 지금은 내가 거기 앉아서 모가 크는 걸 보지."],
	"cook":["새참 이야기","김이 모락모락 나네요. 오늘 새참은 뭐예요?","막 쪄 낸 감자예요. 솥 바닥에 눌어붙은 게 제일 맛있는데, 그건 내 몫이에요."],
	"child":["비밀 장소","학교 끝나면 어디서 놀아?","돌계단 세 번째 칸요. 거기서 발을 구르면 꼭 북 치는 소리가 나요!"],
	"market":["다음 장날","다음 장날에도 같은 자리에 계시죠?","그럼. 한 번 자리를 옮겼더니 단골들이 내가 아픈 줄 알고 집까지 찾아왔지 뭐야."],
	"spring_0":["샘 이름","이 샘에도 이름이 있어요?","옛날엔 마중샘이라 불렀어. 장에 간 엄마 오길 기다리며 여기서 돌멩이를 세곤 했거든."],
	"spring_1":["돌계단","계단 한쪽만 유난히 반질반질하네요.","장마다 지게꾼이 짐을 내려놓던 자리예요. 집에 갈 땐 꼭 여기서 한숨 돌렸대요."],
	"cook_5":["찻집 이야기","창가에 놓인 책은 손님이 두고 간 건가요?","산꽃 도감 말씀이죠? 단골들이 꽃을 본 날짜를 적어 둬요. 한 해가 다 들어 있어요."],
	"constable":["순찰길","이 길을 저녁에도 지나가세요?","네. 귀가 늦은 아이들이 횡단보도를 건너는 것까지 보고 돌아가요."],
	"firefighter":["근무 이야기","근무 중엔 언제 밥을 드세요?","동료들이 돌아오면 다 같이요. 오늘은 감자 넣은 된장찌개를 끓여 뒀어요."]
}
const SEASON:=[
	["꽃 소식","올해 꽃은 어디가 먼저 피었어요?","병원 돌담 곁이요. 낮에 볕을 실컷 받은 돌이 밤까지 따뜻한가 봐요."],
	["여름 나기","낮에는 어디가 제일 시원해요?","샘 옆 의자에 앉아 보세요. 아무리 더워도 등 뒤로 산바람이 솔솔 들어와요."],
	["가을 소식","요즘 골목마다 고소한 냄새가 나요.","방앗간에서 햅쌀 찧는 날이거든요. 저녁엔 누룽지나 한 장 눌러 볼까 봐요."],
	["겨울 소식","아침부터 골목이 말끔하던데요?","밤새 눈이 쌓이면 새벽 버스 타는 분들이 어김없이 빗자루를 들고 나오세요."]]
const SQUARE:=["샘물마당","샘물마당은 어디로 가면 돼요?","면사무소에서 남쪽으로 내려오세요. 지도에서 J를 누르면 돌계단까지 걸어갈 수 있어요."]
# News travels between neighbours. The conversation is only remembered for
# this outing. No deadlines, completion flags or paid errands.
const NEWS:=[
	[0,"저 고소한 냄새는 어디서 나요?","서쪽 기와집에서 감자떡을 빚어요. 할머니께 반달떡 얘기를 여쭤봐요.","정수가 반달떡 얘길 했어? 어릴 땐 송편도 모자라 보름달만큼 크게 빚어 달라더니."],
	[0,"기와집 처마에 대나무 발이 걸렸네요.","서쪽 기와집 할머니가 손수 엮으셨어요. 거기 앉으면 부채도 필요 없어요.","정수가 보냈구나. 발 한쪽만 살짝 걷어 줄래? 이 바람에 찐 감자 좀 식히자."],
	[12,"돌계단에 밤 껍질이 잔뜩 있던데요?","제 주머니가 터졌거든요. 동쪽 빨간 지붕집에서 덧댈 천을 골라 주신대요.","정수 조끼 말이죠? 주머니 바닥을 두 겹으로 댔어요. 이젠 군밤 열 개도 거뜬해요."],
	[12,"그 장갑은 손끝이 왜 뾰족해요?","동쪽 빨간 지붕집에서 기워 주셨어요. 손을 모아 보면 참새 두 마리가 돼요.","정수 장갑 봤어요? 손끝에 노란 실로 부리도 달아 줬어요. 다음엔 날개를 수놓으려고요."]]
const VISIT:=Rect2(327,321,206,28)
var lead:=-1
var story:=-1
func reset(c)->void:
	close(c)
	lead=-1
	story=-1

func visit(c)->bool:
	if turn!=2 or topic!=1 or lead<0 or story!=lead:return false
	var house:int=NEWS[lead][0]
	var title:String=c.porch_visit.Tales.ROOMS[house][0]
	var p:Vector2=c.porch_visit.door(c,house)
	close(c)
	c.guide.walk_to(c,title,p)
	return true

# The personal follow-up keeps market forecasts and treasure clues available.
# Only the first conversation topic changes during an elected mandate.
const VILLAGE_TRADE:={
	"mountain":["산에서 온 것들","산길에 새 표지가 생겼네요.",
		"나무하러 가는 길과 산짐승이 다니는 길을 갈라 놨어요. 이제 나무꾼과 사냥꾼이 아침마다 발자국을 같이 살펴요.",
		"표고를 푸는 날이면 새벽부터 참나무 냄새가 나요. 산에서 가져온 물건을 따로 모아 놨어요.",
		"숲길 정비에 쓸 돈을 아껴서 잣나무 아래 무너진 계단도 손볼 수 있겠어요."],
	"land":["들녘 소식","올해는 밭하고 목장이 함께 일한다면서요?",
		"아침마다 목장에서 퇴비를 받아 와요. 옥수수를 다 거두면 잘 말린 줄기를 목장으로 돌려보내려고요.",
		"햇감자와 달걀을 한 바구니에 담아 뒀더니 장 보러 온 분들이 감자 샐러드 얘기를 하시더라고요.",
		"올해는 물길부터 손보기로 했어요. 큰밭에서 빌리는 농기계 값도 한결 가벼워졌지요."],
	"water":["물가 소식","물고기 상자가 부쩍 늘었네요.",
		"장터에 얼음을 실어다 주고 왔어요. 강에서 올린 물고기랑 포구에서 온 생선을 따로 담아요.",
		"아침엔 계곡에서 온 물고기, 낮에는 포구에서 온 생선을 내놔요. 잠수하고 온 분들 얘기도 재미있어요.",
		"물가에서 바로 장터까지 이어지도록 오일장을 손보고 있어요. 다음 장날에 꼭 들러 봐요."],
	"cave":["갱도 소식","광산에 다녀온 분들이 여기 모이네요.",
		"갱도에서 길을 잃지 않도록 동료끼리 등불을 나눠 들어요. 싸움이 끝나면 돌가루부터 털어 줘요.",
		"광석을 젖은 수건으로 닦아 봤어요. 그냥 돌인 줄 알았는데 볕에 비추니까 별처럼 빛나더라고요.",
		"깊은 동굴을 다녀온 사람들이 쉴 자리가 필요해요. 마을 쉼터에서 서로 지도를 맞춰 볼 수도 있고요."]
}
const FIRST:=Rect2(121,321,191,28)
const SECOND:=Rect2(320,321,196,28)
var name_tag:=""
var face:=""
var words:=""
var turn:=0
var topic:=0
var replies:=[]
var onset:=0.0

func open(c,who:Dictionary,text:String)->void:
	name_tag=who.name
	face=ALIAS.get(who.id,who.id)
	words=text
	lead=c._farm._season_index() if who.id=="spring_1" else -1
	turn=0
	onset=c._clock
	var daily:Array=SEASON[c._farm._season_index()]
	match c._farm.weather_name():
		"Rain": daily=["비 오는 날","비가 그치면 뭘 하실 거예요?","울타리에 걸린 꽃잎부터 털어야지요. 물을 잔뜩 먹고 가지가 다 휘었더라고요."]
		"Snow": daily=["첫 발자국","저 돌담에 작은 발자국이 보이네요.","새벽마다 다녀가는 고양이예요. 눈이 와야 어느 집 담을 넘는지 알 수 있지요."]
	replies=[TOPICS.get(who.id,daily),daily if TOPICS.has(who.id) and who.id!="village" else SQUARE]
	if c._farm.frontier and who.id in ["seeds","farmer","market","cook"]:
		var annual:bool=who.id in ["seeds","farmer"]
		var report:Dictionary=c._farm.Rates.news(c._farm,c._farm.day,annual)
		replies[1]=["올해 급식" if annual else "장터 소문","올해는 급식에 뭘 많이 쓴대요?" if annual else "요즘 장터에 무슨 소식 있어요?",report.text]
	var industry:String=c._farm.council.direction(c._farm.day)
	if industry in VILLAGE_TRADE and who.id in ["village","farmer","smith","grandma","market","cook","seeds"]:
		var scene:Array=VILLAGE_TRADE[industry]
		var part:=4 if who.id=="village" else (3 if who.id in ["market","cook","seeds"] else 2)
		replies[0]=[scene[0],scene[1],scene[part]]
	if lead>=0:replies[1]=["이웃 소식",NEWS[lead][1],NEWS[lead][2]]
	if who.id=="village" and c.avatar.distance_to(c.Square.CENTER)<135:replies[1]=daily
	if c._farm.frontier and who.id=="village":
		var standing=c._farm.neighborhood
		var line:String=["처음엔 모판 하나 나르는 것도 큰 힘이 돼요. 마당에서 F1, G를 눌러 품앗이를 찾아봐요.","이제 얼굴이 익었네. 이번 주에도 일손을 보태면 씨앗이랑 사료 중에 하나 챙겨 가요.","누가 내 밭을 맡아 주겠냐고 물으면 다들 당신 얘기를 해요.","한 해 두 해 손을 보태 주더니 이제 마을 살림을 다 아네요.","그날 잔치에 처음 이사 왔을 때 사진을 가져갔지요. 애들까지 다 웃더군요."][standing.rank()]
		replies[1]=["마을살이","요즘 제 몫은 하고 있나요?",line]
	if who.pos!=c.avatar:c.facing=c.avatar.direction_to(who.pos)
	c._keys.clear()
	c.walking=false

func close(c)->void:
	if name_tag=="":return
	name_tag=""
	turn=0
	c._speech_left=0
	c._conversing=""
	c.clue_line=""
	if c.message==c._last_dialogue:c.message=""
	c.queue_redraw()

func input(c,key:int)->bool:
	if name_tag=="":return false
	if key==KEY_J and visit(c):return true
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (turn==0 and key in [KEY_1,KEY_KP_1,KEY_2,KEY_KP_2]):
		if turn==2:
			close(c)
		else:
			if turn==0:topic=int(key in [KEY_2,KEY_KP_2])
			turn+=1
			if turn==2 and topic==1 and lead>=0:story=lead
			c._keys.clear()
			c.walking=false
			onset=c._clock
			c.queue_redraw()
		return true
	if key==KEY_SHIFT:return false
	var consume:=turn>0 and key==KEY_ESCAPE
	if key in [KEY_T,KEY_E] and turn==0:
		# Keep the first greeting in c.message so an immediate repeat can
		# select a different remark, but retire its portrait before trading.
		var old:String=c.message
		close(c)
		c.message=old
	else:close(c)
	return consume

func draw(c)->void:
	if name_tag=="" or c.suspended:return
	_box(c,Rect2(17,297,606,56),Color("172e2cf2"),Color("a68657"),10)
	var line:String=words if not turn else replies[topic][turn]
	var player:=turn==1
	var mood:="think" if player else "happy" if turn==2 else "surprise" if "!" in line else "warm"
	panel(c,face,name_tag,line,c._clock,player,mood,218,c._clock-onset)
	if turn==0:
		_text(c,"한마디 더",32,339,80,12,GOLD)
		option(c,FIRST,"1   "+replies[0][0])
		option(c,SECOND,"2   "+replies[1][0])
		_text(c,"이동  닫기",528,339,86,11,PAPER)
	elif turn==2 and topic==1 and lead>=0:
		option(c,Rect2(108,321,206,28),"Enter   이야기 마치기")
		option(c,VISIT,"J   "+c.porch_visit.Tales.ROOMS[NEWS[lead][0]][0]+" 가기")
	else:
		option(c,Rect2(214,321,212,28),"Enter   대답 듣기" if player else "Enter   이야기 마치기")
		_text(c,"Esc  닫기",513,339,104,11,GOLD)

static func _box(c,r:Rect2,tone:Color,border:Color,radius:=8)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=tone
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color=border
	c.draw_style_box(style,r)

static func _text(c,text:String,x:int,y:int,w:int,sz:int,col:Color)->void:
	c.draw_string(c._font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER,w,sz,col)

static func option(c,r:Rect2,txt:String)->void:
	_box(c,r,Color("3e6054"),Color("8aa288"),6)
	_text(c,txt,int(r.position.x),int(r.position.y)+18,int(r.size.x),12,PAPER)

static func fold_text(font:Font,text:String,sz:int,width:int)->PackedStringArray:
	var lines:=PackedStringArray()
	var line:=""
	for ch in text:
		if ch=="\n" or font.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
			var split:=line.rfind(" ")
			if ch!="\n" and ch!=" " and split>line.length()/2 and ch not in ".,?!’":
				lines.append(line.left(split))
				line=line.substr(split+1)
			else:
				lines.append(line.strip_edges())
				line=""
		if ch!="\n" and (ch!=" " or line!=""):line+=ch
	if not line.is_empty():lines.append(line.strip_edges())
	return lines

static func portrait(c,key:String,x:int,y:int,active:bool,left:bool,mood:String,t:float,speaking:bool)->void:
	var r:=Rect2(x,y,96,101)
	if not active:r=Rect2(r.position+Vector2(5,9),r.size-Vector2(10,10))
	_box(c,r.grow(1),Color("392936"),Color("4b3934"),13)
	_box(c,r,Color("f6deaa") if active else Color("bdc7ac"),GOLD if active else Color("a2ac90"),12)
	_box(c,r.grow(-3),Color("fff3d8") if active else Color("dddcc0"),Color("c6ad7a"),10)
	Face.paint(c,key,r.grow(-4),t,active and speaking,left,mood)
	if not active:_box(c,r,Color("23353228"),Color.TRANSPARENT,12)

static func panel(c,key:String,speaker:String,text:String,t:float,player:bool,mood:String,y:int,age:float,guest:=false)->void:
	var lower:=28 if guest else 0
	_box(c,Rect2(42,y+7+lower,556,94-lower),Color("1e2024a6"),Color.TRANSPARENT,11)
	_box(c,Rect2(43,y+3+lower,554,94-lower),Color("182e2bed"),Color("e0b571"),10)
	var title:="나" if player else speaker
	var wide:=clampi(ceili(c._font.get_string_size(title,0,-1,13).x)+34,69,372)
	var nx:=(640-wide)/2 if guest else 129 if player else 511-wide
	_box(c,Rect2(nx,y-5+lower,wide,25),Color("f5d597"),Color("fff3c2"),6)
	_text(c,title,nx,y+12+lower,wide,13,INK)
	var sz:=14 if guest else 15
	var lines:=fold_text(c._font,text,sz,381)
	while sz>10 and lines.size()>(2 if guest else 3):
		sz-=1
		lines=fold_text(c._font,text,sz,381)
	var dy:=mini(sz+6,63/maxi(1,lines.size()))
	var base:=y+58+lower/2+sz/3-dy*(lines.size()-1)/2
	for line in lines:
		c.draw_string(c._font,Vector2(130,base),line,HORIZONTAL_ALIGNMENT_LEFT,382,sz,PAPER)
		base+=dy
	var speaking:=age<minf(4.3,text.length()*0.095)
	portrait(c,"player",20,y-5,player,false,mood if player else "happy" if mood=="happy" else "warm",t,speaking)
	portrait(c,key,524,y-5,not player,true,mood,t,speaking)

# A second question is optional. Returning to the room never begins a shift.
const INSIDE:=[
	["처음 여기 오신 날, 누가 도와주셨어요?","저기 복사기 옆에 있는 분이요. 지금은 그분 밭에서 같이 감자를 캐요."],
	["보내는 분 성함은 어디에 적을까요?","왼쪽 위에요. 내가 볼 수 있게 조금만 크게 써 줄래요?"],
	["어느 밭에 심으실 거예요?","햇볕이 제일 먼저 드는 둔덕이요. 해마다 제일 빨리 빨개지거든요."],
	["오래전부터 마을을 돌보셨어요?","처음엔 아버지 뒤를 쫓아다녔어요. 그때 제 일이 손전등을 들고 있는 거였죠."],
	["가장 많이 잃어버리는 건 뭔가요?","검은 우산이요. 다들 자기 우산이라 우기다가 손잡이 보고는 웃고 가요."],
	["제 옆에 앉으실래요? 순서가 오면 같이 가요.","그럼 그래 볼까. 덕분에 오늘은 마음 놓고 앉아 있겠네."],
	["할머니 댁이 멀어요?","저 다리 건너 첫 집이에요. 냄새만 맡고도 벌써 나와 계실걸요."],
	["친구분들 자리도 맡아 드릴까요?","저기 창가요. 해마다 같은 자리에 모여 앉아 사진을 찍거든요."],
	["오늘은 뭘 낚으셨어요?","오늘은 고기 대신 친구를 낚았네요. 다음엔 같이 낚시하러 가기로 했어요."],
	["몇 년 묵은 장이 제일 맛있어요?","우리 엄마가 마지막으로 담근 장이요. 그건 한 숟갈밖에 안 남았어요."],
	["밭에선 누가 첫 그릇을 받아요?","그날 아침 제일 먼저 일하러 나온 사람이요. 오늘은 접니다!"],
	["할머니께서도 찬 커피를 좋아하세요?","저보다 더요. 제 컵에서 얼음만 쏙쏙 빼 가시거든요."],
	["오이로 뭐 해 드시게요?","소금에 살짝 절여서 물기 쪽 짠 다음에 들기름만 넣고 무칠 거예요."],
	["버리기 아까운 호미도 고쳐 쓰세요?","자루만 새로 달면 돼요. 손에 익은 날은 돈 주고도 못 구하죠."],
	["버스가 올 때까지 같이 기다릴까요?","고마워요. 그럼 이거 반씩 먹어요. 아직 따뜻할 때요."],
	["감자 이름이 뭐예요?","싹이 늦게 난 녀석이 ‘느림보’였는데 지금은 걔가 제일 커요."],
	["그림에 쓸 잎은 무슨 색이에요?","초록도 한 가지가 아니더라고요. 아이들은 벌써 일곱 가지나 찾았어요."]]
