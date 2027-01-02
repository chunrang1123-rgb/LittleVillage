extends Control
const RidgeLife=preload("res://scripts/ridge_life.gd")
const Resort=preload("res://scripts/resort_life.gd")
const Shopping=preload("res://scripts/shopping_street.gd")
const FIELD_SIGN:=Vector2(460,158)
const SideStreet=preload("res://scripts/side_street.gd")
var resort:=Resort.new()
var enterprise_view:=preload("res://scripts/crop_enterprise_view.gd").new()
var street_room:=preload("res://scripts/side_room.gd").new()
## Small, walkable rural districts. Each edge's trail marker is a deliberate
## transition point. Farm resources and the simulation clock remain with the host.
signal dure_requested
const DureArt=preload("res://scripts/dure_art.gd")
signal wardrobe_requested
signal sam_requested
signal winter_requested(snow:bool)
const SnowLog=preload("res://scripts/winter_log.gd")
const SnowArt=preload("res://scripts/winter_vista.gd")
var sam_markers:=preload("res://scripts/sam_markers.gd").new()
const SamLand=preload("res://scripts/sam_land.gd")
signal heart_requested(index:int)
signal wild_rescued
signal picnic_requested
signal stall_requested
signal returned(exit_id: String)
signal rest_slept
signal mining_requested
signal fishing_requested(location: String)
signal skills_requested
const Motors=preload("res://scripts/street_art.gd")
const Highstreet=preload("res://scripts/highstreet.gd")
const Vending=preload("res://scripts/vending.gd")
var drink_stop:=-1
var drink_at:=-2.0
var pause_seat:=preload("res://scripts/street_break.gd").new()
var traffic:=preload("res://scripts/traffic.gd").new()
var road_sounds:=preload("res://scripts/road_sounds.gd").new()
var park:=preload("res://scripts/park.gd").new()
var transport:=preload("res://scripts/transport.gd").new()
var board:=preload("res://scripts/board_game.gd").new()
var courts:=preload("res://scripts/court_games.gd").new()
var club:=preload("res://scripts/club_games.gd").new()
var leisure:=preload("res://scripts/leisure.gd").new()
var lobby:=preload("res://scripts/culture_lobby.gd").new()
var _venue:=-1
const District=preload("res://scripts/district.gd")
const CivicWalks=preload("res://scripts/civic_walks.gd")
const Cue=preload("res://scripts/npc_cue.gd")
var tales:=preload("res://scripts/folktales.gd").new()
var porch_visit:=preload("res://scripts/porch_visit.gd").new()
var workplace:=preload("res://scripts/workplace.gd").new()
var counter:=preload("res://scripts/civic_view.gd").new()
const Street=preload("res://scripts/street_people.gd")
const Food=preload("res://scripts/eateries.gd")
var diving:=preload("res://scripts/diving_view.gd").new()
var dining:=preload("res://scripts/dining_view.gd").new()
var estate:=preload("res://scripts/estate_view.gd").new()
var guide:=preload("res://scripts/wayfinder.gd").new()
var market_play:=preload("res://scripts/market_play.gd").new()
var kitchen_day:=preload("res://scripts/market_day.gd").new()
var voyage:=preload("res://scripts/sea_voyage.gd").new()
var riverbed:=preload("res://scripts/boulder_creek.gd").new()
var wildlife:=preload("res://scripts/mountain_life.gd").new()
var wild:=preload("res://scripts/wild_encounter.gd").new()
var _away:=false
var stroll_stop:=-1
var scenery:=District.new()
const CourtyardLife=preload("res://scripts/courtyard_life.gd")
var passing_notice:=preload("res://scripts/passing_notice.gd").new()
const Vista=preload("res://scripts/maeul_hud.gd")
const Square=preload("res://scripts/spring_square.gd")
const Alley=preload("res://scripts/spring_lane.gd")
var chat:=preload("res://scripts/village_chat.gd").new()
const Precinct=preload("res://scripts/precinct.gd")
var streets:=preload("res://scripts/solnae_roads.gd").new()
func precinct_ground()->void:
	Precinct.ground(self,scenery_bounds())

var view:=Rect2(24,53,592,246)
var _extended:=false
var _upland:=false
var lens:=0.67
var _zoom:=1.0

func scene_transform(at:=Vector2.ZERO,rotation_angle:=0.0,amount:=Vector2.ONE)->void:
	draw_set_transform(PLAY.position+(at-PLAY.position)*_zoom,rotation_angle,amount*_zoom)

func sight()->Rect2:
	var bounds:=District.limits(id)
	if bounds==District.OLD: return PLAY
	var span:=PLAY.size/lens
	var top:Vector2=(avatar-span*Vector2(0.5,0.61)).round().clamp(bounds.position,bounds.end-span)
	if _extended:
		# PLAY remains the safe rectangle for labels and hit conversion.
		top=top.clamp(bounds.position+PLAY.position/lens,bounds.end-(Vector2(640,360)-PLAY.position)/lens)
	return Rect2(top,span)

func scenery_bounds()->Rect2:
	if not _extended:return view
	return Rect2(view.position-PLAY.position/_zoom,Vector2(640,360)/_zoom)

func magnify(step:int)->void:
	if _extended or _upland:
		lens=clampf(snappedf(lens+step*0.07,0.01),0.5,1.2)
		queue_redraw()
const VillageDay=preload("res://scripts/village_day.gd")
const RegionalWork=preload("res://scripts/regional_work.gd")
const ResidentArt=preload("res://scripts/resident_art.gd")
const Atmosphere=preload("res://scripts/town_atmosphere.gd")
const NeighborhoodSound=preload("res://scripts/neighborhood_sound.gd")
var district:=VillageDay.new()
var hearts:=preload("res://scripts/heart_walks.gd").new()
var heart_open:=false:
	set(value):
		heart_open=value
		_memo_area=""
var sound:=NeighborhoodSound.new()
var listening:=true
var _conversing:=""
var clue_line:=""
var _last_dialogue:=""
var _speech_left:=0.0
var _arrived_at:=0.0
var _memo_time:=-1.0
var _memo_area:=""
var _memo_day:=0
var _visitors:Array=[]
# Conversation badges remember this play session, not a reward or a save flag.
var _greetings:={}
var _npc_obstacles:Array=[]
# The stall rectangle is shared by the market painting and mouse picking.
const MARKET_STALL := Rect2(1626,327,86,64)
const TOWN_PROPS := [
	[4,178,-453,60,55],[5,1928,-471,86,62],[6,1149,470,85,74],[7,897,424,71,71],
	[8,625,-40,37,26],[9,1003,21,32,26],[11,211,435,50,30],[11,2068,504,52,29]
]
const VILLAGE_PROPS := [
	Rect2(154,-487,49,34),Rect2(1893,-510,70,39),Rect2(187,414,48,20),
	Rect2(1631,353,76,30),Rect2(895,409,12,11),Rect2(2044,483,47,18)
]

const Actor = preload("res://scripts/rural_actor.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const FriendArt=preload("res://scripts/companion_art.gd")
const PetArt = preload("res://scripts/guardian_art.gd")
const Light = preload("res://scripts/seasonal_light.gd")
const Shore = preload("res://scripts/shore_life.gd")

const INK := Color("#182b30")
const CREAM := Color("#fff2d2")
const GOLD := Color("#f2d58e")
const PLAY := Rect2(24,53,592,246)
const REACH := 33.0
# Purely pictorial patches break up repeated atlas patterns. None changes the
# walkable domain: paths, navigation gates and collision remain authoritative.
const GROUND_PATCHES := {
	"village":[[7,Rect2(27,57,65,68)],[4,Rect2(202,71,80,73)],[7,Rect2(352,82,91,63)],[7,Rect2(35,211,70,78)],[4,Rect2(242,216,70,82)],[7,Rect2(510,208,99,87)]],
	"coast":[[7,Rect2(48,56,135,92)],[5,Rect2(320,96,157,202)],[7,Rect2(44,215,183,79)],[4,Rect2(220,57,119,88)]],
	"creek":[[4,Rect2(31,54,113,69)],[7,Rect2(159,56,123,65)],[7,Rect2(376,57,233,75)],[4,Rect2(29,244,190,53)],[7,Rect2(402,246,201,52)]],
	"reservoir":[[5,Rect2(124,86,479,26)],[4,Rect2(28,111,72,138)],[7,Rect2(172,261,219,36)]],
	"backmountain":[[0,Rect2(239,54,158,95)],[7,Rect2(207,209,215,87)],[0,Rect2(24,166,138,40)]],
	"range":[[4,Rect2(24,156,158,54)],[0,Rect2(408,153,196,60)],[4,Rect2(219,216,223,80)]],
	"westfield":[[7,Rect2(24,55,61,98)],[7,Rect2(255,58,116,91)],[4,Rect2(563,78,50,70)],[7,Rect2(25,213,64,79)],[7,Rect2(257,211,124,85)]],
	"plain":[[7,Rect2(29,56,286,18)],[7,Rect2(340,56,269,21)],[7,Rect2(27,207,58,90)],[4,Rect2(542,207,72,91)]],
	"meadow":[[0,Rect2(35,58,151,45)],[4,Rect2(24,215,92,81)],[0,Rect2(167,67,111,101)],[0,Rect2(362,90,252,32)],[0,Rect2(474,161,130,62)]],
}
const GROUND_ART := {"village":0,"coast":5,"creek":0,"reservoir":0,"backmountain":4,"range":6,"westfield":0,"plain":0,"meadow":7}
# The mineral paths, embankments and broad village lanes match the same
# collision map as the older prototype. Rectangular collision footprints
# remain stable; roofs, grass and painted canopies are presentation only.
const PATHS := {
	"village":[Rect2(24,156,592,46),Rect2(298,53,44,246),Rect2(102,118,85,49),Rect2(449,119,78,46),Rect2(426,195,78,61)],
	"coast":[Rect2(24,160,414,40),Rect2(337,165,55,134)],
	"creek":[Rect2(24,125,285,38),Rect2(296,53,65,246),Rect2(350,141,135,36)],
	"reservoir":[Rect2(24,61,592,36),Rect2(60,77,53,181),Rect2(106,251,486,31)],
	"backmountain":SamLand.MOUNTAIN_PATHS.backmountain,
	"range":SamLand.MOUNTAIN_PATHS.range,
	"westfield":[Rect2(24,158,592,44),Rect2(291,53,58,246)],
	"plain":[Rect2(24,156,592,48),Rect2(301,53,38,174)],
	"meadow":[Rect2(298,53,44,134),Rect2(298,64,318,28),Rect2(310,122,306,36)],
}
const DECORATIONS := {
	"village":[[15,Vector2(86,128),Vector2(29,26)],[15,Vector2(554,136),Vector2(34,29)],[12,Vector2(45,281),Vector2(44,31)],[5,Vector2(596,289),Vector2(46,48)]],
	"coast":[[12,Vector2(97,107),Vector2(41,28)],[4,Vector2(85,267),Vector2(51,66)],[13,Vector2(433,138),Vector2(35,29)],[13,Vector2(433,254),Vector2(34,30)]],
	"creek":[[5,Vector2(252,113),Vector2(45,50)],[12,Vector2(202,183),Vector2(43,27)],[13,Vector2(532,185),Vector2(47,25)],[4,Vector2(567,278),Vector2(48,55)]],
	"reservoir":[[13,Vector2(138,146),Vector2(30,28)],[5,Vector2(56,132),Vector2(48,54)],[12,Vector2(479,292),Vector2(46,29)]],
	"backmountain":[[14,Vector2(253,200),Vector2(34,28)],[7,Vector2(393,247),Vector2(34,25)],[12,Vector2(267,144),Vector2(38,26)]],
	"range":[[7,Vector2(230,272),Vector2(65,43)],[7,Vector2(418,279),Vector2(47,34)]],
	"westfield":[[14,Vector2(49,276),Vector2(33,26)],[6,Vector2(345,101),Vector2(41,49)],[15,Vector2(574,226),Vector2(34,29)]],
	"plain":[[5,Vector2(334,99),Vector2(41,46)],[12,Vector2(80,215),Vector2(44,29)],[7,Vector2(592,283),Vector2(43,36)]],
	"meadow":[[12,Vector2(100,119),Vector2(48,38)],[12,Vector2(218,155),Vector2(36,27)],[6,Vector2(59,264),Vector2(51,58)],[13,Vector2(462,229),Vector2(38,28)],[12,Vector2(543,188),Vector2(37,27)]]
}
# Atlas frame in neighbors, then the original characters frame as fallback.
const NPC_ART := {
	"village":Vector2i(1,3), "coast":Vector2i(2,15), "creek":Vector2i(3,15),
	"reservoir":Vector2i(4,11), "backmountain":Vector2i(5,3), "range":Vector2i(6,15),
	"westfield":Vector2i(7,7), "plain":Vector2i(8,3), "meadow":Vector2i(9,7),
	"seeds":Vector2i(10,11), "feed":Vector2i(11,15), "food":Vector2i(12,7), "market":Vector2i(13,3),
}
const IDS := ["village","coast","creek","reservoir","backmountain","range","westfield","plain","meadow"]
const TITLES := {
	"village":"솔내마을","coast":"동쪽 바닷가","creek":"골짜기 계곡","reservoir":"산울 저수지와 댐",
	"backmountain":"마을 뒷산","range":"깊은 산 · 태백","westfield":"서쪽 경작지","plain":"너른 고원 평야","meadow":"남서쪽 물빛 초원"}
const PALETTES := {
	"village":["#86aa6f","#a5bf7a","#d4bc8e"],
	"coast":["#b9c08d","#d0cc9c","#e4ceb3"],
	"creek":["#75a67c","#96bc86","#caba8f"],
	"reservoir":["#819d8b","#a7b997","#c7ba9c"],
	"backmountain":["#608c6c","#789f75","#b5a47c"],
	"range":["#90998a","#aeb1a0","#bcb19c"],
	"westfield":["#a6ac6c","#c5c58b","#d8bd87"],
	"plain":["#b4ba74","#d1cc8c","#c5ae7f"],
	"meadow":["#8db576","#b1c994","#c5b88b"]}
# Entrances are always open 34-pixel interaction zones. Opposing travel
# endpoints share the same edge or bridge and never spawn inside obstacles.
const GATES := {
	"village":[["farm",Vector2(45,180),"농장"],["coast",Vector2(District.TOWN.end.x-21,180),"바닷가"]],
	"coast":[["village",Vector2(45,180),"솔내마을"]],
	"creek":[["farm",Vector2(320,67),"농장"],["reservoir",Vector2(320,285),"저수지"],["meadow",Vector2(45,143),"초원"]],
	"reservoir":[["creek",Vector2(320,67),"계곡"]],
	"backmountain":[["farm",Vector2(320,285),"농장"],["range",Vector2(1362,410),"깊은 산"]],
	"range":[["backmountain",Vector2(320,285),"뒷산"]],
	"westfield":[["farm",Vector2(595,180),"농장"],["plain",Vector2(-731,180),"평야"],["meadow",Vector2(320,590),"초원"]],
	"plain":[["westfield",Vector2(595,180),"경작지"]],
	"meadow":[["westfield",Vector2(320,67),"경작지"],["creek",Vector2(595,143),"계곡"],["farm",Vector2(595,76),"농장"]],
}
# Obstacle rectangles mirror drawn solid houses, forests, water and fields.
const BLOCKERS := {
	"village":[Rect2(439,-168,106,60),Rect2(1083,-90,105,51),Rect2(1719,-196,106,64),Rect2(558,520,116,42)],
	"coast":[Rect2(441,53,175,246),Shore.HOUSE,Shore.SHED,Shore.RACK,Shore.NET],
	"creek":[Rect2(24,191,253,43),Rect2(362,191,254,43)],
	"reservoir":[Rect2(144,104,448,133),Rect2(24,267,124,32)],
	"backmountain":SamLand.MOUNTAIN_BLOCKERS.backmountain,
	"range":SamLand.MOUNTAIN_BLOCKERS.range,
	"westfield":[Rect2(83,72,174,70),Rect2(382,71,180,72),Rect2(79,220,176,64),Rect2(384,220,178,65)],
	"plain":[Rect2(49,73,262,74),Rect2(354,76,230,68),Rect2(84,223,454,57)],
	"meadow":[Rect2(124,193,150,42),Rect2(274,211,168,44),Rect2(441,236,175,42)]}
const NPC := {
	"village":["마을 이장님",Vector2(855,245),"이웃과 인사하고 오일장에도 가 보렴. 장은 다섯 날 간격으로 열리지."],
	"coast":["해변지기",Vector2(366,182),"동쪽 잔교에선 찌를 흘리거나, 저 멀리 원투로 던져 보렴."],
	"creek":["계곡 안내인",Vector2(107,103),"물살이 빠른 곳보다 잔잔한 곳에서 물고기를 기다려 보렴."],
	"reservoir":["댐 관리인",Vector2(359,269),"이곳은 산에서 흘러온 물이 모이는 곳이란다. 물가에서는 항상 조심하렴."],
	"backmountain":["산지기",Vector2(347,151),"봄 나물은 어린 싹을 남겨야 다음 해에도 만날 수 있단다."],
	"range":["산악 안내인",Vector2(286,151),"광산에는 위험한 곳이 있으니 체력과 마나를 챙겨 가렴."],
	"westfield":["텃밭 이웃",Vector2(318,170),"서쪽 농지의 흙은 햇빛을 듬뿍 받는다. 씨앗은 마을에서 준비해 오렴."],
	"plain":["고원 농부",Vector2(325,174),"큰 밭에서는 한 해의 수확을 기다리는 농부도 많단다."],
	"meadow":["초원지기",Vector2(357,115),"연못과 꽃밭에는 새와 작은 동물들이 자주 찾아오지. 천천히 걸어 보렴."]}
const NPC_SEASON_LINES := {
	"Spring":{
		"village":"산벚꽃이 피면 마을 어른들도 마당을 쓸다가 담장 밖을 한 번 더 내다본단다.",
		"coast":"산에는 새잎이 돋는데, 동해 바람은 아직 소매 속까지 파고들어.",
		"creek":"눈 녹은 물이 불어나면 다리 한가운데서 듣는 소리부터 달라져.",
		"reservoir":"나는 아침마다 댐 위를 걸으며 산에서 내려온 물빛을 살펴.",
		"backmountain":"낙엽 밑에 냉이가 올라왔더라. 봄엔 땅 가까운 곳부터 눈에 들어오지.",
		"range":"볕 드는 비탈은 벌써 봄인데, 그늘로 돌아서면 산에 눈이 남아 있어.",
		"westfield":"처음 밭을 갈고 나서 고랑이 반듯하면 한참을 서서 보게 돼요.",
		"plain":"아침 서리가 걷히면 감자밭을 둘러봐. 낮볕이 드는 쪽이 먼저 마르지.",
		"meadow":"버들가지에 새잎이 나면 물가가 훤해져. 새들도 그때부터 부쩍 자주 와.",
	},
	"Summer":{
		"village":"해가 길어져서 밭일을 마치고도 골목에서 서로 얼굴을 볼 수 있구나.",
		"coast":"한낮에는 물이 눈부셔. 저녁에 바닷바람이 돌아오면 한결 시원하고.",
		"creek":"소나기가 지나간 뒤에는 다리 밑 돌까지 물소리가 커져.",
		"reservoir":"장맛비가 이어지면 아침과 저녁에 댐에서 보이는 물빛이 달라져.",
		"backmountain":"비 온 뒤 소나무 아래를 지나면 젖은 솔잎 냄새가 진해.",
		"range":"한낮에도 산등성이에 서면 땀이 금세 식어. 잠깐 여기서 쉬어 가렴.",
		"westfield":"해가 기울고 나서 고추를 따면, 그제야 흙 열기가 조금 가라앉아요.",
		"plain":"고원은 저녁 공기가 금세 서늘해져. 밭에서 돌아올 땐 겉옷을 챙겨.",
		"meadow":"한낮엔 잠잠하다가 해가 낮아지면 연못가에서 풀벌레가 한꺼번에 울어.",
	},
	"Autumn":{
		"village":"오일장에 햇곡식이 나오면 동네 사람들이 서로 첫 수확 이야기를 꺼내지.",
		"coast":"가을 해는 일찍 지는데, 파도 소리는 해가 진 뒤에도 골목까지 들려.",
		"creek":"낙엽이 바위 뒤에 모였다가 물살이 세지면 줄지어 떠내려가.",
		"reservoir":"저녁엔 반대편 산의 단풍이 물에 비쳐서 댐 난간에서 오래 보게 돼.",
		"backmountain":"산양삼을 심으려고? 안개가 드는 숲그늘을 찾아봐. 산바람까지 들면 더 좋지.",
		"range":"등성이가 먼저 붉어져. 산 아래가 물들 때쯤엔 위쪽 잎이 다 떨어지고.",
		"westfield":"햇볕에 널어 둔 고추를 저녁 전에 거둬요. 이슬 들기 전에 들여놔야죠.",
		"plain":"내년 봄에 인삼 심을 밭이면 호밀부터 뿌려 봐요. 겨울에 흙이 맨살을 드러내지 않게요.",
		"meadow":"마른 풀 사이로 바람이 지나가는 게 들려. 여름엔 풀벌레 소리가 덮었는데.",
	},
	"Winter":{
		"village":"눈 내린 아침엔 집 앞 길부터 쓸어. 옆집 대문 앞까지 쓸고 오곤 하지.",
		"coast":"겨울 바람은 매섭지만 맑은 날엔 저 먼 수평선까지 선명히 보여.",
		"creek":"계곡 가장자리는 희게 얼어도 깊은 데서는 물소리가 계속 나.",
		"reservoir":"새벽에는 제방 난간부터 하얗게 서리가 내려. 해가 들면 손 닿는 곳부터 녹아.",
		"backmountain":"밤새 눈이 내리면 아침에 작은 발자국이 솔숲 안쪽으로 이어져 있어.",
		"range":"산마루에서 눈썰매를 타고 내려오면 뜨끈한 어묵국물이 생각나지.",
		"westfield":"빈 밭이 잠잠해요. 마루에 앉아 지난해 어느 이랑이 좋았는지 떠올려요.",
		"plain":"들바람에 눈이 한쪽으로 몰려. 하얀 밭에도 고랑 자리가 어렴풋이 보여.",
		"meadow":"마른 줄기 위에 눈이 얹히면 바람 지나는 모양이 풀밭에 고스란히 남아.",
	},
}
const VILLAGE_SUPPLY_FEET := [Vector2(1752,405),Vector2(1794,405)]
# The delivered goods are pictured in the village in order-list order.
const VILLAGE_SUPPLIES := {
	"Spring":{
		"thanks":"덕분에 봄 장터가 푸짐하겠어.",
		"orders":[["냉이와 달걀",4,["eggs"]],["산더덕과 장작·퇴비",8,["wood","compost"]]],
	},
	"Summer":{
		"thanks":"더운 날 일하는 이들에게 큰 보탬이야.",
		"orders":[["풋콩과 우유",5,["milk"]],["풋콩과 오리알·장작",5,["duck_eggs","wood"]]],
	},
	"Autumn":{
		"thanks":"덕분에 가을 장이 넉넉해졌어.",
		"orders":[["단호박과 장작",6,["wood"]],["산더덕과 양털",8,["wool"]]],
	},
	"Winter":{
		"thanks":"덕분에 겨울을 든든히 나겠어.",
		"orders":[["배추와 우유",7,["milk"]],["배추와 장작·철",7,["wood","iron"]]],
	},
}
const SHOPS := [
	["동네 마트·씨앗",Vector2(492,-82),"seeds"],
	["철물점·사료",Vector2(1136,-20),"feed"],
	["편의점·먹거리",Vector2(1772,-103),"food"],
	["중앙시장 오일장",Vector2(1669,399),"market"],
]
const STALL_BUTTON := Rect2(338,80,182,24)
const FISHING := {"coast":Vector2(424,204),"creek":Vector2(442,172),"reservoir":Vector2(450,86)}
const MINE := Vector2(1710,165)
const GOBLIN := Vector2(219,174)
const HILLSIDE := Vector2(286,218)
const HILLSIDE_ART := {
	"springbell":["crops",4], "honeybean":["crops",5],
	"shiitake":["market_life",2], "wood":["market_life",4],
}
var id := ""
var avatar := Vector2(45,180)
var facing := Vector2.DOWN
var walking := false
var pet_position := Vector2.ZERO
# Travelling family is part of the render queue only. A party member never
# replaces a resident, a conversation target, or a pet in the mountain scene.
var hiker:Dictionary={}
var suspended := false:
	set(value):
		suspended = value
		if value:riverbed.stop()
		wild.fx.visible=not value and wild.index>=0
		sound.listen(listening and not value)
		road_sounds.listen(listening and not value and not _away)
		if value:
			_keys.clear()
			walking = false
var step_phase := 0.0
var message := ""
var _farm
var _font := SystemFont.new()
var _keys: Dictionary = {}
var trade:=preload("res://scripts/village_trade.gd").new()
var _shop := ""
var _shop_seed := "carrot"
var _clock := 0.0
var _active := false
# Cache clipped polygon geometry, not scene state. Each region's textures are
# painted in world coordinates even where curved patches intersect one another.
var _brush_cache: Dictionary = {}
var _foliage_cache: Dictionary = {}
var _grove_cache: Dictionary = {}


var fish_album:=preload("res://scripts/fish_album.gd").new()
var story_view:=preload("res://scripts/rumor_view.gd").new()
const Hills=preload("res://scripts/hill_stamps.gd")
const HillStops=preload("res://scripts/hill_stops.gd")
const HillVisitors=preload("res://scripts/hill_visitors.gd")
var rooms:=preload("res://scripts/hill_rooms.gd").new()
var outing_game:=preload("res://scripts/hill_games.gd").new()
const CouncilStreet=preload("res://scripts/council_street.gd")
var council_view:=preload("res://scripts/council_view.gd").new()

func _init() -> void:
	add_child(sound)
	add_child(riverbed)
	add_child(road_sounds)
	lobby.play.connect(func(): _play_leisure(lobby.activity))
	add_child(wild.fx)
	for modal in [dining,estate,guide,diving,counter,tales,kitchen_day,market_play,workplace,porch_visit,lobby,leisure,transport,club,courts,board,council_view,enterprise_view,street_room,rooms,outing_game,story_view,fish_album]:
		add_child(modal)
		modal.closed.connect(_resume)

func _resume()->void:
	chat.close(self)
	_memo_area=""
	suspended=false
	_keys.clear()
	message=""
	queue_redraw()

func browsing()->bool:
	return chat.turn>0 or wildlife.page>=0 or fish_album.visible or story_view.visible or enterprise_view.visible or street_room.visible or rooms.visible or outing_game.visible or council_view.visible or board.visible or club.visible or courts.visible or transport.visible or lobby.visible or leisure.visible or park.playing or porch_visit.visible or workplace.visible or heart_open or kitchen_day.visible or market_play.visible or voyage.mode in ["choose","gear","sail"] or tales.visible or counter.visible or dining.visible or estate.visible or guide.visible or diving.visible

func _office()->int:
	if id=="village":
		for i in District.PUBLIC.size():
			if _near(District.entrance(District.public_foot(i))): return i
	return -1

func _site()->int:
	if not _extended: return -1
	var anchors:Array=District.DINERS if id=="village" else District.SITES
	for i in anchors.size():
		if _near(District.entrance(anchors[i])): return i
	return -1

func _job_site()->int:
	if id!="village" or not _shop.is_empty(): return -1
	var office:=_office()
	if office>=0: return office
	var place:=_site()
	if place>=0: return place+6
	for i in 3:
		if _near(SHOPS[i][1]): return 12+i
	for i in District.SCHOOL_FEET.size():
		if _near(District.entrance(District.SCHOOL_FEET[i])): return 15+i
	return -1

func _porch_site()->int:
	if id=="village" and _shop.is_empty():
		for i in 16:
			if _near(porch_visit.door(self,i)): return i
	return -1

func _visit_home(i:int)->void:
	suspended=true
	porch_visit.open_view(_farm,i,listening)
	porch_visit.news=""
	if chat.story>=0 and chat.NEWS[chat.story][0]==i:
		porch_visit.news=chat.NEWS[chat.story][3]

func _enter_work(i:int)->void:
	suspended=true
	walking=false
	_keys.clear()
	workplace.open_view(_farm,i,listening)

func _visit(i:int)->void:
	if id=="village" and not Food.is_open(i,_farm):
		message="%s 영업시간  ·  %s" % [Food.PLACES[i].title,Food.PLACES[i].hours]
		return
	suspended=true
	if id=="village": dining.open_view(_farm,i)
	else: estate.open_view(_farm,i)

func bank()->String:
	if id in ["backmountain","range"]:
		return District.Trail.shore(id,avatar)
	if id=="village":
		return "river" if absf(avatar.x-District.river(avatar.y))<=72 else ""
	if id in ["coast","reservoir","creek","meadow"]:
		for rect in BLOCKERS[id]:
			if id in ["coast","reservoir"] and rect!=BLOCKERS[id][0]:break
			if avatar.distance_to(avatar.clamp(rect.position,rect.end))<=40:
				return "pond" if id=="meadow" else id
	return ""

func _dive()->void:
	var zone:="river" if id=="village" and bank()=="river" else id
	if zone not in diving.AREAS: return
	if _farm.dive_day>=_farm.day:
		message="오늘 잠수는 마쳤어요. 내일 다시 오세요."
		queue_redraw()
		return
	if diving.open_view(_farm,zone,listening): suspended=true

func _guide()->void:
	if not _extended: return
	suspended=true
	guide.open_view(self)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true
	close_region()

func open_region(farm, destination: String) -> bool:
	if not IDS.has(destination) or farm == null:
		return false
	_farm = farm
	_active = true
	_keys.clear()
	_shop = ""
	suspended = false
	_change(destination, "farm")
	show()
	set_process(true)
	return true

func close_region() -> void:
	chat.reset(self)
	heart_open=false
	traffic.reset(null)
	voyage.clear()
	wild.reset("")
	hiker.clear()
	wildlife.reset()
	riverbed.stop()
	guide.reset()
	for modal in [dining,estate,diving,counter,tales,kitchen_day,market_play,workplace,porch_visit,lobby,leisure,transport,club,courts,board,council_view,enterprise_view,street_room,rooms,outing_game,story_view,fish_album]: modal.close_view()
	sound.reset()
	road_sounds.reset()
	pause_seat.reset()
	park.reset()
	transport.kind="walk"
	_memo_area=""
	_active = false
	suspended = false
	walking = false
	_shop = ""
	_keys.clear()
	_farm = null
	set_process(false)
	hide()

func market_day() -> bool:
	return _farm != null and _farm.day % 5 == 0

func _change(destination: String, origin: String) -> void:
	passing_notice.clear()
	chat.reset(self)
	id = destination
	resort=Resort.new()
	traffic.reset(_farm if id=="village" else null)
	voyage.clear()
	wild.reset(id,_farm.day)
	hiker.clear()
	wildlife.reset()
	riverbed.stop()
	guide.reset()
	_extended=id in ["village","westfield"]
	if id=="village":streets.bake(District.TOWN_ROADS)
	_upland=id in ["range","backmountain"]
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED if _extended or _upland else CanvasItem.TEXTURE_REPEAT_DISABLED
	_arrived_at=_clock
	sound.reset()
	road_sounds.reset()
	pause_seat.reset()
	park.reset()
	transport.kind="walk"
	_memo_area=""
	_last_dialogue=""
	_conversing=""
	_speech_left=0.0
	# If entering an area from a neighbour, place the player just inside
	# the corresponding trail. E will work again when the player approaches.
	for entry in GATES[id]:
		if entry[0] == origin:
			var gate: Vector2 = entry[1]
			var toward := (District.limits(id).get_center() - gate).normalized()
			if _upland and gate.x==320: toward=Vector2.UP
			avatar = (gate + toward * 13.0).round()
			# Keep tall painted characters clear of the top title bar at arrival.
			if avatar.y < 90.0 and not blocked(Vector2(avatar.x,90.0)):
				avatar.y = 90.0
			pet_position = avatar + toward * 16.0
			_follow_family(0.0,0.0)
			message = TITLES[id] + "에 도착했습니다."
			queue_redraw()
			return
	# Direct region opening uses the first trail rather than placing the
	# player on an NPC or deep inside the terrain.
	var gate: Vector2 = GATES[id][0][1]
	var inward := (District.limits(id).get_center()-gate).normalized()
	if _upland and gate.x==320: inward=Vector2.UP
	avatar = (gate+inward*13.0).round()
	if avatar.y < 90.0 and not blocked(Vector2(avatar.x,90.0)):
		avatar.y = 90.0
	if blocked(avatar): avatar = gate
	pet_position = avatar+inward*16.0
	_follow_family(0.0,0.0)
	message = TITLES[id] + "에 도착했습니다."
	queue_redraw()

func _follow_family(speed:float,dt:float)->void:
	if not _upland: return
	var kid:int=_farm.party.member
	if not _farm.party.adult(_farm,kid):
		hiker.clear()
		return
	var side:float=1.0 if facing.x<0 else -1.0
	var offsets:=[Vector2(34*side,17),Vector2(34*side,-17),Vector2(-34*side,17),Vector2(-34*side,-17),Vector2(0,34),Vector2(0,-34)]
	var goal:Vector2=avatar
	# Pick a reachable shoulder of the trail, never through a rock or pond.
	for offset in offsets:
		var dest:Vector2=avatar+offset
		if pet_position.distance_to(dest)<20: continue
		if wild._ray(self,avatar,dest).is_equal_approx(dest):
			goal=dest
			break
	if hiker.is_empty() or hiker.kid!=kid:
		hiker={"kid":kid,"id":"party","pos":goal,"frame":_farm.party.HIKERS[kid],"sheet":"neighbors",
			"activity":"scout","covered":true,"walking":false,"phase":0.0,"opacity":1.0,"facing":Vector2.RIGHT}
	var start:Vector2=hiker.pos
	var next:=start
	if start.distance_to(avatar)>110 or blocked(start):
		next=goal
	elif start.distance_to(goal)>3:
		next=wild._ray(self,start,start.move_toward(goal,maxf(92,speed*1.25)*dt))
		if dt>0 and next.is_equal_approx(start):
			next=wild._ray(self,start,start.move_toward(avatar,maxf(92,speed*1.25)*dt))
	hiker.walking=next.distance_to(start)>0.01
	hiker.phase+=next.distance_to(start)*TAU/21
	hiker.pos=next
	hiker.facing=next.direction_to(wild.pos) if wild.active else start.direction_to(next) if hiker.walking else next.direction_to(avatar)
	hiker.opacity=0.48 if next.distance_to(avatar)<18 else 1.0

func blocked(p: Vector2) -> bool:
	if not District.limits(id).grow(-6.0).has_point(p) or District.blocked(id,p):
		return true
	if id=="village":
		if Square.blocked(p) or Shopping.blocked(p):return true
		if Rect2(3725,2000,79,60).has_point(p) or Precinct.blocked(p):return true
		for prop in VILLAGE_PROPS:
			if prop.grow(5.0).has_point(p): return true
	if id=="creek" and Resort.blocked(p): return true
	for obstacle in BLOCKERS.get(id, []):
		if obstacle.grow(5.0).has_point(p):
			return true
	return false

func move(amount: Vector2) -> void:
	if not _active or suspended or not _shop.is_empty() or not amount.is_finite():
		return
	# Subdivision prevents tunnelling at high movement speed or low FPS.
	var dist := minf(amount.length(), 240.0)
	var unit := amount.normalized()
	var count := maxi(1, ceili(dist/4.0))
	var start := avatar
	var slide := Vector2.ZERO
	for n in range(count):
		var next := start + unit * (dist*(n+1)/count)
		var px := Vector2(next.x+slide.x,avatar.y)

		if not blocked(px):
			avatar.x = px.x
		else: slide.x=avatar.x-next.x
		var py := Vector2(avatar.x,next.y+slide.y)
		if not blocked(py):
			avatar.y = py.y
		else: slide.y=avatar.y-next.y
	if amount.length_squared() > 0.0:
		chat.close(self)
		facing = amount.normalized()
	_clear_shore_line()
	queue_redraw()

func _process(delta: float) -> void:
	if not _active or suspended or _away:
		return
	_clock += delta
	if chat.turn>0:
		queue_redraw()
		return
	if wildlife.page>=0:
		queue_redraw()
		return
	if voyage.mode!="":
		voyage.advance(self,delta)
		return
	if id=="village" and _shop.is_empty():
		passing_notice.step(avatar,delta)
		traffic.advance(delta,_farm,avatar,residents())
		if listening: road_sounds.advance(delta,avatar,traffic.vehicles)
		park.advance(self,delta)
		if park.playing:
			walking=false
			queue_redraw()
			return
	if id=="village" and _shop.is_empty() and listening:
		sound.advance(delta,avatar,residents(),_farm.minute_of_day,_farm.weather_name())
	if _speech_left>0:
		_speech_left=maxf(0,_speech_left-delta)
		if _speech_left==0:
			chat.close(self)
			if message==_last_dialogue: message=""
			_conversing=""
			clue_line=""
	_clear_shore_line()
	var speed:float=_farm.travel.SPEED.get(transport.kind,_farm.rider.speed(_held([KEY_SHIFT])))
	if transport.kind=="walk" and not _farm.rider.mounted:speed*=_farm.wardrobe.speed(_farm.weather_name())
	var direction := Vector2(
		int(_held([KEY_D,KEY_RIGHT]))-int(_held([KEY_A,KEY_LEFT])),
		int(_held([KEY_S,KEY_DOWN]))-int(_held([KEY_W,KEY_UP])))
	if guide.strolling and direction==Vector2.ZERO and _shop.is_empty():
		var prev:Vector2=avatar
		guide.step_walk(speed,delta)
		walking=prev.distance_to(avatar)>0.01
		if walking:step_phase+=delta*float(_farm.rider.animation_rate(_held([KEY_SHIFT])))
	elif direction != Vector2.ZERO and _shop.is_empty():
		if guide.strolling:guide.cancel_pin()
		var previous_position := avatar
		move(direction.normalized() * speed * delta)
		if transport.kind!="walk":
			_farm.travel.spend(transport.kind,avatar.distance_to(previous_position))
			if not _farm.travel.ready(transport.kind):
				transport.kind="walk"
				message="잔량이 없어 걸어서 이동해요. P 자전거   ·   G 주유소 길 안내"
		walking = avatar.distance_squared_to(previous_position) > 0.001
		step_phase += delta * float(_farm.rider.animation_rate(_held([KEY_SHIFT])))
	else:
		walking = false
		step_phase = 0.0
	if _upland:
		_follow_family(speed,delta)
		wildlife.advance(self,delta)
	if _upland or id=="village":
		riverbed.follow(self,delta)
	if wild.advance(self,delta):
		var source:=id
		close_region()
		returned.emit(source)
		wild_rescued.emit()
		return
	if _extended: guide.follow()
	if _farm.frontier:
		pet_position=_farm.companion.follow(pet_position,avatar,id,speed,delta,blocked)
	else:
		var pet_goal := avatar - facing * (32.0 if _farm.rider.mounted else 25.0)
		var bounds:=District.limits(id)
		pet_goal = pet_goal.clamp(bounds.position + Vector2(12,12),bounds.end - Vector2(12,12))
		pet_position = pet_position.move_toward(pet_goal,maxf(20.0,speed)*delta*1.6)
	queue_redraw()

func _held(keys: Array) -> bool:
	for key in keys:
		if _keys.get(key,false):
			return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		riverbed.stop()
		park.cancel_input()
		road_sounds.listen(false)
		_keys.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away=false
		road_sounds.listen(listening and not suspended)

func at_market() -> bool:
	return _active and visible and id == "village" and _shop in ["","market"] and _near(SHOPS[3][1])

func _visit_kitchen()->void:
	if not _active or suspended or id!="village" or _shop not in ["","market"]: return
	if not _near(SHOPS[3][1]):
		message="M 지도에서 0 → Enter로 중앙시장을 찾아가세요."
	elif not _farm.market_class_open():
		message="장터 부엌과 풍물마당은 첫날과 오일장에 열려요. 오전 8시부터 오후 6시 전까지 오세요."
	else:
		_shop=""
		_keys.clear()
		walking=false
		suspended=true
		if not kitchen_day.open_view(_farm,listening): suspended=false
	queue_redraw()

func _request_stall() -> void:
	if not _active or suspended or id!="village" or not _near(SHOPS[3][1]): return
	if _shop not in ["","market"]: return
	if not market_day():
		message = "다음 오일장까지 %d일 남았어요." % (5-_farm.day%5)
		queue_redraw()
		return
	_shop = ""
	_keys.clear()
	walking = false
	message = "장날에는 직접 내놓은 물건에 덤값을 받아요."
	queue_redraw()
	stall_requested.emit()

func _arts()->int:
	if id=="village":
		for j in District.ARTS.size():
			if _near(District.entrance(District.ARTS[j])):return j
	return -1

func _play_leisure(activity:int)->void:
	suspended=true
	if activity<6: leisure.open_view(_farm,activity,listening)
	elif activity<8: courts.open_view(_farm,activity,listening)
	elif activity<10: club.open_view(_farm,activity,listening)
	else: board.open_view(_farm,activity,listening)

func _machine()->int:
	if id=="village":
		for i in District.STOPS.size():
			if avatar.distance_to(Vending.foot(District,i))<=31:return i
	return -1

func _drink()->String:
	if _farm.weather_name()=="Rain":return "따뜻한 생강차"
	return ["매실 냉차","시원한 오미자차","차가운 수정과","따뜻한 유자차"][_farm._season_index()]

func _vend(stop:int)->void:
	if _clock-drink_at<1.65:return
	var v=_farm.vitals
	if v.stamina==v.max_stamina and v.mana==v.max_mana:
		message="기력과 마나가 가득 찼어요. 돈은 아껴 둘게요."
		return
	if _farm.coins<30:
		message="음료는 30원이에요. 옆 정류장 벤치에서는 무료로 쉴 수 있어요."
		return
	var a:int=v.stamina
	var b:int=v.mana
	_farm.coins-=30
	v.recover(8,0,3)
	drink_at=_clock
	drink_stop=stop
	road_sounds.cue("checkout")
	message="%s  ·  30원 결제  ·  기력 +%d   마나 +%d"%[_drink(),v.stamina-a,v.mana-b]

func _outings(key:int)->bool:
	if id!="village" or not _shop.is_empty():return false
	match key:
		KEY_P: transport.open_view(self)
		KEY_G:
			if _near(District.GAS): transport.open_view(self,"fuel")
			else: guide.track(self,-1,"솔내주유소",District.GAS)
		KEY_L:
			var shop:=transport.service(self)
			if shop!="":transport.open_view(self,shop)
			else:message="마트·농협 앞에서 06~20시, 또는 정차한 배달차 곁에서 L을 눌러요."
		KEY_X:
			_farm.rider.dismount()
			transport.kind="walk"
			message="걸어서 이동해요."
		KEY_E,KEY_F:
			_venue=_arts()
			if _venue>=0:
				transport.kind="walk"
				_farm.rider.dismount()
				suspended=true
				if key==KEY_F:_play_leisure(9 if _venue==7 else _venue)
				else:lobby.open_view(_farm,_venue,listening)
			elif key==KEY_E and _machine()>=0:_vend(_machine())
			elif _near(District.GAS):transport.open_view(self,"fuel")
			elif key==KEY_E and transport.stop(avatar):transport.open_view(self,"bus")
			elif key==KEY_E and park.interact(self):
				_keys.clear()
				walking=false
			else:return false
		_:return false
	queue_redraw()
	return true

func at_dure()->bool:
	return _active and not _away and _farm!=null and _farm.frontier and id=="village" and _shop.is_empty() and avatar.distance_to(Square.CENTER)<=145.0

func _input(event: InputEvent) -> void:
	if not visible or not _active or suspended or _away:
		return
	if wildlife.page>=0:
		get_viewport().set_input_as_handled()
		if event is InputEventKey and event.pressed and not event.echo:
			wildlife.key(self,event.physical_keycode if event.physical_keycode else event.keycode)
		return
	if trade.active(self):
		get_viewport().set_input_as_handled()
		trade.input(self,event)
		queue_redraw()
		return
	if park.playing:
		get_viewport().set_input_as_handled()
		park.input_event(self,event)
		queue_redraw()
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		_keys[key] = event.pressed
		if not event.pressed or event.echo:
			return
		if chat.input(self,key):return
		if guide.strolling and key!=KEY_SHIFT:
			guide.cancel_pin()
			if key in [KEY_X,KEY_SPACE,KEY_ESCAPE]:return
		if voyage.mode!="":
			voyage.key(self,key)
			return
		if key in [KEY_MINUS,KEY_KP_SUBTRACT,KEY_EQUAL,KEY_KP_ADD] and _shop.is_empty():
			magnify(-1 if key in [KEY_MINUS,KEY_KP_SUBTRACT] else 1)
			return
		if wild.active:
			match key:
				KEY_X: wild.retreat(self)
				KEY_K:
					if wild.cooldown<=0: wild._notice(_farm.cycle_weapon())
				KEY_SPACE,KEY_Q: wild.strike(self,key==KEY_Q)
				KEY_O: skills_requested.emit()
				KEY_ESCAPE:
					var source:=id
					close_region()
					returned.emit(source)
			queue_redraw()
			return
		if key==KEY_END and id=="village" and _farm.frontier and _shop.is_empty():
			if at_dure():dure_requested.emit()
			else:
				message="두레는 샘물마당에 있어요. M으로 지도를 열고 J를 눌러 걸어가세요."
				queue_redraw()
			return
		if key==KEY_SEMICOLON and id=="village" and _shop.is_empty() and _farm.frontier:
			wardrobe_requested.emit()
			return
		if _upland and key==KEY_B:
			wildlife.open(self)
			return
		if key==KEY_SPACE and wild.available(self):
			wild.strike(self,false)
			queue_redraw()
			return
		if _shop.is_empty():
			if key in [KEY_C,KEY_B]:
				var serial:int=_farm.auto_sleep_serial
				var used:=true
				if key==KEY_C:pause_seat.rest(self)
				else:used=pause_seat.sit(self)
				if used:
					if _farm.auto_sleep_serial!=serial:rest_slept.emit()
					queue_redraw()
					return
			if pause_seat.sitting:
				pause_seat.get_up(self)
				if key==KEY_ESCAPE:return
		if key == KEY_Y and at_market():
			if market_play.open_view():
				_shop = ""
				suspended = true
			else:
				message = "윷놀이는 첫날과 오일장 오전 8시부터 오후 6시 전까지 열려요."
			queue_redraw()
			return
		if key==KEY_Y and _shop.is_empty():
			message=_farm.wildgrass.cut(self)
			queue_redraw()
			return
		if _shop.is_empty() and _farm.frontier and id in ["village","backmountain","range"] and (key==KEY_F11 or key==KEY_E and _winter_stop()):
			if _farm._season_index()!=3:message="빙상장과 스키장은 겨울에 열려요."
			elif winter_requested.get_connections().size():
				suspended=true
				winter_requested.emit(id!="village")
			return
		if id=="westfield" and key==KEY_F10 and _shop.is_empty():
			_enterprise()
			return
		if _upland and key==KEY_F10 and _farm.frontier and _shop.is_empty():
			if sam_requested.get_connections().size():
				suspended=true
				sam_requested.emit()
			return
		if _upland and key==KEY_X and sam_markers.zone!="":
			sam_markers.zone=""
			queue_redraw()
			return
		if key==KEY_F8 and _shop.is_empty():
			suspended=true
			fish_album.open_view(_farm)
			return
		if key==KEY_F7 and _shop.is_empty():
			suspended=true
			story_view.open_view(_farm,id,avatar,listening)
			return
		if key==KEY_F9 and id=="reservoir" and bank()!="" and _shop.is_empty():
			fishing_requested.emit("fishery")
			return
		if key==KEY_F5 and _shop.is_empty() and bank()!="":
			fishing_requested.emit(bank())
			return
		if key!=KEY_E and _outings(key):return
		if key==KEY_F4 and id=="village" and _shop.is_empty():
			suspended=true
			_keys.clear()
			walking=false
			council_view.open_view(_farm)
			return
		if key==KEY_F2 and id=="village" and _shop.is_empty():
			heart_requested.emit(_nearest_heart())
			return
		if key==KEY_B and id=="village":
			_visit_kitchen()
			return
		if key==KEY_F:
			var job:=_job_site()
			var porch:=_porch_site()
			if job>=0: _enter_work(job)
			elif porch>=0 and porch!=15: _visit_home(porch)
			else: _request_stall()
			return
		if not _shop.is_empty():
			match key:
				KEY_ESCAPE, KEY_E: _shop = ""
				KEY_LEFT, KEY_A: _cycle_seed(-1)
				KEY_RIGHT, KEY_D: _cycle_seed(1)
				KEY_1: purchase("seeds")
				KEY_2: purchase("feed")
				KEY_3: purchase("food")
			queue_redraw()
			return
		match key:
			KEY_ESCAPE:
				var exit_id := id
				close_region()
				returned.emit(exit_id)
			KEY_R:
				if _porch_site()==15: _visit_home(15)
				elif id in FISHING:
					if _near(FISHING[id]): voyage.start(self,"gear")
					else: message="낚시터에 가까이 가서 R을 누르세요."
			KEY_E: interact()
			KEY_O: skills_requested.emit()
			KEY_M: _guide()
			KEY_K:
				if id in ["backmountain","range"] and wild.cooldown<=0: message=_farm.cycle_weapon()
			KEY_J:
				if id=="village":
					stroll_stop=(stroll_stop+1)%District.Ridge.POINTS.size()
					guide.scenic(self,stroll_stop)
				if id in ["backmountain","range"]:
					suspended=true
					tales.open_view(_farm,2 if id=="range" else (3 if _near(GOBLIN) else 0))
			KEY_V: _dive()
			KEY_Q: _lesson()
			KEY_T: _join_or_talk()

			KEY_Z:
				_farm.rider.toggle_run()
				message = "빠른 이동 켜짐" if _farm.rider.running else "보통 이동"
			KEY_H:
				transport.kind="walk"
				message = _farm.rider.toggle_mount()
			KEY_U: message = _farm.guardians.care(_farm.day)
			KEY_N:
				if id=="creek" and _farm.season_name()=="Summer":
					picnic_requested.emit()
	elif event is InputEventMouseButton:
		if event.pressed and pause_seat.sitting:pause_seat.get_up(self)
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and _shop.is_empty():
			magnify(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			return
		if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if chat.name_tag!="":
			if chat.turn>0:
				if chat.VISIT.has_point(point) and chat.visit(self):return
				chat.input(self,KEY_ENTER)
				return
			if chat.FIRST.has_point(point) or chat.SECOND.has_point(point):
				chat.input(self,KEY_1 if chat.FIRST.has_point(point) else KEY_2)
				return
			chat.close(self)
		if id=="village" and _shop.is_empty() and _near(SHOPS[3][1]) and _farm.market_class_open() and MARKET_STALL.has_point(view.position+(point-PLAY.position)/_zoom):
			_visit_kitchen()
			return
		if voyage.mode!="":
			voyage.click(self,point)
			return
		if not _shop.is_empty():
			if _shop=="market" and STALL_BUTTON.has_point(point):
				_request_stall()
				return
			if Rect2(120,258,400,27).has_point(point):
				_shop = ""
			else:
				if _shop in ["seeds","market"] and Rect2(315,103,196,20).has_point(point):
					_cycle_seed(-1 if point.x<410 else 1)
				else:
					for index in range(3):
						if Rect2(120,125+index*40,400,33).has_point(point):
							purchase(["seeds","feed","food"][index])
			queue_redraw()
		elif (view.position+(point-PLAY.position)/_zoom).distance_to(avatar) < REACH:
			interact()

func _near(point: Vector2) -> bool:
	return avatar.distance_to(point) <= REACH

func _near_fisher() -> bool:
	return id=="coast" and _farm!=null and _near(Shore.FISHER) and Shore.awake(_farm.minute_of_day)

func _clear_shore_line() -> void:
	if id=="coast" and message.begins_with(Shore.GREETING) and not _near_fisher():
		message = ""

func _enterprise()->void:
	guide.cancel_pin()
	_keys.clear()
	walking=false
	suspended=true
	if not enterprise_view.open_view(_farm):suspended=false
	queue_redraw()

func interact() -> void:
	if not _active or suspended or wild.active or not _shop.is_empty():
		return
	if voyage.mode!="": return
	if pause_seat.sitting:pause_seat.get_up(self)
	if id=="westfield" and _near(FIELD_SIGN):
		_enterprise()
		return
	if id=="creek" and resort.interact(self):return
	if id=="village":
		var storefront:=Shopping.near(avatar)
		if storefront>=0:
			if not SideStreet.open(_farm,storefront):
				message=SideStreet.hours(_farm,storefront)+"  ·  "+SideStreet.shutter(_farm,storefront)
				_last_dialogue=message
				_speech_left=5.0
			else:
				guide.cancel_pin()
				_keys.clear()
				walking=false
				transport.kind="walk"
				_farm.rider.dismount()
				suspended=true
				street_room.open_view(_farm,storefront,listening)
			queue_redraw()
			return
		if Alley.at_water(avatar):
			chat.close(self)
			message=Alley.water(_farm)
			_last_dialogue=message
			_speech_left=4.0
			queue_redraw()
			return
		var stop:=Hills.near(avatar)
		if stop>=0:
			guide.cancel_pin()
			_keys.clear()
			walking=false
			transport.kind="walk"
			_farm.rider.dismount()
			if stop<4:
				suspended=true
				rooms.open_view(_farm,stop,listening)
			elif stop in Hills.PHOTO or stop in Hills.STACK:
				suspended=true
				outing_game.open_view(_farm,stop,listening)
			else:
				message=_farm.hills.finish(_farm,stop)
				_speech_left=4.0
				_last_dialogue=message
				if stop==Hills.START:
					suspended=true
					guide.open_walk(self)
			queue_redraw()
			return
	if _farm.rumors.nearby(_farm,id,avatar)>=0:
		suspended=true
		story_view.open_view(_farm,id,avatar,listening)
		return
	if _outings(KEY_E):return
	if id=="coast":
		if _near(voyage.ROCKS):
			fishing_requested.emit("rocks")
			return
		if _near(voyage.PORT):
			voyage.start(self,"choose")
			return
	for gate in GATES[id]:
		if _near(gate[1]):
			var destination: String = gate[0]
			if destination == "farm":
				var exit_id := id
				close_region()
				returned.emit(exit_id)
			else:
				_change(destination,id)
			return
	var office:=_office()
	if office>=0:
		suspended=true
		counter.open_view(_farm,office)
		return
	var place:=_site()
	if place>=0:
		_visit(place)
		return
	if id == "village":
		var job:=_job_site()
		if job>=15:
			_enter_work(job)
			return
		for shop in SHOPS:
			if _near(shop[1]):
				if shop[2] == "market" and not market_day():
					message = "첫날 마중 · B로 장터 부엌과 풍물마당에 들러요. 오일장은 5일에 열려요." if _farm.market_class_open() else "오일장은 닷새마다 열립니다. 다음 장까지 %d일 남았어요." % (5 - _farm.day % 5)
				else:
					_shop = shop[2]
					_shop_seed = _farm.selected_crop
					if _farm.CROPS[_shop_seed].source != "shop":
						_shop_seed = "carrot"
					message = "구입할 물건을 골라 주세요."
					if trade.active(self):trade.start(self)
				return
	if id == "range" and _near(MINE):
		close_region()
		mining_requested.emit()
		return
	if FISHING.has(id) and _near(FISHING[id]):
		fishing_requested.emit(id)
		return
	if _near_fisher():
		message = Shore.line(_farm.minute_of_day,_farm.weather_name())
		return
	if bank()!="" and _nearest().is_empty() and (not _upland or _farm.trail.near(self)<0):
		fishing_requested.emit(bank())
		return
	if id=="backmountain" and _near(GOBLIN):
		_greet_goblin()
		return
	if id=="backmountain" and _near(HILLSIDE):
		message = _farm.gather_hillside()
		queue_redraw()
		return
	if _upland and _farm.trail.near(self)>=0:
		message=_farm.trail.harvest(self)
		queue_redraw()
		return
	if _upland and _nearest().is_empty() and RidgeLife.visit(self):return
	_talk(_nearest())

func listen(enabled:bool) -> void:
	if not enabled:riverbed.stop()
	listening=enabled
	sound.listen(enabled and not suspended)
	road_sounds.listen(enabled and not suspended and not _away)
	if diving.visible: diving.sound.set_listening(enabled)
	if kitchen_day.visible: kitchen_day.set_listening(enabled)

func residents() -> Array:
	if not _active or _farm==null: return []
	var stamp:=float(_farm.minute_of_day)+float(_farm._clock_fraction)
	if _memo_day==_farm.day and _memo_area==id and _memo_time==stamp: return _visitors
	_memo_time=stamp
	_memo_day=_farm.day
	_memo_area=id
	_visitors=[]
	if id=="village":
		_visitors=district.residents(_farm)
		if _farm.council.chief(_farm.day):
			for person in _visitors:
				if person.id=="village":
					person.name="전임 이장님"
					person.line="이장님, 오래갈 사업은 주민들 얘기부터 들어 봐요."
		_visitors.append_array(CivicWalks.people(_farm))
		_visitors.append_array(Alley.people(_farm))
		_visitors.append_array(HillVisitors.people(_farm))
		_visitors.append_array(SideStreet.people(_farm))
		_visitors.append_array(hearts.people(_farm))
	elif NPC.has(id):
		var person:=RegionalWork.person(id,_farm,NPC[id][1],NPC_ART[id].x)
		if not person.is_empty():
			person["name"]=NPC[id][0]
			person["lesson"]=""
			_visitors.append(person)
	if _extended: _visitors.append_array(Street.people(id,_farm))
	_visitors.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	return _visitors

func heart_location(farm,i:int)->Dictionary:
	return hearts.location(farm,i)

func heart_near(i:int)->bool:
	if not _active or id!="village": return false
	var spot:=heart_location(_farm,i)
	return spot.available and _near(spot.pos)

func heart_guide(i:int)->bool:
	if not _active or id!="village": return false
	var spot:=heart_location(_farm,i)
	if not spot.available: return false
	var name_:String=hearts.Family.PEOPLE[i].name
	var ok:=guide.track(self,i,name_,spot.pos)
	if ok:
		message="T  "+name_+" 씨에게 인사하기" if heart_near(i) else ""
	queue_redraw()
	return ok

func _nearest_heart()->int:
	var best:=REACH
	var which:=-1
	for person in residents():
		if not person.has("heart_index"): continue
		var gap:=avatar.distance_to(person.pos)
		if gap<=best:
			best=gap
			which=person.heart_index
	return which

func _nearest() -> Dictionary:
	var closest:Dictionary={}
	var dist:=REACH+0.01
	for who in residents():
		if who.opacity<0.45: continue
		var gap:=avatar.distance_to(who.pos)
		if gap<dist:
			closest=who
			dist=gap
	return closest

func _say(who:Dictionary,value:String) -> void:
	chat.close(self)
	clue_line=""
	_greetings[who.id]=[_farm.get_instance_id(),_farm.day]
	_conversing=who.id
	_speech_left=6.0
	_last_dialogue=value
	message=value
	queue_redraw()

# At the stall, a conversation acknowledges the dish in the bag. No item
# changes hands. A second greeting still lets the usual weather line through.
func _cook_story()->String:
	var hour:int=_farm.minute_of_day
	if not _farm.market_class_open(): return ""
	var kitchen=_farm.kitchen
	var fields:=["cook_ongsimi","cook_olchaengi","cook_kotdeung","cook_jeonbyeong"]
	var tasted:=0
	for item in fields:
		if kitchen.learned(item): tasted+=1
	if tasted==4 and hour<720:
		return "네 가지를 다 배웠네. 오늘 점심엔 누구랑 한 상 차릴 거야?"
	for i in fields.size():
		var dish:String=fields[(i+_farm._season_index())%4]
		if kitchen.learned(dish) and _farm.item_count(dish)>0:
			return {
				"cook_ongsimi":"옹심이가 고르게 익었네. 다음엔 네 밭 감자로 빚어 와.",
				"cook_olchaengi":"요 꼬리 좀 봐. 마을 애들이 보면 진짜 올챙인 줄 알겠어.",
				"cook_kotdeung":"불기 전에 얼른 먹어. 콧등에 국물 튀어도 난 모른다!",
				"cook_jeonbyeong":"전병 끝이 딱 붙었네. 산에 갈 때 두어 쪽 싸 가면 든든하지."
			}[dish]
	if tasted==4: return "다음 장날엔 내가 자네 국수 한 그릇 얻어먹어도 될까?"
	if hour>=1020: return "불 끄기 전이야. 배우고 갈 거면 지금 장터 부엌으로 와."
	if _farm.weather_name()=="Rain": return "비 올 땐 메밀부침 지지는 소리랑 빗소리랑 참 닮았어."
	if _farm.weather_name()=="Snow": return "손부터 녹여. 옹심이 국물이 막 끓기 시작했거든."
	return ["감자 간 물은 버리지 마. 앙금이 앉거든 나랑 옹심이 빚자.",
		"올챙이국수에 올챙이가 들었냐고? 찰옥수수만 있으면 돼.",
		"메밀이 들어왔어. 오늘은 콧등 한번 치고 갈래?",
		"겨울배추가 달아. 한 장 데쳐서 메밀전에 말아 볼까?"][_farm._season_index()]

func _talk(who:Dictionary) -> void:
	if who.has("heart_index"):
		heart_requested.emit(who.heart_index)
		return
	if who.is_empty():
		message="주민이나 가게 가까이에서 말을 걸어 보세요."
		return
	var line:String=who.line
	if who.id=="market":
		var story:=_cook_story()
		if story!="" and message!=who.name+" · "+story: line=story
	if who.id==id:
		# Keep existing introductions, seasonal remarks and order thanks.
		var first:String=_chief_line() if id=="village" else NPC[id][2]
		var intro: String="%s · %s" % [who.name,first]
		if message==intro:
			line=NPC_SEASON_LINES.get(_farm.season_name(),{}).get(id,first)
		elif id=="village" and not _completed_village_orders().is_empty() or _farm.minute_of_day<361 or message.begins_with(who.name+" · "):
			line=first
	if id=="village" and _farm.council.greet(str(who.id),_farm.day):
		line+="  ·  이제 가까운 이웃이에요!"
	var clue:String=_farm.rumors.tell(who.id)
	if clue!="":
		_say(who,"%s · %s"%[who.name,line])
		clue_line=clue
		_speech_left=9.0
	else:_say(who,"%s · %s" % [who.name,line])

	if id=="village":chat.open(self,who,line)

func _greet_goblin()->void:
	facing=avatar.direction_to(GOBLIN)
	if facing==Vector2.ZERO: facing=Vector2.LEFT
	_say({"id":"goblin"},"깨비  ·  "+_farm.goblin.talk(_farm))

func _join_or_talk() -> void:
	if id=="backmountain" and _near(GOBLIN):
		_greet_goblin()
		return
	var who:=_nearest()
	if who.get("id","")=="courier" and _farm.civic._offer(_farm,1,true).enabled:
		_say(who,"%s  ·  %s"%[who.name,_farm.civic.receive_mail(_farm)])
		return
	var field:=VillageDay.moment(who,_farm) if id=="village" else ""
	if field!="" and _farm.life.remember(field):
		_farm.train_class("forest" if field=="explore" else field,2)
		var event:Array=VillageDay.MOMENTS[field]
		_say(who,"%s  ·  %s +1" % [event[1],event[2]])
		return
	_talk(who)

func _village_note() -> String:
	if id!="village" or not _shop.is_empty() or _speech_left>0: return message
	var field:=VillageDay.moment(_nearest(),_farm)
	if field!="": return "T  함께하기    ·    %s" % VillageDay.MOMENTS[field][0]
	if message!="" and (not message.ends_with("에 도착했습니다.") or _clock-_arrived_at<3.0): return message
	var m:int=_farm.minute_of_day
	if _farm.day>=113 and m>=540 and m<1080 and avatar.distance_to(Vector2(1511,-776))<130:
		return "F4  마을 회관  ·  "+_farm.council.rank(_farm.day)+"  ·  봉사와 마을 사업"
	if m<360: return "골목 끝 마지막 집도 불을 껐다."
	if m>=1300: return "개울 건너까지 포장마차의 불빛이 비친다."
	if avatar.x>2331 and m>=900: return "해 질 녘이면 개울가 포장마차가 자리를 편다."
	if m>=1110: return "저녁 짓는 냄새가 골목으로 흘러나온다."
	if m>=710 and m<750: return "정자에서 순덕 어르신이 새참 보자기를 푼다."
	if m>=468 and m<477: return "집배원 현우가 회관에 편지를 두고 간다."
	if market_day() and m>=410 and m<1060: return "오늘은 장날. 좌판 사이로 이웃들의 안부가 오간다."
	match _farm.weather_name():
		"Rain": return "빗물이 처마를 타고 장독 뚜껑 위로 떨어진다."
		"Snow": return "길을 쓸고 돌아서면 다시 그 위에 눈이 내린다."
		"Wind": return "바람에 가게 차양이 한 번씩 펄럭인다."
	return ""

func _lesson() -> void:
	if id!="village" or suspended or not _shop.is_empty(): return
	var who:=_nearest()
	if who.is_empty() or who.lesson=="": return
	if who.walking:
		_say(who,"잠시 뒤 발걸음을 멈추면 요령을 물어보세요.")
		return
	if _farm.life.learned(who.lesson):
		_talk(who)
		return
	var tips:={"farm":"호미 자루를 짧게 쥐어 봐.","ranch":"먼저 이름을 불러 주고 다가가요.","forest":"옹이가 어디 있는지 먼저 보렴.","explore":"걸어온 길을 가끔 돌아보세요."}
	_say(who,"“%s”  %s  ·  O 생활 기술" % [tips[who.lesson],_farm.learn_lesson(who.lesson)])

func _resident_hint() -> String:
	var who:=_nearest()
	if who.is_empty(): return ""
	if who.has("heart_index"): return who.name+"   ·   "+who.label+"   ·   T 이야기"
	var detail:String=who.name+" · "+who.label
	if who.id=="courier" and Cue.mail_ready(_farm): detail+="    T 우편 받기"
	if who.lesson!="" and not _farm.life.learned(who.lesson):
		if not who.walking: detail+="    Q "+VillageDay.SKILLS[who.lesson]+" 배우기"
	return detail

func _completed_village_orders() -> Array[int]:
	var completed: Array[int] = []
	if id != "village" or _farm == null:
		return completed
	for index in range(VILLAGE_SUPPLY_FEET.size()):
		if _farm.seasonal_order_completed(index):
			completed.append(index)
	return completed

func _chief_line() -> String:
	if _farm.council.chief(_farm.day):return "이장님, 주민들이 기다리는 사업부터 살펴봐요. [F4]"
	if _farm.day>=113 and not _farm.council.joined:return "청년회 일손이 필요해요. 아침 아홉 시에 회관에서 봐요. [F4]"
	var completed := _completed_village_orders()
	if completed.is_empty():
		return NPC.village[2]
	var supplies: Dictionary = VILLAGE_SUPPLIES[_farm.season_name()]
	var delivered := PackedStringArray()
	for index in completed:
		delivered.append(supplies.orders[index][0])
	return "%s 잘 받았네. %s" % [", ".join(delivered),supplies.thanks]

func serves(farm,shops:Array)->bool:
	if not _active or not visible or suspended or _away or id!="village" or _farm!=farm or not _shop in shops:return false
	if _shop=="market" and not market_day():return false
	for shop in SHOPS:
		if shop[2]==_shop and _near(shop[1]):return true
	return false

func _cycle_seed(step: int) -> void:
	if _shop not in ["seeds","market"]:
		return
	var items: Array[String] = []
	for crop in _farm.CROPS:
		if _farm.CROPS[crop].source == "shop":
			items.append(crop)
	if not items.is_empty():
		_shop_seed = items[posmod(items.find(_shop_seed)+step,items.size())]
		message = "%s 씨앗 · %s" % [_farm.CROPS[_shop_seed].label,"지금 심을 수 있어요" if _farm.can_plant(_shop_seed) else "이 계절에는 파종할 수 없어요"]
	queue_redraw()

func purchase(type: String) -> bool:
	# Proximity and opening state are checked on every request. No purchases
	# from elsewhere, closed-market purchases, duplicates or negative costs.
	if not _active or suspended or id != "village" or _shop.is_empty():
		return false
	var allowed := false
	for station in SHOPS:
		if station[2] == _shop and _near(station[1]):
			allowed = _shop == "market" or _shop == type
	if not allowed or (_shop == "market" and not market_day()):
		message = "이 가게에서 지금 살 수 있는 물건을 골라 주세요."
		return false
	if type == "seeds":
		var before: int = _farm.coins
		message = _farm.buy_seeds(_shop_seed, 1,self)
		if _farm.coins < before:
			_farm.select_crop(_shop_seed)
			return true
		return false
	var product := "feed" if type == "feed" else ("rice_ball" if type == "food" else "")
	if product.is_empty():
		return false
	var price := (155 if _shop == "market" else 170) if type == "feed" else (100 if _shop == "market" else 120)
	if _farm.coins < price:
		message = "돈이 부족합니다."
		return false
	if not _farm.add_item(product,1):
		message = "보관함 공간이 부족합니다."
		return false
	_farm.coins -= price
	message = "%s 1개 구입 · -%d원" % ["사료" if type == "feed" else "보리주먹밥",price]
	return true

func hint() -> String:
	if id=="westfield" and _near(FIELD_SIGN):
		return "E  산자락 농장 살피기"
	if id=="creek" and resort.hint(self)!="":return resort.hint(self)
	if id=="village" and not pause_seat.sitting:
		var storefront:=Shopping.near(avatar)
		if storefront>=0:
			return "E  "+Shopping.NAMES[storefront]+"  ·  "+SideStreet.hours(_farm,storefront)+("   ·   T 이웃과 대화" if not _nearest().is_empty() else "")
	if pause_seat.sitting:
		return "B  10분 더 쉬기   ·   방향키로 일어서기   ·   "+pause_seat.detail(self)
	if id=="village":
		if Alley.at_water(avatar):
			var spring:="E  물소리 듣기"
			if _farm.frontier and _farm.fields.water<_farm.can_capacity():spring="E  물조리개에 샘물 뜨기"
			if not _nearest().is_empty():spring+="   ·   T  가까운 이웃과 이야기"
			return spring
		var hill:=Hills.near(avatar)
		if hill>=0:
			return "E  "+Hills.title(hill)+"   ·   "+("실내로 들어가기" if hill<4 else Hills.ACTIONS[hill])+("  ·  오늘 방문" if _farm.hills.done(_farm.day,hill) else "")+"   ·   M → H 마실길"
		var j:=_arts()
		if j>=0:return "E  "+District.VENUES[j]+" 둘러보기    ·    F  "+(leisure.TITLES[j] if j<6 else "탁구" if j==6 else "당구")+" 바로 시작"
		if _machine()>=0:return "E  자판기   ·   %s 한 잔 30원   ·   기력 +8   마나 +3"%_drink()
		if _near(District.GAS):return "E  솔내주유소  ·  자동차 주유와 킥보드 충전"
		var sit:=pause_seat.hint(self)
		if transport.stop(avatar):return "E  마을버스 이용하기    ·    "+sit+"    ·    P  이동"
		if sit!="":return sit+"    ·    M 지도"
		var sport:=park.hint(self)
		if sport!="":return sport
		var service:=transport.service(self)
		if service!="" and _job_site()<0 and _porch_site()<0:return ("L  이동 주유차" if service=="oil" else "L  농장으로 배달 주문")+"     ·     "+_outdoor_hint()
	var porch:=_porch_site()
	var text:=("F  입장·알바    " if _job_site()>=0 else "")+_outdoor_hint()
	if porch==15: text="R  장터 둘러보기    "+text
	elif porch>=0:
		text="F  "+porch_visit.Tales.ROOMS[porch][0]+" 둘러보기    ·    "+("T  주민 대화" if not _nearest().is_empty() else "M  지도")
		if porch<=12:
			var lot:int=porch_visit.Villas[porch] if porch<11 else (21 if porch==11 else 20)
			text+="    ·    "+District.House.age_caption(lot,(_farm.day-1)/_farm.DAYS_PER_YEAR)
	if id=="village":
		var who:=_nearest()
		if who.get("id","")=="courier" and Cue.mail_ready(_farm) and not "우편 받기" in text:
			text=text.replace("T  주민 대화","").trim_suffix("    ·    ")
			return "T  우편 받기   ·   "+text
		var field:=VillageDay.moment(who,_farm)
		if field!="": return "T  함께하기 · "+VillageDay.MOMENTS[field][0]+"   ·   "+text
		if who.has("heart_index"):
			var action:=Cue.heart_event(_farm,who.heart_index)
			if action!="":
				var label:String={"story":"추억 만들기","date":"나들이","confess":"고백","propose":"청혼","wedding":"혼례"}[action]
				return "F2  %s 씨와 %s   ·   T  이야기"%[who.name,label]+("   ·   F  입장·알바" if _job_site()>=0 else "")
	return text

func _winter_stop()->bool:
	if not _farm or _farm._season_index()!=3 or not _farm.frontier:return false
	return (id=="village" and _near(SnowLog.RINK)) or (id=="backmountain" and avatar.distance_to(SnowLog.SLOPE)<24)

func _outdoor_hint() -> String:
	if wild.active: return wild.hint(self)
	if id=="coast":
		if _near(voyage.PORT): return "E 승선  ·  배낚시와 달숨섬  ·  매 계절 7일과 21일에는 섬길이 열려요."
		if _near(voyage.ROCKS): return "E 갯바위 낚시  ·  흘림, 원투, 루어로 돌돔을 노려보세요."
	var office:=_office()
	if office>=0:
		if office==0 and _farm.day>=113:return "E  면사무소   ·   F4  청년회와 마을 사업   ·   T  주민 대화"
		var status:Dictionary=_farm.civic.status(_farm,office)
		var visitor:=_nearest()
		if visitor.has("heart_index"): return "E  %s · %s    T  %s 씨와 이야기"%[District.OFFICES[office],status.hours,visitor.name]
		return "E  %s  ·  %s    %s"%[District.OFFICES[office],status.title,status.hours]+("    T 우편 받기" if visitor.get("id","")=="courier" and Cue.mail_ready(_farm) else "    T 주민 대화" if not visitor.is_empty() else "")
	var site:=_site()
	if site>=0:
		var visitor:=_nearest()
		var extra:String="   ·   T "+visitor.name+" 씨와 이야기" if visitor.has("heart_index") else "   ·   T 이웃과 대화" if not visitor.is_empty() else ""
		if id=="village":
			var info:Dictionary=Food.PLACES[site]
			return "E  %s  ·  %s   %s" % [info.title,"메뉴" if Food.is_open(site,_farm) else "영업 전후",info.hours]+extra
		var row:Dictionary=_farm.coop.rows(_farm)[site]
		return "E  %s  ·  %s   %s" % [row.title if row.stage==0 else row.description,row.status,row.action]+extra
	for gate in GATES.get(id,[]):
		if _near(gate[1]):
			return "E  %s 길" % gate[2]
	if id == "range" and _near(MINE):
		return "E  산중 광산 입장"
	if FISHING.has(id) and _near(FISHING[id]):
		return "E 낚시  ·  화면에서 Space로 던지기  ·  기력 %d  ·  남은 횟수 %d  ·  R 그물과 통발" % [
			_farm.StreamFishing.STAMINA_COST, _farm.fishing.remaining(_farm.day)]
	if id == "village":
		for shop in SHOPS:
			if _near(shop[1]):
				if shop[2]=="market" and market_day():
					return "E  장보기  ·  F  내 좌판  ·  장날 덤 20%"+("  ·  B  한마당  ·  Y  윷놀이" if _farm.market_class_open() else "")+("   ·   T  옥분" if _nearest().get("id","")=="market" else "")
				if shop[2]=="market" and _farm.market_class_open(): return "B  첫날 마중   ·   Y  윷놀이   ·   오후 6시까지"
				var nearby:=_resident_hint()
				if _farm.frontier and shop[2] in ["seeds","feed"]:return "E  "+("동네 마트 · 씨앗과 묘목 구입, 수확물 판매" if shop[2]=="seeds" else "철물점 · 사료와 도구 구입, 농기구 개량")+"    F  가게 일손 돕기"
				return "E  %s" % shop[0]+("    T 대화 · "+nearby if nearby!="" else "")
	if _near_fisher():
		return "E  대화 · 어부 영수 아저씨"
	if id=="backmountain" and _near(GOBLIN):
		var bond:String=["첫 만남","낯익은 얼굴","비밀을 나눌 사이","솔숲 친구"][_farm.goblin.visits]
		return "E  도깨비 깨비와 이야기   ·   "+bond
	if id=="backmountain" and _near(HILLSIDE):
		if not _farm.hillside_ready():
			return "뒷산 오솔길 · 오늘 채집한 자리"
		return "E  %s 채집 · 기력 %d 소모" % [_farm.HILLSIDE_NAMES[_farm.hillside_id()],_farm.forage_cost()]
	if _upland and _farm.trail.near(self)>=0: return _farm.trail.hint(self)
	if wild.available(self) and avatar.distance_to(wild.pos)<=wild.reach(self):
		return "Space  %s와 겨루기 (선택)  ·  보상 %s"%[wild.TITLE[wild.index],wild.REWARDS[wild.index]]+("  ·  E 주민과 대화" if not _nearest().is_empty() else "")
	if id=="village":
		var resident:=_nearest()
		if resident.has("heart_index"): return "T  "+resident.name+" 씨와 이야기   ·   "+resident.label+"   ·   F2  인연 수첩"
		for i in District.SCHOOLS.size():
			if _near(District.entrance(District.SCHOOL_FEET[i])):
				return District.SCHOOLS[i]+"   ·   F2 인연 수첩에서 선생님의 오늘 일정을 확인하세요."
	var near_person:=_resident_hint()
	if near_person!="": return "E  대화 · "+near_person
	if _upland and RidgeLife.hint(self)!="":return RidgeLife.hint(self)
	if _upland and bank()!="":return "F5  물가에서 낚시    ·    F8  낚시 수첩    ·    휠 시야    ·    Esc 귀가"
	if _upland and (wildlife.target>=0 or wildlife.guide>=0):return "산길 산책    ·    Shift  달리기    ·    휠 시야    ·    Esc 귀가"
	if wild.available(self): return "%s  ·  K 무기 교체  ·  %s 곁에서 Space 공격 (선택)  ·  Esc 귀가"%[_farm.Arms.NAMES[_farm.weapon],wild.TITLE[wild.index]]
	if _upland: return "동쪽 길 · E 채집  ·  K 무기 교체  ·  휠 시야  ·  Esc 귀가"
	if id=="village" and _farm.day>=113:return "M 지도 · F4 청년회 · F2 인연 · E 대화 / 장보기 · Q 배우기 · Esc 귀가"
	if id=="village": return "M 지도   ·   F2 인연 수첩   ·   E 대화 / 장보기   ·   Q 배우기   ·   O 생활 기술   ·   Esc 귀가"
	if id=="westfield": return "M 지도   ·   F10 산자락 농장   ·   Esc 귀가"
	return "WASD 이동 · Shift 질주 · Z 전환 · H 승마 · Esc 농장 귀환"

func _r(bounds: Rect2, color: String) -> void:
	draw_rect(bounds,Color(color))

func _t(txt: String, pos: Vector2, w: float, pixels: int, color := CREAM, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font,pos,txt,align,w,pixels,color)

func _box(bounds: Rect2, fill: String, line: String) -> void:
	_r(bounds,fill)
	draw_rect(bounds,Color(line),false,1)

func _season_tint(kind: int) -> Color:
	var season: String = _farm.season_name()
	if season == "Winter":
		return Color("#c3d8df") if kind in [0,4,7] else Color("#e1e1da")
	if season == "Autumn" and kind in [0,4,7]:
		return Color("#ffedbc")
	if season == "Summer" and kind in [0,4,7]:
		return Color("#e6f2d5")
	return Color.WHITE

func _ellipse_shadow(p: Vector2, width: float, height: float) -> void:
	# Soft-edged ink washes anchor painted silhouettes to the ground.
	for i in range(3):
		var rx := width*(1.0-float(i)*0.16)*0.5
		var ry := height*(1.0-float(i)*0.15)*0.5
		var points := PackedVector2Array()
		for j in range(20):
			var angle := TAU*float(j)/20.0
			points.append(p+Vector2(cos(angle)*rx,sin(angle)*ry))
		draw_colored_polygon(points, Color(0.12,0.20,0.14,[0.07,0.09,0.14][i]))

func _tile(index: int, bounds: Rect2, size: float = 100.0) -> bool:
	var clip := bounds.intersection(view)
	if not clip.has_area():
		return false
	return Art.tile(self,index,clip,_season_tint(index),size)

func _object(index: int, p: Vector2, extent: Vector2, tint := Color.WHITE) -> bool:
	# Decorative apple trees do not visually promise a crop outside its season.
	if index == 6 and _farm.season_name() != "Autumn":
		index = 5
	return Art.sprite(self,"world_objects",index,Rect2(p-Vector2(extent.x*0.5,extent.y),extent),tint,true)

# A chamfered, gently undulating outline. The sign of each wave is seeded
# by map geometry, never simulation RNG. Slices are clipped to the playable
# map and to the source tile, which avoids bleeding into adjacent atlas cells.
func _organic_outline(bounds: Rect2, amplitude: float, seed: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var roundness := minf(8.0,minf(bounds.size.x,bounds.size.y)*0.16)
	var corners := [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]
	for edge in range(4):
		var a: Vector2 = corners[edge]
		var z: Vector2 = corners[(edge+1)%4]
		var direction := (z-a).normalized()
		var normal := Vector2(direction.y,-direction.x)
		var extent := a.distance_to(z)
		var segments := maxi(2,ceili(extent/26.0))
		for j in range(segments+1):
			var t := float(j)/float(segments)
			var wave := (sin(t*TAU*1.4+seed+edge)*0.64+sin(t*TAU*2.7-seed+edge*2.1)*0.36)*amplitude
			var point := a+direction*lerpf(roundness,extent-roundness,t)+normal*wave*sin(t*PI)
			points.append(point)
	return points

func _rect_polygon(bounds: Rect2) -> PackedVector2Array:
	return PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])

func _brush(index: int, bounds: Rect2, amplitude: float, seed: float, tint: Color, tile_size: float = 124.0) -> bool:
	var tex := Art.world_texture("terrain")
	var source := Art.world_source_box("terrain",index)
	if tex == null or not source.has_area(): return false
	var key := str([id,index,bounds,amplitude,seed,tile_size])
	if not _brush_cache.has(key):
		var parts: Array = []
		var outline := _organic_outline(bounds,amplitude,seed)
		var extent := bounds.grow(amplitude).intersection(PLAY)
		if extent.has_area():
			var x0 := floorf(extent.position.x/tile_size)*tile_size
			var y0 := floorf(extent.position.y/tile_size)*tile_size
			var y := y0
			var tex_size := Vector2(tex.get_size())
			# Source interiors only, with a half-pixel buffer for bilinear filtering.
			var safe_source := source.grow(-0.8)
			while y < extent.end.y:
				var x := x0
				while x < extent.end.x:
					var full := Rect2(x,y,tile_size,tile_size)
					var clip := full.intersection(PLAY).intersection(extent)
					if clip.has_area():
						for polygon in Geometry2D.intersect_polygons(outline,_rect_polygon(clip)):
							if polygon.size()<3 or Geometry2D.triangulate_polygon(polygon).is_empty(): continue
							var uv := PackedVector2Array()
							for point in polygon:
								uv.append((safe_source.position+(point-full.position)/tile_size*safe_source.size)/tex_size)
							parts.append([polygon,uv])
					x += tile_size
				y += tile_size
		_brush_cache[key] = parts
	var parts: Array = _brush_cache[key]
	for part in parts:
		draw_polygon(part[0],PackedColorArray([tint]),part[1],tex)
	return not parts.is_empty()

func _water_shape(bounds: Rect2) -> Rect2:
	# The water edge remains within the existing five-pixel collision margin.
	# Extending by two pixels lets moving ripples reach the true obstacle edge.
	return bounds.grow(2.0)

func _water_bank(bounds: Rect2, sea := false) -> void:
	var bank := bounds.grow(7.0)
	var tint := Color("#e6cc9d") if sea else Color("#cdd4af")
	if not _brush(5,bank,5.0,bounds.position.x*0.04,tint,99.0):
		_r(bank.intersection(PLAY),"#b6c4a0" if not sea else "#dfc6a0")

func _water(bounds: Rect2, sea := false, bank := true) -> void:
	if bank:
		_water_bank(bounds,sea)
	var wet := _water_shape(bounds)
	var painted := _brush(3,wet,2.0,bounds.position.x*0.04,Color("#aed3e9") if sea else Color("#d2e9d8"),116.0)
	if not painted: _r(wet.intersection(PLAY),"#3a8093" if not sea else "#327a98")
	for i in range(23 if painted else 36):
		var x := bounds.position.x + posmod(i*67, maxi(1,int(bounds.size.x)-16))
		var y := bounds.position.y + posmod(i*83,int(bounds.size.y)-6)
		var shimmer := 4 + posmod(i*37,12)
		var wave := sin(_clock*1.65+i*3.1)
		draw_line(Vector2(x,y),Vector2(x+shimmer,y),Color(0.85,0.96,0.87,(0.10 if painted else 0.32)+maxf(0.0,wave)*0.18),1.0,true)
		if (i + int(_clock*2.0)) % 5 == 0:
			draw_line(Vector2(x+3,y+2),Vector2(x+6,y+2),Color(0.9,0.98,0.9,0.27),1.0,true)
	if sea:
		# Foam follows the actual walkable edge of the shore, not an
		# intermediate decorative stripe that would suggest a false path.
		draw_line(bounds.position,Vector2(bounds.position.x,bounds.end.y),Color(0.95,0.91,0.76,0.72),3.0)
		for y in range(int(bounds.position.y)+8,int(bounds.end.y),21):
			var tide := roundf(sin(_clock*1.4+float(y))*2.0)
			draw_line(Vector2(bounds.position.x+5+tide,y),Vector2(bounds.position.x+8+tide,y+5),Color(0.93,0.97,0.89,0.64),1.0,true)
	else:
		# Painted reeds and shoreline stones only sit in blocked water or
		# outer bank corners, leaving every approach to a fishing spot free.
		for n in range(0, max(1,int(bounds.size.x/78.0))):
			var p := Vector2(bounds.position.x+17+n*78.0,bounds.end.y-1)
			_object(13,p,Vector2(24+float(n%3)*4,18+float(n%4)*3),Color("#dce8cd"))
		# Tiny stones, light-colored silt and bank reeds soften the seam.
		for n in range(maxi(1,int(bounds.size.x/47.0))):
			var p := Vector2(bounds.position.x+15+n*47.0,bounds.position.y+3+sin(float(n))*2.0)
			if PLAY.grow(-10.0).has_point(p):
				_object(7,p,Vector2(14+float(n%3)*3,10+float(n%3)*2),Color("#e3d7c1"))

func _house(b: Rect2, index: int) -> void:
	var foundation := Rect2(b.position+Vector2(-3,9),b.size+Vector2(6,-1))
	if not _brush(5,foundation,4.0,b.position.x*0.04,Color("#e1d7bd"),101.0):
		_r(foundation,"#b5aa8b")
	_ellipse_shadow(Vector2(b.get_center().x,b.end.y),b.size.x+12.0,18.0)
	if _object(index,Vector2(b.get_center().x,b.end.y+1.0),Vector2(b.size.x+8.0,b.end.y - maxf(49.0,b.position.y-25.0)+3.0)):
		return
	# Fallback geometry if the art pack has not yet imported.
	_r(Rect2(b.position+Vector2(3,4),b.size),"#455f4b")
	_r(Rect2(b.position+Vector2(5,21),b.size-Vector2(10,21)),"#f0d2a0")
	var roof: String = ["#685249","#526b68","#736451","#786053"][index%4]
	_r(Rect2(b.position,Vector2(b.size.x,24)),roof)
	for x in range(int(b.position.x),int(b.end.x),8):
		_r(Rect2(x,b.position.y+3,2,17),"#414e48")
	_r(Rect2(b.position+Vector2(0,21),Vector2(b.size.x,3)),"#283e40")
	_r(Rect2(b.get_center().x-7,b.end.y-20,14,20),"#785843")
	for x in [b.position.x+14,b.end.x-31]:
		_box(Rect2(x,b.end.y-21,14,11),"#a8d7cb","#4b5f50")
		_r(Rect2(x+6,b.end.y-21,2,11),"#4b5f50")

func _pine(p: Vector2, kind: int) -> void:
	var index := 4 if kind%4!=0 else 5
	var height := 34.0+float(posmod(kind*7,30))
	var width := 28.0+float(posmod(kind*11,26))
	var tint := _season_tint(4)
	if index == 5 and _farm.season_name() == "Autumn":
		tint = Color("#f8ca92")
	_ellipse_shadow(p,width*0.86,11)
	if _object(index,p,Vector2(width,height),tint):
		return
	_r(Rect2(p+Vector2(-9,0),Vector2(19,4)),"#385744")
	_r(Rect2(p+Vector2(-2,-12),Vector2(5,17)),"#725640")
	for i in range(4):
		var hw := 3+i*3
		var y := -35+i*7
		_r(Rect2(p+Vector2(-hw,y),Vector2(hw*2+1,9)),["#2b5b49","#39795a","#47865f","#376b55"][i])
		_r(Rect2(p+Vector2(-hw+1,y),Vector2(hw+2,2)),"#a0b97e" if kind%3==0 else "#6a9b7a")

# A grove is generated once, placed by minimum-distance sampling and sorted
# back to front. Existing blocker footprints still determine traversability.
func _grove(b: Rect2, rocky: bool) -> Array:
	var key := str([id,b,rocky])
	if _grove_cache.has(key): return _grove_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.position.x)*173+int(b.position.y)*421+937
	var result: Array = []
	var count := maxi(3,roundi(b.get_area()/(1140.0 if rocky else 810.0)))
	var padding := minf(19.0,b.size.x*0.16)
	for n in range(count*12):
		var p := Vector2(rng.randf_range(b.position.x+padding,b.end.x-padding),rng.randf_range(b.position.y+22.0,b.end.y-3.0))
		var roomy := true
		for entry in result:
			if Vector2(entry[0]).distance_to(p)<(27.0 if rocky else 18.0):
				roomy = false
				break
		if not roomy: continue
		result.append([p,rng.randi_range(1,10000)])
		if result.size()>=count: break
	result.sort_custom(func(a,b): return a[0].y<b[0].y)
	_grove_cache[key] = result
	return result

func _rock(b: Rect2, index: int) -> void:
	var textured := _brush(6,b.grow(3.0),5.0,index*0.02,_season_tint(6),120.0)
	if not textured: _r(b,"#747f76")
	if textured:
		for entry in _grove(b,true):
			var p: Vector2 = entry[0]
			var pattern: int = entry[1]
			var height := float(22+posmod(pattern*7,26))
			var width := float(27+posmod(pattern*17,26))
			_ellipse_shadow(p,width*0.84,11)
			_object(7,p,Vector2(width,height),Color("#c1c7bc").lerp(Color.WHITE,float(posmod(pattern*3,11))/11.0))
		return
	_r(Rect2(b.position+Vector2(3,7),b.size-Vector2(3,4)),"#5d665f")
	for y in range(int(b.position.y),int(b.end.y)-5,7):
		var inset := 10 if y < b.position.y+10 else 3
		_r(Rect2(b.position.x+inset,y,b.size.x-inset*2,7),["#777f77","#98a194","#b3b6a6"][posmod(y+index,3)])
	for n in range(7):
		_r(Rect2(b.position.x+4+posmod(n*47,int(b.size.x)-10),b.position.y+4+posmod(n*23,int(b.size.y)-8),8,2),"#c1c3ac")

func _field(b: Rect2) -> void:
	_brush(5,b.grow(4.0),3.0,b.position.x*0.03,Color("#cfc8a1"),112.0)
	var painted := _brush(2,b.grow(-1.0),2.5,b.position.x*0.03,_season_tint(2),112.0)
	if not painted: _box(b,"#8c684e","#d3ba88")
	var season: String = _farm.season_name()
	var crop_index: int = 14 if int(b.position.x)%2==0 else 15
	if season == "Summer":
		crop_index = [9,10,11][posmod(int(b.position.x+b.position.y),3)] if id=="westfield" else [0,1,5][posmod(int(b.position.x+b.position.y),3)]
	elif season == "Autumn":
		crop_index = [7,12,6][posmod(int(b.position.x+b.position.y),3)] if id=="westfield" else [0,5,7][posmod(int(b.position.x+b.position.y),3)]
	for y in range(int(b.position.y)+12,int(b.end.y)-4,15):
		draw_line(Vector2(b.position.x+4,y+3),Vector2(b.end.x-4,y+3),Color("#6a533d66") if painted else Color("#c29b70"),1.0)
		if season=="Winter":
			continue
		for x in range(int(b.position.x)+10,int(b.end.x)-5,16):
			var growth := 12.0 if season=="Spring" else 15.0
			var patch := Rect2(x-growth*0.5,y+3-growth,growth,growth)
			if Art.sprite(self,"crops",crop_index,patch,Color.WHITE,true):
				continue
			var leaf := Color("#58784c") if season!="Autumn" else Color("#b69a5c")
			draw_line(Vector2(x,y+5),Vector2(x,y),Color("#375b48"),1.0)
			draw_line(Vector2(x-4,y+1),Vector2(x,y+4),leaf,2.0,true)
			draw_line(Vector2(x+4,y),Vector2(x,y+4),leaf.lightened(0.12),2.0,true)

func _person(p: Vector2, role: String) -> void:
	var frames: Vector2i = NPC_ART[role]
	_ellipse_shadow(p,19,7)
	var breathe := 37.0+sin(_clock*2.1+p.x*0.07)*0.45
	var bounds := Rect2(p-Vector2(16,breathe),Vector2(32,breathe))
	if Art.sprite(self,"neighbors",frames.x,bounds) or Art.sprite(self,"characters",frames.y,bounds):
		return
	var color: String = ["#d7b474","#ae7073","#73aa99","#6d88a9"][frames.y >> 2]
	_r(Rect2(p+Vector2(-7,0),Vector2(16,3)),"#4a6658")
	_r(Rect2(p+Vector2(-5,-7),Vector2(4,8)),"#32484d")
	_r(Rect2(p+Vector2(1,-7),Vector2(4,8)),"#32484d")
	_r(Rect2(p+Vector2(-7,-17),Vector2(14,12)),color)
	_r(Rect2(p+Vector2(-5,-26),Vector2(11,10)),"#edbd88")
	_r(Rect2(p+Vector2(-7,-29),Vector2(15,6)),"#654e3e")
	_r(Rect2(p+Vector2(-9,-26),Vector2(19,3)),"#80765d")
	_r(Rect2(p+Vector2(3,-21),Vector2(2,2)),"#352e2e")

func _ground(palette: Array) -> void:
	_r(PLAY,palette[0])
	var kind: int = GROUND_ART[id]
	if not _tile(kind,PLAY,145.0 if kind==6 else 121.0):
		for y in range(57,298,16):
			for x in range(28,614,16):
				var mix := posmod(x*37+y*43+x*y,23)
				if mix%3==0:
					_r(Rect2(x,y+2,4+mix%5,2),palette[1])
	# Winter's snow settles on ground while water and timber paths retain
	# their proper materials.
	if _farm.season_name()=="Winter" and kind in [0,4,7]:
		draw_rect(PLAY,Color(0.89,0.93,0.92,0.37))
	# A mix of the original grass, flowers, sand and shaded forest wash.
	# Blend rather than place crisp rectangles over the landscape.
	for patch in GROUND_PATCHES[id]:
		var patch_kind: int = patch[0]
		var patch_rect: Rect2 = patch[1]
		var phase := patch_rect.position.x*0.021+patch_rect.position.y*0.015
		# Three transparent ink washes give each patch a soft tonal rim.
		# Matching UV phases keep the layers from becoming noisy.
		for depth in range(3):
			var inset := minf(float(depth)*5.0,minf(patch_rect.size.x,patch_rect.size.y)*0.16)
			var alpha: float = [0.17,0.25,0.42][depth] if patch_kind==5 else [0.12,0.18,0.21][depth]
			_brush(patch_kind,patch_rect.grow(-inset),12.0,phase,Color(_season_tint(patch_kind),alpha),132.0)
	# Painting the shoulder and trail separately hides squared join lines.
	# The shoulder is the same earth at lower opacity, and is cosmetic.
	for path in PATHS[id]:
		var p: Rect2 = path
		var phase := p.position.x*0.023+p.position.y*0.039
		_brush(1,p.grow(8.0),8.0,phase,Color(_season_tint(1),0.17),134.0)
		_brush(1,p.grow(4.0),7.0,phase,Color(_season_tint(1),0.34),134.0)
	for path in PATHS[id]:
		var p: Rect2 = path
		var phase := p.position.x*0.023+p.position.y*0.039
		if not _brush(1,p,6.0,phase,_season_tint(1),134.0):
			_r(p,palette[2])
	for entry in DECORATIONS[id]:
		_object(entry[0],entry[1],entry[2],_season_tint(0))

func _foliage_clear(p: Vector2) -> bool:
	for b in BLOCKERS[id]:
		if b.grow(12.0).has_point(p): return false
	for path in PATHS[id]:
		if path.grow(12.0).has_point(p): return false
	for gate in GATES[id]:
		if Vector2(gate[1]).distance_to(p)<45.0: return false
	if NPC.has(id) and Vector2(NPC[id][1]).distance_to(p)<42.0: return false
	if FISHING.has(id) and Vector2(FISHING[id]).distance_to(p)<34.0: return false
	for entry in DECORATIONS[id]:
		if Vector2(entry[1]).distance_to(p)<33.0: return false
	if id=="village":
		for station in SHOPS:
			if Vector2(station[1]).distance_to(p)<45.0: return false
	if id=="range" and MINE.distance_to(p)<39.0: return false
	if id=="backmountain" and HILLSIDE.distance_to(p)<30.0: return false
	return true

func _scatter_foliage() -> void:
	# Seeded, sparse, ground-level decoration never blocks a station or lane.
	# Only tiny tufts are added in walkable areas, with no phantom collision.
	if not _foliage_cache.has(id):
		var rng := RandomNumberGenerator.new()
		rng.seed = 18371+IDS.find(id)*271
		var extra: Array = []
		for n in range(55):
			var p := Vector2(rng.randf_range(35.0,605.0),rng.randf_range(78.0,291.0))
			if not _foliage_clear(p): continue
			var too_close := false
			for prior in extra:
				if Vector2(prior[1]).distance_to(p)<36.0: too_close = true
			if too_close: continue
			var index := 13 if id in ["creek","meadow","reservoir"] else 12
			if id in ["range","coast"] and n%3!=0: index = 7
			var width := rng.randf_range(12.0,25.0)
			var height := width*rng.randf_range(0.58,0.76)
			extra.append([index,p,Vector2(width,height)])
			if extra.size()>=12: break
		_foliage_cache[id] = extra
	for entry in _foliage_cache[id]:
		_object(entry[0],entry[1],entry[2],_season_tint(0))

func _tag(p: Vector2, text: String, width := 74.0, focused := false) -> void:
	var pixels := 10 if focused else 9
	var measured := _font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x+12.0
	width = clampf(maxf(minf(width,95.0),measured),35.0,147.0)
	if (_extended or _upland) and not view.grow(4).has_point(p): return
	var center := clampf(p.x,view.position.x+width*0.5,view.end.x-width*0.5)
	var y := clampf(p.y,view.position.y+14,view.end.y-2)
	var plate := Rect2(center-width*0.5,y-13,width,13)
	_npc_obstacles.append(Rect2(PLAY.position+(plate.position-view.position)*_zoom,plate.size*_zoom))
	_r(Rect2(plate.position+Vector2(1,2),plate.size),"#182f2480")
	_box(plate,"#e8d4a8f5" if not focused else "#244839f7","#9d815b" if not focused else "#efd78b")
	_t(text,Vector2(center-width*0.5,y-3),width,pixels,CREAM if focused else Color("#3b4531"),HORIZONTAL_ALIGNMENT_CENTER)

func _waymarker(gate: Array) -> void:
	var p: Vector2 = gate[1]
	var active := _near(p)
	# Small trail marker, legible by shape and text even without an open prompt.
	var arrow := (p-District.limits(id).get_center()).normalized()
	var radius := 8.0 if active else 6.5
	_ellipse_shadow(p+Vector2(0,2),18.0,8.0)
	draw_circle(p,radius+2.0,Color("#2c4239c9"),true,-1.0,true)
	draw_circle(p,radius+1.0,GOLD if active else Color("#cebb89"),false,1.0,true)
	draw_colored_polygon(PackedVector2Array([p+arrow*radius,p-arrow*radius*0.72+arrow.orthogonal()*radius*0.69,p-arrow*radius*0.72-arrow.orthogonal()*radius*0.69]),GOLD if active else Color("#ecd9a5"))
	var offset := Vector2(0,24) if p.x<100 or p.x>540 else Vector2(-45,6)
	_tag(p+offset,gate[2],42,active)

static func fishing_pier_bounds(location: String) -> Rect2:
	var shore: Vector2 = FISHING[location]
	if location=="coast": return Rect2(shore-Vector2(6,12),Vector2(48,24))
	return Rect2(shore-Vector2(12,5),Vector2(24,36))

func _fishing_pier() -> void:
	var shore: Vector2 = FISHING[id]
	var deck := fishing_pier_bounds(id)
	_ellipse_shadow(Vector2(shore.x,deck.end.y-4),29,11)
	_box(Rect2(deck.position+Vector2(1,3),deck.size),"#73563e","#534032")
	_box(deck,"#a88055","#73523b")
	if id=="coast":
		for i in 8: _r(Rect2(deck.position+Vector2(1+6*i,2),Vector2(5,20)),"#d3aa76" if i%2==0 else "#bd8a56")
		for dy in [-11,10]:
			draw_circle(shore+Vector2(38,dy),4,Color("#5c3c26"))
			draw_circle(shore+Vector2(38,dy-2),3,Color("#dab386"))
		_tag(shore+Vector2(22,-17),"바다 낚시",63,_near(shore))
		return
	for row in range(6):
		var top := deck.position.y+2+row*5
		_r(Rect2(deck.position.x+2,top,20,4),"#b9915d" if row%2==0 else "#c19b66")
		_r(Rect2(deck.position.x+4+posmod(row*7,11),top+1,6,1),"#9c754d")
	for x in [deck.position.x+1,deck.end.x-4]:
		_r(Rect2(x,deck.end.y-5,3,9),"#5e4432")
		_r(Rect2(x,deck.end.y-6,3,2),"#c2a370")
	_tag(shore+Vector2(48,-8),"민물 낚시",63,_near(shore))

func _village_supply_item(p: Vector2, good: String) -> void:
	match good:
		"eggs", "duck_eggs":
			for x in [-3,3]:
				draw_circle(p+Vector2(x,-1),3.2,Color("#75654c"))
				draw_circle(p+Vector2(x,-2),2.5,Color("#cbd7bd" if good=="duck_eggs" else "#f4e7ca"))
		"milk":
			_box(Rect2(p+Vector2(-4,-6),Vector2(8,9)),"#e6dcc1","#665140")
			_r(Rect2(p+Vector2(-2,-8),Vector2(4,2)),"#866752")
			_r(Rect2(p+Vector2(-3,-3),Vector2(6,2)),"#769c92")
		"wood":
			for n in range(2):
				_box(Rect2(p+Vector2(-4+n,-1-3*n),Vector2(8,3)),"#966849","#674636")
				_r(Rect2(p+Vector2(2+n,-1-3*n),Vector2(2,2)),"#c59b70")
		"compost":
			_box(Rect2(p+Vector2(-4,-5),Vector2(8,8)),"#ac9465","#6c5b43")
			_r(Rect2(p+Vector2(-2,-6),Vector2(4,2)),"#d3c49a")
			_r(Rect2(p+Vector2(-2,-1),Vector2(4,2)),"#6b624a")
		"wool":
			for offset in [Vector2(-2,-1),Vector2(2,-1),Vector2(0,-4)]:
				draw_circle(p+offset,3.2,Color("#ae9d85"))
				draw_circle(p+offset-Vector2(0,1),2.6,Color("#f0dfc0"))
		"iron":
			Art.sprite(self,"mine_props",1,Rect2(p+Vector2(-4,-7),Vector2(9,8)))

func _draw_goblin()->void:
	var friend_=_farm.goblin
	var near:=_near(GOBLIN)
	var h:=43.0+sin(_clock*3.2)
	_ellipse_shadow(GOBLIN,31,8)
	for i in 4:
		var phase:=_clock*1.75+i*TAU/4
		var mote:=GOBLIN+Vector2(cos(phase)*23,-27+sin(phase*2.5+i)*9)
		draw_circle(mote,3.7,Color("#4fd9c954"))
		draw_circle(mote,1.5,Color("#b9ffea"))
	Art.sprite(self,"legends",3,Rect2(GOBLIN.x-22,GOBLIN.y-h,44,h),Color.WHITE,true,avatar.x>GOBLIN.x)
	var speaking:=_speech_left>0 and _conversing=="goblin"
	var caption:="깨비" if friend_.visits>0 else "도깨비"
	if speaking: caption=["","내일 또 봐!","약속이야!","우리 친구지?"][friend_.visits]
	_tag(GOBLIN-Vector2(0,48),caption if speaking else "E  "+caption,48,near)

func _draw_hillside() -> void:
	var p := HILLSIDE
	_ellipse_shadow(p,33,10)
	# A tiny shoot and scattered leaf litter stay after the day's harvest.
	Art.sprite(self,"crops",14,Rect2(p+Vector2(-15,-8),Vector2(11,9)))
	for offset in [Vector2(6,1),Vector2(11,-2),Vector2(-1,2)]:
		_r(Rect2(p+offset,Vector2(4,2)),"#c7a05f")
	if not _farm.hillside_ready(): return
	var good: String = _farm.hillside_id()
	var item: Array = HILLSIDE_ART[good]
	Art.sprite(self,item[0],item[1],Rect2(p-Vector2(15,26),Vector2(30,26)))
	var shimmer := sin(_clock*3.3)
	var glint := p+Vector2(12,-22+roundf(2.0*shimmer))
	var size_px := 2+roundi(shimmer)
	draw_line(glint-Vector2(size_px,0),glint+Vector2(size_px,0),GOLD,1)
	draw_line(glint-Vector2(0,size_px+1),glint+Vector2(0,size_px+1),CREAM,1)
	if _near(p): _tag(p-Vector2(3,30),_farm.HILLSIDE_NAMES[good],51,true)

func _draw_village_supplies() -> void:
	var completed := _completed_village_orders()
	if completed.is_empty():
		return
	var orders: Array = VILLAGE_SUPPLIES[_farm.season_name()].orders
	for index in completed:
		var feet: Vector2 = VILLAGE_SUPPLY_FEET[index]
		var order: Array = orders[index]
		var extras: Array = order[2]
		_ellipse_shadow(feet,32,9)
		_box(Rect2(feet+Vector2(-14,-10),Vector2(28,7)),"#967049","#654735")
		Art.sprite(self,"crops",order[1],Rect2(feet+Vector2(-13,-24),Vector2(16,19)))
		for i in range(extras.size()):
			_village_supply_item(feet+Vector2(2+7*i,-7),extras[i])
		_box(Rect2(feet+Vector2(-14,-6),Vector2(28,7)),"#b28958","#6d4e37")
		_r(Rect2(feet+Vector2(-12,-4),Vector2(24,1)),"#d0a676")
		for x in range(-10,12,4):
			_r(Rect2(feet+Vector2(x,-3),Vector2(1,3)),"#89613f")
	_tag(Vector2(1773,374),"계절 꾸러미",70)

func _draw() -> void:
	if not _active or id.is_empty():
		return
	if voyage.mode not in ["","gear"]:
		voyage.draw(self)
		return
	var palette: Array = PALETTES[id].duplicate()
	match _farm.season_name():
		"Winter":
			palette[0] = "#c2cfc7" if id=="coast" else "#d1ddd3"
			palette[1] = "#ecf0dc"
			palette[2] = "#bbb8a1"
		"Autumn":
			palette[0] = "#" + Color(palette[0]).lerp(Color("#c1ad5f"),0.4).to_html(false)
			palette[1] = "#dbbd78"
		"Summer":
			palette[1] = "#a7c372"
	_r(Rect2(0,0,640,360),"#243831")
	_zoom=lens if _extended or _upland else 1.0
	view=sight()
	_npc_obstacles.clear()
	var origin:=view.position-PLAY.position
	scene_transform(-origin)
	var canvas:=scenery_bounds()
	var jobs:Array=_farm.coop.rows(_farm) if id=="westfield" else []
	if _extended:
		scenery.landscape(self,canvas,jobs)
		if id=="village":
			Precinct.front(self,canvas)
			Square.front(self,canvas)
			if _farm.frontier:DureArt.square(self,canvas)
			Alley.Gardens.front(self,canvas)
			CourtyardLife.draw(self,canvas)
			Shopping.draw(self,canvas)
			District.Ridge.mark(self,canvas)
	else:
		if _upland:
			_tile(GROUND_ART[id],view,146)
			if _farm.season_name()=="Winter": draw_rect(view,Color(0.9,0.94,1,0.46))
		if view.intersects(PLAY):
			_ground(palette)
			_scatter_foliage()
		if _upland: _farm.trail.paint(self,view)
		if id in ["backmountain","range","plain","meadow"]:_farm.wildgrass.draw(self,view)
	# Draw the connected meadow river banks in a separate pass; a sand
	# border must not cross over the water of the adjacent section.
	if id=="meadow":
		for b in BLOCKERS[id]: _water_bank(b)
	if _upland:RidgeLife.paint(self,view)
	var obstacle_index := 0
	for b in BLOCKERS[id]:
		if _upland:break
		if id in ["coast","creek","reservoir","meadow"] and not (id=="reservoir" and b.position.y>250):
			if id!="coast" or obstacle_index==0:
				_water(b,id=="coast",id!="meadow")
		elif id=="village":
			_ellipse_shadow(Vector2(b.get_center().x,b.end.y),b.size.x+12,16)
			var h:=72.0 if obstacle_index<3 else 65.0
			if not Art.sprite(self,"village_life",obstacle_index,Rect2(b.get_center().x-57,b.end.y-h+3,114,h)):
				_house(b,[2,10,3,0][obstacle_index])
		elif id in ["westfield","plain"]:
			District.Roadside.field(self,b,obstacle_index)
		elif id=="backmountain":
			_brush(4,b.grow(2.0),6.0,b.position.x*0.03,_season_tint(4),105.0)
			for entry in _grove(b,false):
				_pine(entry[0],entry[1])
		else:
			_rock(b,int(b.position.x))
		obstacle_index += 1
	if id=="coast":
		Shore.draw(self,_farm.minute_of_day,_farm.weather_name(),_clock,Light.darkness(_farm.day,_farm.minute_of_day))
	if id=="backmountain":
		_draw_hillside()
	if id=="creek":
		_box(Rect2(280,190,81,45),"#af8a59","#755b44")
		for y in range(194,235,5):
			_r(Rect2(280,y,81,1),"#796347")
			_r(Rect2(286,y+1,69,3),"#ba9262" if y%2==0 else "#a98358")
			_r(Rect2(288+posmod(y*7,30),y+2,19,0.7),"#80644499")
		for x in [281,355]:
			_r(Rect2(x,187,5,49),"#664f3c")
			for y in [187,204,222,236]:
				_r(Rect2(x-1,y-1,7,6),"#b4936a")
		resort.draw(self)
	if id=="reservoir":
		_box(Rect2(144,237,448,12),"#aaa695","#635f60")
		for x in range(148,591,13):
			_r(Rect2(x,240,11,3),"#dbd0ab")
		_r(Rect2(144,249,448,6),"#676c64")
		draw_line(Vector2(144,235),Vector2(592,235),Color("#eee1b6"),2.0)
		for x in range(154,592,29):
			_r(Rect2(x,229,2,13),"#676c64")
	if id=="village":
		_town_props()
		var stall_tint := Color.WHITE if market_day() else Color("#b0b4a6")
		_ellipse_shadow(Vector2(1669,390),78,15)
		var painted:bool = (market_day() or _farm.market_class_open()) and Art.sprite(self,"market_life",0,MARKET_STALL)
		if not painted and not _object(8,Vector2(1669,391),Vector2(78,60),stall_tint):
			_box(Rect2(1640,363,58,17),"#bf7b55" if market_day() else "#6b7562","#e4bd8c")
			_r(Rect2(1646,380,46,10),"#806747")
		_draw_village_supplies()
		CouncilStreet.draw(self,_farm.council.levels)
		HillStops.draw(self)
	if id=="range":
		_ellipse_shadow(MINE,64,14)
		if not _object(11,MINE+Vector2(0,2),Vector2(63,70)):
			_box(Rect2(MINE-Vector2(20,36),Vector2(40,38)),"#3f4948","#a6aea1")
			_r(Rect2(MINE-Vector2(12,27),Vector2(24,29)),"#172b31")
		_tag(MINE-Vector2(0,45),"산중 광산",64,_near(MINE))
	var tale:=preload("res://scripts/rumors.gd").LANDS.find(id)
	if tale>=0 and _farm.rumors.knows(_farm,tale):
		var glow:Vector2=_farm.rumors.POINTS[tale]
		for n in 5:
			var dot:=glow+Vector2(cos(_clock+n*1.25)*15,-8+sin(_clock*2+n*1.25)*10)
			draw_circle(dot,5,Color(1,.81,.33,.3))
			draw_circle(dot,1.9,GOLD)
		_tag(glow-Vector2(0,34),"옛이야기",68,_near(glow))
	if FISHING.has(id):
		_fishing_pier()
		voyage.draw_markers(self)
	var minute:int=_farm.minute_of_day
	var season:String=_farm.season_name()
	var weather:String=_farm.weather_name()
	var darkness:float=Light.darkness(_farm.day,minute)
	Atmosphere.ground(self,id,minute,season,weather,_clock,market_day())
	for gate in GATES[id]: _waymarker(gate)
	if _extended and guide.goal!="":
		for j in range(1,guide.route.size(),2):
			var dot:Vector2=guide.route[j]
			if view.has_point(dot):
				draw_circle(dot,3.5,Color("#664421ac"))
				draw_circle(dot,2.2,Color("#ffef9b"))
	if id=="backmountain": _draw_goblin()
	if _farm.frontier and season=="Winter" and id in ["village","backmountain"]:
		var gate:Vector2=SnowLog.RINK if id=="village" else SnowLog.SLOPE
		if view.grow(54).has_point(gate):
			SnowArt.sign(self,gate,id!="village")
			_tag(gate-Vector2(0,42),"빙상장 F11" if id=="village" else "스키장 F11",76,_winter_stop())
	sam_markers.plots(self)
	if _upland:wildlife.scene(self)
	wild.draw_ground(self)
	# Character renderers use their own transforms. Give them screen positions once.
	scene_transform()
	var rendered:=false
	var pet_drawn:=false
	var crowd:=residents().duplicate()
	if _upland and not hiker.is_empty():
		crowd.append(hiker)
		crowd.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	if id=="village":
		for v in traffic.vehicles:
			if canvas.grow(60).has_point(v.pos):crowd.append(v)
		crowd.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for who in crowd:
		if not canvas.grow(60).has_point(who.pos): continue
		if not pet_drawn and pet_position.y<who.pos.y and pet_position.y<avatar.y:
			_draw_pet()
			pet_drawn=true
		if not rendered and avatar.y<who.pos.y:
			_draw_avatar()
			rendered=true
		if not pet_drawn and pet_position.y<who.pos.y:
			_draw_pet()
			pet_drawn=true
		if who.has("dir") and who.has("speed") and who.has("kind"):
			Motors.paint(self,who.kind,(who.pos-origin).round(),who.dir,who.speed>1.0,false,who.action)
			continue
		ResidentArt.draw(self,who,_clock,weather,season,_conversing==who.id and _near(who.pos),origin)
		CivicWalks.accessory(self,who)
	if not pet_drawn and pet_position.y<avatar.y: _draw_pet()
	if not rendered: _draw_avatar()
	if not pet_drawn and pet_position.y>=avatar.y: _draw_pet()
	scene_transform(-origin)
	wild.fx.position=PLAY.position-view.position*_zoom
	wild.fx.scale=Vector2.ONE*_zoom
	if _upland and not hiker.is_empty() and hiker.opacity>0.5:
		var label:String="%s  Lv.%d"%[_farm.family.children[hiker.kid].name,_farm.party.level(hiker.kid)]
		_tag(hiker.pos-Vector2(0,43),label,56,true)
	wild.draw_feedback(self)
	draw_set_transform(Vector2.ZERO)
	if darkness>0.0: draw_rect(Rect2(0,0,640,360) if _extended else PLAY,Color(0.10,0.15,0.32,darkness*0.43))
	scene_transform()
	Atmosphere.sky(self,id,minute,season,weather,_clock,market_day(),darkness,origin)
	scene_transform(-origin)
	if _extended:
		scenery.lights(self,darkness,jobs)
		if id=="village":Shopping.lights(self,canvas,darkness)
	if id=="village" and _farm.day>=113:CouncilStreet.office(self)
	_town_labels()
	if _extended or _upland:
		draw_set_transform(Vector2.ZERO)
		if not _extended:
			for margin in [Rect2(0,0,640,53),Rect2(0,299,640,61),Rect2(0,53,24,246),Rect2(616,53,24,246)]: _r(margin,"#243831")

	if _extended:
		var title:="서쪽 경작지" if id=="westfield" else "샘물마당" if avatar.distance_to(Square.CENTER)<149 else "솔내 웃마을" if avatar.y < -1404 else "솔내마을"
		var day_label:String=["봄","여름","가을","겨울"][_farm._season_index()]+" %d일  ·  "%_farm.season_day()
		Vista.banner(self,title,day_label+{"Clear":"맑음","Wind":"바람","Rain":"비","Snow":"눈"}[weather])
	else:
		# Shared palette with quieter chrome. Show only actionable information.
		_box(Rect2(10,7,620,39),"#1e3a32","#788e70")
		_t(TITLES[id],Vector2(22,28),128,17)
		if id in ["backmountain","range"] and not wild.active:
			_t("B 수첩   J 설화   F10 삼밭",Vector2(125,28),111,10,GOLD)
		elif id in diving.AREAS:
			if id=="creek" and season=="Summer": _t("N 피서",Vector2(107,28),37,10,GOLD)
			_t("V 잠수" if _farm.dive_day<_farm.day else "잠수 완료",Vector2(145,28),56,11,GOLD)
		if _upland and not wild.active and bank()=="" and wildlife.guide<0:
			var target:Vector2=MINE if id=="range" else GATES.backmountain[1][1]
			if not view.has_point(target):
				var toward:=avatar.direction_to(target)
				var aim:Vector2=PLAY.get_center()+toward*minf(246/maxf(0.01,absf(toward.x)),97/maxf(0.01,absf(toward.y)))
				_box(Rect2(aim-Vector2(38,9),Vector2(76,18)),"#163735dd","#dcbc78")
				_t(("광산" if id=="range" else "깊은 산")+"  "+str(roundi(avatar.distance_to(target)/10.0))+"m",aim+Vector2(-36,4),64,10,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
				var tip:=aim+Vector2(30,0)
				draw_colored_polygon(PackedVector2Array([tip+toward*5,tip-toward*3+toward.orthogonal()*4,tip-toward*3-toward.orthogonal()*4]),GOLD)
		if wild.active:
			wild.draw_hud(self)
		else:
			var calendar:String={"Spring":"봄","Summer":"여름","Autumn":"가을","Winter":"겨울"}[season]+" %d일  ·  " % _farm.season_day()
			calendar+={"Clear":"맑음","Wind":"바람","Rain":"비","Snow":"눈"}[weather]
			_t(calendar,Vector2(217 if _upland else 202,28),132,11,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
			_t("%s  ·  %s원  ·  기력 %d" % [_farm.time_text().right(5),_farm.coins,_farm.vitals.stamina],Vector2(336,28),281,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(22,37),Vector2(617,37),Color("#788e704d"),0.7,true)
		_box(Rect2(10,304,620,48),"#203b33","#788e70")
	var interaction := hint()
	if _winter_stop() and not wild.active and _shop.is_empty():
		interaction="E  솔내공원 빙상장   ·   얼음썰매 / 팽이치기 / 피겨스케이팅" if id=="village" else "E  산마루 스키장   ·   스키 / 스노보드 / 눈썰매"
	if not _extended and interaction.begins_with("E"):
		_box(Rect2(21,312,18,15),"#ad9361","#d3bf8a")
		_t("E",Vector2(21,323),18,10,Color("#273b31"),HORIZONTAL_ALIGNMENT_CENTER)
		_t(interaction.substr(1).strip_edges(),Vector2(46,323),572,11,GOLD)
	elif not _extended:
		_t(interaction,Vector2(22,323),596,10,Color("#d0dec5"))
	var note:String=wild.note() if wild.active else _village_note()
	if not wild.active and _speech_left<=0 and (note=="" or note.ends_with("에 도착했습니다.")):
		if id=="coast": note="갯바위는 북동쪽, 방파제는 동쪽, 배 타는 곳은 남동쪽이에요.  ·  R 어구 보관소"
		if id=="backmountain":
			note="서쪽 소나무 아래 깨비는 반가운 이웃이에요. 동쪽 숲엔 야생동물이 살아요. K 무기 교체"
		if id=="range":
			note="산줄기를 따라 동쪽 광산으로  ·  기척이 나면 옆으로 비키세요. K 무기 교체"
	if _extended and guide.goal!="" and _speech_left<=0 and _site()<0:
		note="길 안내   ·   "+guide.goal+"     노란 점을 따라 걸어가세요.     M 지도"
	elif _extended and (note=="" or note.ends_with("에 도착했습니다.")):
		if id=="village":
			if avatar.x>=District.RIVER_X: note="개울다리 동쪽   ·   돌담찌개와 산골반점 사이로 난 길은 바닷가로 이어져요."
			elif avatar.x>2331: note="먹자골목   ·   가게 입구에서 E로 메뉴를 보고, T로 이웃에게 말을 걸어 보세요."
			else: note="M 지도  ·  J 들녘 산책  ·  공공시설 앞 F로 일손 돕기"
		else:note=""
	if id=="village" and _speech_left<=0 and guide.goal=="" and _shop.is_empty():
		if _farm.civic.sick or _farm.vitals.health<_farm.vitals.max_health:
			note="몸살 기운이 있어요." if _farm.civic.sick else "체력 %d/%d"%[_farm.vitals.health,_farm.vitals.max_health]
			note+="   ·   M 지도 → Tab 공공시설 → 솔내병원에서 진료받을 수 있어요."
		elif (_farm.day==1 or market_day()) and _farm.minute_of_day<1080 and (message=="" or message.ends_with("에 도착했습니다.")):
			note="오늘 08~18시   ·   중앙시장에 장터 부엌과 풍물마당이 열려요.   M 지도 → 0 → Enter   ·   도착 후 B"
	if id=="village" and guide.goal=="" and _speech_left<=0 and not park.playing and avatar.x>=5365 and (message=="" or message.ends_with("에 도착했습니다.")):
		note="북쪽 실내체육관·당구장   ·   남쪽 솔내공원   ·   M → P 나들이 지도   ·   P 이동수단"
	elif id=="village" and guide.goal=="" and _speech_left<=0 and not park.playing and _clock-_arrived_at<7 and message.ends_with("에 도착했습니다."):
		note="P 이동수단  ·  6 마실택시  ·  M → P 나들이 지도  ·  F2 인연"
	if id=="village" and guide.goal=="" and _speech_left<=0 and transport.service(self)!="" and (_job_site()>=0 or _porch_site()>=0) and (message=="" or message.ends_with("에 도착했습니다.")):
		note="L 꾸러미 주문  ·  주먹밥, 씨앗, 사료를 집으로 배달해 드려요."
	if id=="village" and _speech_left<=0 and not pause_seat.sitting:
		if guide.strolling:note="산책  ·  "+guide.goal+("   도착 후 E로 입장" if guide.goal in Shopping.NAMES else "   J 다음 풍경")+"   Shift 달리기   방향키 / X 중지"
		elif guide.goal=="" and (avatar.y < -1404 or avatar.x<370) and not park.playing:
			var local:Dictionary=_nearest()
			if not local.is_empty() and str(local.id).begins_with("hill_"):
				note=local.name+"   ·   "+local.label+"     T 이야기    ·   M → H 마실길"
			else:
				note="M → H 마실길   ·   J 들녘 산책   ·   Shift 달리기"
	if not guide.strolling and _speech_left<=0 and bank()!="" and (message=="" or message.ends_with("에 도착했습니다.")):
		note="F5 무료 낚시   ·   F8 길이 기록"+("   ·   F9 유료 낚시터" if id=="reservoir" else "")+("    V 잠수" if id in ["creek","coast","village","reservoir"] else "")+("   ·   R 그물·통발" if id in FISHING and _near(FISHING[id]) else "")
		if id=="coast" and _near(voyage.ROCKS):note+="   ·   E 갯바위 620원"
		if id=="coast" and _near(voyage.PORT):note+="   ·   E 승선 안내"
	if _speech_left<=0 and _farm.rumors.nearby(_farm,id,avatar)>=0:
		note="E   반짝이는 흔적 살펴보기    ·    F7  이웃에게 들은 이야기"
	if _speech_left<=0 and not guide.strolling and (message=="" or message.ends_with("에 도착했습니다.")):
		var weed_note:String=_farm.wildgrass.prompt(self)
		if weed_note!="":note=weed_note
	if _upland and not wild.active and _speech_left<=0 and _farm.frontier and (message=="" or message.ends_with("에 도착했습니다.")):
		if sam_markers.zone!="":note=sam_markers.hint(self)
		elif _farm._season_index()==2 and _farm.wildgrass.prompt(self)=="":
			note="가을 산길  ·  발밑 살피기 F10     숲그늘과 물안개, 산바람을 찾아보세요.    K 무기"
	if _upland and not wild.active and _speech_left<=0 and (message=="" or message.ends_with("에 도착했습니다.") or wildlife.guide>=0):
		var tip:String=wildlife.hint(self)
		if tip!="":note=tip
	if id=="village" and _speech_left<=0 and guide.goal=="" and not park.playing and (message=="" or message.ends_with("에 도착했습니다.")):
		if Shopping.SHOP_AREA.has_point(avatar) or Shopping.SCHOOL_AREA.has_point(avatar):
			note="M → L 시내 지도    ·    1~9 골목 선택    ·    Space 걸어가기    ·    T 인사"
	if pause_seat.sitting:note=message
	if clue_line!="" and _speech_left>0 and _conversing!="":
		_box(Rect2(34,59,572,51),"#253837","#ffcd77")
		_t("옛이야기를 들었어요   ·   F7 구전 수첩",Vector2(48,78),534,12,GOLD)
		_t(clue_line,Vector2(48,99),540,13,CREAM)
	if at_dure() and not guide.strolling and chat.name_tag=="":
		interaction="End  샘물마당 두레" if interaction.begins_with("M 지도") or interaction=="" else "End 두레  ·  "+interaction
	if _extended:Vista.prompts(self,interaction,note)
	else:_t(note,Vector2(22,341),596,11,CREAM)
	if not _shop.is_empty():
		_draw_shop()
	if voyage.mode=="gear": voyage.draw(self)
	if id=="village":park.hud(self)
	if _upland and wildlife.page>=0:wildlife.JournalPage.paint(self,wildlife)
	if id=="village" and chat.name_tag!="" and _shop.is_empty():chat.draw(self)

func _draw_avatar() -> void:
	if pause_seat.sitting:
		pause_seat.draw(self)
		return
	if transport.kind!="walk" and id=="village":
		Motors.paint(self,transport.kind,(avatar-view.position+PLAY.position).round(),facing,walking,true)
		return
	Actor.draw_actor(self,(avatar-view.position+PLAY.position).round(),facing,walking,step_phase,_farm.rider.mounted,_farm.rider.running or _held([KEY_SHIFT]),_farm.wardrobe.look() if _farm!=null and "wardrobe" in _farm else {})

func _town_props() -> void:
	for spec in TOWN_PROPS:
		if spec[0] in [4,5]:
			District.House.draw(self,21 if spec[0]==4 else 20,Vector2(spec[1],spec[2]),spec[3],spec[4],_farm._season_index(),_farm.minute_of_day)
			continue
		var tint:=Color.WHITE
		if _farm.season_name()=="Winter" and spec[0] in [7,11]: tint=Color("#c0d6db")
		if _farm.season_name()=="Autumn" and spec[0]==7: tint=Color("#ffac62")
		var b:=Rect2(spec[1]-float(spec[3])*0.5,spec[2]-spec[4],spec[3],spec[4])
		_ellipse_shadow(Vector2(spec[1],spec[2]),spec[3],8)
		Art.sprite(self,"village_life",spec[0],b,tint)
	if _farm.minute_of_day>=410 and _farm.minute_of_day<1220:
		Art.sprite(self,"village_life",10,Rect2(1402,370,43,39))
		for j in range(5):
			var lift:=fposmod(_clock*0.62+j*0.2,1.0)
			draw_circle(Vector2(1423+4*sin(_clock*2+j),382-20*lift),1.3+lift*2,Color(1,1,0.92,0.5*(1-lift)))

	pause_seat.furniture(self,scenery_bounds())
	Vending.draw(self,scenery,scenery_bounds())
	Highstreet.draw(self,scenery,scenery_bounds())

func _town_labels() -> void:
	if id=="village":
		Highstreet.neon(self,scenery,scenery_bounds())
		Motors.signs(self,scenery,scenery_bounds())
		_tag(District.GAS-Vector2(0,111),"솔내주유소",69,_near(District.GAS))
		for j in District.STOPS.size():
			var q:Vector2=District.STOPS[j]
			if q.distance_to(avatar)<92: _tag(q+Vector2(35,-46),District.STOP_NAMES[j]+" 정류장",80,true)

		for i in range(3):
			var shop:Array=SHOPS[i]
			_tag(Vector2(shop[1].x,BLOCKERS.village[i].end.y-49),["마트 · 씨앗과 판매","철물점 · 도구와 사료"][i] if _farm.frontier and i<2 else shop[0],64,_near(shop[1]))
		_tag(Vector2(1669,341),"B 한마당  Y 윷" if _farm.market_class_open() else "오일장 · 열림" if market_day() else "오일장 · 휴장",84,_near(SHOPS[3][1]))
	# Draw at screen resolution so the dots stay distinct at 50% zoom.
	draw_set_transform(Vector2.ZERO)
	for row in _npc_cues():
		Cue.draw(self,row.box.position+Vector2(11,9),row.mark)
		if not row.has("label"): continue
		var box:Rect2=row.label
		_box(box,"#244839f7" if row.focus else "#f7e5bdf7","#efd78b" if row.focus else "#9d815b")
		_t(row.line,box.position+Vector2(0,10),box.size.x,10,CREAM if row.focus else INK,HORIZONTAL_ALIGNMENT_CENTER)

func _npc_cues()->Array:
	if not _active or suspended or wild.active or not _shop.is_empty(): return []
	var nearest:String=_nearest().get("id","")
	var items:=[]
	var obstacles:=_npc_obstacles.duplicate()
	var stamp:=[_farm.get_instance_id(),_farm.day]
	var minute:=float(_farm.minute_of_day)+float(_farm._clock_fraction)
	var weather:String=_farm.weather_name()
	var season:String=_farm.season_name()
	var player:=PLAY.position+(avatar-view.position)*_zoom
	obstacles.append(Rect2(player-Vector2(12,40)*_zoom,Vector2(24,40)*_zoom))
	for person in residents():
		if not view.has_point(person.pos) or person.opacity<0.45: continue
		var feet:Vector2=PLAY.position+(person.pos-view.position)*_zoom
		var umbrella:bool=weather=="Rain" and ResidentArt.pose(person,_clock,false).umbrella
		var height:=55.0 if umbrella else 43.0
		var head:=feet-Vector2(0,height)*_zoom
		obstacles.append(Rect2(head-Vector2(11*_zoom,-2),Vector2(22,height-2)*_zoom))
		var greeted:bool=_greetings.get(person.id,[])==stamp
		var mark:=Cue.mark_for(_farm,person,greeted) if id=="village" else "..." if greeted else "?"
		var focus:bool=person.id==nearest
		var tracked:bool=person.has("heart_index") and guide.tracked==person.heart_index
		var line:=VillageDay.remark(person,minute,season,weather) if id=="village" else ""
		if line=="": line=person.get("remark","")
		var rank:float=feet.distance_to(player)
		if focus: rank-=10000
		elif mark=="!": rank-=5000
		elif tracked: rank-=3000
		elif line!="": rank-=1500
		elif rank>176: continue
		if line=="" and (focus or person.has("heart_index")): line=person.name
		var width:=ceilf(_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+10 if line!="" else 0.0
		items.append({"id":person.id,"rank":rank,"mark":mark,"head":head,"focus":focus,"line":line,"width":width})
	return Cue.layout(items,PLAY.grow(-1),obstacles)

func _draw_pet() -> void:
	if _farm.frontier:
		FriendArt.draw(self,(pet_position-view.position+PLAY.position).round(),_farm.companion)
		return
	var spirit: String = _farm.guardians.active
	if not spirit.is_empty():
		PetArt.draw_pet(self,(pet_position-view.position+PLAY.position).round(),spirit,_farm.guardians.stage(spirit),_clock*4.6,1 if avatar.x>=pet_position.x else -1)

func _draw_shop() -> void:
	if trade.active(self):
		trade.draw(self)
		return
	_r(Rect2(0,0,640,360),"#0b211bb8")
	_box(Rect2(108,74,424,221),"#244635","#d9bf84")
	var header: String = "오일장  ·  B 한마당" if _shop=="market" and _farm.market_class_open() else "오늘의 오일장" if _shop=="market" else {"seeds":"동네 마트·씨앗","feed":"철물점·사료","food":"편의점·먹거리"}.get(_shop,"상점")
	_t(header,Vector2(126,100),204,16,GOLD)
	if _shop=="market" and market_day():
		_box(STALL_BUTTON,"#f2d58e","#fdecc6")
		_t("F   우리 집 좌판 열기",STALL_BUTTON.position+Vector2(0,16),STALL_BUTTON.size.x,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_t("보유금 %d원" % _farm.coins,Vector2(126,117),380,11,CREAM)
	if _shop in ["seeds","market"]:
		_t("← → 씨앗 종류",Vector2(315,117),196,11,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	var crop: Dictionary = _farm.CROPS[_shop_seed]
	var rows: Array[String] = [
		"%s 씨앗 × 1 · %d원" % [crop.label,crop.seed_price],
		"사료 × 1 · %d원" % (155 if _shop=="market" else 170),
		"보리주먹밥 × 1 · %d원" % (100 if _shop=="market" else 120)]
	for i in range(3):
		var sold: bool = _shop=="market" or _shop==["seeds","feed","food"][i]
		_box(Rect2(120,125+40*i,400,33),"#45674b" if sold else "#35483d","#7e966d")
		_t("%d   %s" % [i+1,rows[i]] if sold else "이 가게에서는 판매하지 않습니다.",Vector2(132,147+40*i),376,12,CREAM if sold else Color("#a4b0a2"))
	_t(message,Vector2(120,253),400,10,GOLD)
	_box(Rect2(120,258,400,27),"#335449","#8ba17b")
	_t("Y  윷놀이    ·    Esc / E  상점 닫기" if _shop=="market" and _farm.market_class_open() else "Esc / E  상점 닫기",Vector2(120,276),400,11,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
