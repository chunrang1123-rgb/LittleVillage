extends Control
## Friendship, personal memories and shared life. The actual changes and daily
## limits live in FamilyLife. Browsing the album never advances a relationship.
signal closed(pin:int)
const Art=preload("res://scripts/minhwa_art.gd")
const Family=preload("res://scripts/family_life.gd")
const DolArt=preload("res://scripts/doljabi_art.gd")
const Dol=Family.Dol
var _dol_child:=-1
const P=Family.PEOPLE
const Paths=Family.PathBook
const INK:=Color("#283c35")
const PINE:=Color("#183f36")
const MOSS:=Color("#2f6a54")
const TEA:=Color("#735036")
const IVORY:=Color("#fff6dc")
const PAPER:=Color("#f6e8ca")
const EARTH:=Color("#d5be93")
const GOLD:=Color("#ffda85")
const WINE:=Color("#9e3e3e")
const BERRY:=Color("#e96660")
const SHADES:=["#f6d99c","#f8d6c5","#bddeda","#cbdce8","#c9dba5","#eac39f"]
const X:=Rect2(514,19,96,27)
const NEXT:=Rect2(465,296,137,35)
const YES:=Rect2(336,211,134,35)
const NO:=Rect2(174,211,134,35)
const ACTIONS:={"confess":"고백하기","propose":"청혼하기","wedding":"혼례 올리기","part":"이별하기","welcome":"아이 맞이","gift":"선물하기","shared":"함께하기"}
const WORDS:={"confess":"한 사람과 연인이 됩니다. 서로의 하루에 한 걸음 더 다가갈까요?",
	"propose":"마음을 전하고 약혼합니다. 내일부터 두 사람이 만나는 날에 혼례를 올릴 수 있어요.",
	"wedding":"나무 기러기를 혼례상에 올리고 부부가 됩니다. 앞으로 한집에서 살아갈까요?",
	"part":"연애와 약혼을 마치고 친구로 남아요. 다시 연인이 되면 데이트 기록은 새로 시작해요."}
var farm
var area
var kin
var village:=false
var page:="list"
var who:=0
var cursor:=0
var note:=""
var _buttons:Array=[]
var _font:=SystemFont.new()
var _time:=0.0
var _choice:=""
var _arg:=""
var _return:=""
var _previous:=0
var _heading:=""
var _line:=""
var _image:=-1
var _elapsed:=0.0
var _confirm:=false
var _focus:=true
var _sound:=true
var _gentle:=false
var _voice:=AudioStreamPlayer.new()
var _chimes:Dictionary={}

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"])
	add_child(_voice)
	_voice.volume_db=-11
	hide()
	set_process(false)

func open_view(state,land,index:int=-1,sound_on:=true,still:=false)->void:
	if visible: return
	farm=state
	kin=state.family
	area=land
	village=area.visible and area.id=="village"
	_sound=sound_on
	_gentle=still
	_time=0
	who=index if index>=0 else maxi(0,maxi(kin.partner,kin.spouse))
	if not village and kin.spouse>=0:
		who=kin.spouse
		_show("home")
	elif index>=0 and index<P.size(): _show("person")
	else: _show("list",who)
	show()
	set_process(true)

func close_view(pin:=-1)->void:
	if not visible: return
	_voice.stop()
	hide()
	set_process(false)
	kin=null
	area=null
	farm=null
	_buttons=[]
	closed.emit(pin)

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus=false
		_voice.stop()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: _focus=true

func _process(dt:float)->void:
	if not visible or not _focus: return
	_elapsed+=dt
	_time+=dt
	if not _gentle: queue_redraw()

# Short plucked tones made from a damped harmonic series.
func _play(celebrate:=false)->void:
	if not _sound: return
	if not _chimes.has(celebrate):
		var melody:Array=[392,493.88,587.33,783.99,880,783.99] if celebrate else [523.25,659.25]
		var pcm:=PackedByteArray()
		var rate:=22050
		var count:=int(rate*(0.52+melody.size()*0.145))
		pcm.resize(count*2)
		for k in count:
			var value:=0.0
			for j in melody.size():
				var t:=float(k)/rate-j*0.145
				if t<0.0 or t>0.65: continue
				var a:float=TAU*t*melody[j]
				value+=(sin(a)+0.26*sin(2.01*a)+0.06*sin(4.03*a))*exp(-8*t)*minf(1,t*120)
			pcm.encode_s16(k*2,clampi(roundi(value*14500),-32000,32000))
		var sample:=AudioStreamWAV.new()
		sample.mix_rate=rate
		sample.format=AudioStreamWAV.FORMAT_16_BITS
		sample.data=pcm
		_chimes[celebrate]=sample
	_voice.stream=_chimes[celebrate]
	_voice.play()

func _location(i:int)->Dictionary:
	return area.heart_location(farm,i)

func _near()->bool:
	if village: return area.heart_near(who)
	return who==kin.spouse and _location(who).home

func _route()->String:
	if _location(who).home: return "집에 있어요. 농장에서 F2를 눌러요."
	if not _location(who).available: return "오늘 일과를 마쳤어요. 내일 다시 만나요."
	if not village: return "동쪽 솔내마을에서 F2로 길을 찾아보세요."
	return "화면의 길 안내를 따라가 가까이서 T를 눌러요."

func _relation()->String:
	if kin.proposed==who: return "wedding"
	if kin.partner==who: return "propose"
	if kin.spouse==who: return "home"
	return "confess"

func _add(action:String,label:String,arg:="")->void:
	_buttons.append([action,label,arg])

func _show(next:String,at:=0)->void:
	page=next
	note=""
	cursor=at
	_elapsed=0
	_buttons=[]
	match page:
		"list":
			for i in P.size(): _add("person",P[i].name,str(i))
		"person":
			_add("talk","안부 묻기")
			_add("gifts","선물 · 함께할 일")
			_add("story","추억 만들기")
			_add(_relation(),ACTIONS.get(_relation(),"우리 가족"))
			_add("date","둘이서 나들이")
			_add("guide","길 안내")
			_add("memo","추억 다시 보기")
			if kin.partner==who: _add("part","마음 정리")
			else: _add("list","인연 목록")
		"gifts":
			for j in 3:
				var item:String=P[who].likes[j]
				_add("gift",P[who].gifts[j]+"   × "+str(farm.item_count(item)),item)
			_add("paths","함께할 일  ·  %s  %d/3"%[Paths.TITLES[who],kin.journal(who).size()])
		"paths":
			var count:int=kin.journal(who).size()
			if count<3:
				for j in 2:
					var o:=Paths.offer(farm,who,count,j)
					_add("shared","%s  ·  %d분%s"%[o.action,o.time,"  호감 +%d"%mini(o.value,100-kin.points(who)) if kin.points(who)<100 else ""],str(j))
			if count>0: _add("album","함께 쓴 일지 다시 보기  ·  %d/3"%count)
		"album":
			var entries:Array=kin.journal(who)
			for j in entries.size():
				var o:=Paths.offer(farm,who,j,entries[j][1])
				_add("entry","%s  ·  %s"%[_stamp(entries[j][0]),o.action],str(j))
		"memo":
			for j in 2:
				_add("read",P[who].titles[j] if kin.stories(who)>j else "아직 쓰지 않은 페이지",str(j))
			if kin.spouse==who: _add("photo","혼례 사진")
		"home":
			_add("help_farm","함께 물 주기","water")
			_add("help_farm","들나물 찾기","forage")
			_add("help_farm","나란히 쉬기","rest")
			_add("names","아이 맞이하기")
			_add("children","아이의 하루 · 돌잡이!" if Dol.available(kin,farm.day) else "아이의 하루")
			_add("person","배우자와 대화",str(who))
			_add("photo","혼례 사진")
			_add("list","인연 목록")
		"names":
			for child_name in Family.CHILD_NAMES: _add("welcome",child_name,child_name)
		"children":
			for n in kin.children.size(): _add("child",kin.children[n].name+"  ·  "+kin.child_stage(farm,n),str(n))
			for n in kin.children.size():
				var child:Dictionary=kin.children[n]
				var item:=Dol.picked(kin,n)
				var days:int=child.born+Dol.FIRST_BIRTHDAY-farm.day
				var status:="돌상 차리기" if days<=0 else "%d일 뒤 첫돌"%days
				if item!="":status=Dol.OPTIONS[item][0]+" · "+Dol.OPTIONS[item][1]
				_add("dols",child.name+"의 돌잡이   ·   "+status,str(n))
		"dols":
			for key in Dol.ITEMS:_add("pick_dol",Dol.OPTIONS[key][0],key)
	cursor=clampi(cursor,0,maxi(0,_buttons.size()-1))
	queue_redraw()

func _why(action:String,arg:String)->String:
	if action in ["paths","album","entry"]: return ""
	match action:
		"list","person","memo","home","photo","gifts","child": return ""
		"read": return "" if int(arg)<kin.stories(who) else "호감도를 쌓고 추억을 만들어 보세요."
		"children": return "" if not kin.children.is_empty() else "아직 아이가 없어요."
		"dols","pick_dol":
			var i:=int(arg) if action=="dols" else _dol_child
			if i<0 or i>=kin.children.size():return "아이를 먼저 골라요."
			if action=="dols" and Dol.picked(kin,i)!="":return ""
			if not Dol.ready(kin,i,farm.day):return "태어난 지 112일 뒤에 첫돌을 맞아요. 늦어도 괜찮아요."
			if village or not _near():return "농장에서 배우자와 함께 돌상을 차려요. 평일은 17시부터 만나요."
			return ""
		"guide":
			if _near(): return "이미 가까이에 있어요."
			return "" if village and _location(who).available else _route()
		"names","welcome","help_farm":
			if village: return "농장에 돌아가 F2로 가족을 만나세요."
			if not _near(): return "배우자와 같이 있을 때 할 수 있어요. 평일에는 17시에 귀가해요."
			if action=="names":
				for n in Family.CHILD_NAMES:
					if kin.children.is_empty() or kin.children[0].name!=n: return kin.reason(farm,who,"welcome",n)
	if not _near(): return _route()
	return kin.reason(farm,who,action,arg)

func _prompt()->String:
	if note!="": return note
	if page=="list": return "숫자 또는 방향키로 선택하고 Enter로 펼쳐요. 마을에서 길 안내도 받을 수 있어요."
	if _buttons.is_empty(): return ""
	var cmd:Array=_buttons[cursor]
	var why:=_why(cmd[0],cmd[2])
	if cmd[0]=="shared":
		var o:=Paths.offer(farm,who,kin.journal(who).size(),int(cmd[2]))
		return why if why!="" else o.need+"   ·   오늘은 선물 대신 함께 시간을 보내요."
	if why!="": return why
	match str(cmd[0]):
		"paths": return "선물 대신 함께할 수 있는 세 가지 일과 준비물을 알아봐요."
		"entry","album": return "함께했던 날을 다시 읽어요. 시간도 물건도 들지 않아요."
		"person": return "마음과 안부를 살펴봐요. 배우자와도 추억을 쌓을 수 있어요."
		"guide": return "마을에서 움직이는 주민에게 가는 길을 표시해요."
		"talk": return "오늘은 어떤 하루를 보냈는지 물어봐요."
		"story": return "함께 기억할 하루   ·   "+kin.story_title(who)
		"gift": return "가방에서 하나를 꺼내 건넵니다. 오늘 줄 선물을 골라요."
		"gifts": return "선물은 1~3, 함께할 일은 4를 선택해요. 한 사람에게 하루 한 가지만 할 수 있어요."
		"memo","read","photo": return "그날을 다시 떠올려요. 기록은 달라지지 않아요."
		"help_farm":
			if cmd[2]=="forage" and farm.companion.kind=="cat":
				if kin.cat_forages(farm):
					return "오늘은 토요일! 고양이가 도와서 제철 채집물을 하나 더 찾아요."
				return "농장 가장자리에서 제철 채집물을 찾아요. 토요일에는 고양이도 도와줘요."
			return {"water":"물이 필요한 밭을 함께 돌봐요. 집에 남은 일손마다 한 칸 더 도와요.","rest":"다 같이 쉬며 기력과 마나를 회복해요.","forage":"농장 가장자리에서 제철 채집물을 찾아요."}[cmd[2]]
		"names","welcome": return "혼례 %d일 뒤부터 첫째를, 첫째를 맞고 %d일 뒤부터 둘째를 맞을 수 있어요."%[Family.FIRST_CHILD, Family.SIBLING_GAP]
		"dols":
			var item:=Dol.picked(kin,int(cmd[2]))
			return Dol.effect(item) if item!="" else "아이의 재능을 골라요. 다음에 와도 늦지 않아요."
		"pick_dol":return "숫자 또는 방향키로 선택   ·   Enter 확인   ·   Esc 다음에"
		"child","children":
			if cmd[0]=="children" and Dol.available(kin,farm.day):return "첫돌을 맞았어요! 아이의 하루에서 함께 돌상을 차려요."
			if farm.frontier: return "청소년과 견습생을 지나 3년 만에 성인이 돼요. 농장에서 F4로 함께 사냥해요."
			return "아이와 눈을 맞춰요. 아기는 14일 뒤 유아, 28일 뒤 어린이로 자라요."
		"date": return "둘만의 시간을 보내요. 결혼한 뒤에도 함께 걸을 수 있어요."
		"home": return "우리 집의 일상과 아이들의 성장을 확인해요."
		"confess","propose","part","wedding": return "마음을 전하기 전에 한 번 더 확인해요."
	return "Enter 선택     ·     Esc 돌아가기     ·     F2 덮기"

func _back()->void:
	match page:
		"list": close_view()
		"person": _show("list",who)
		"home":
			if village: _show("person",3)
			else: _show("list",who)
		"names","children": _show("home",3 if page=="names" else 4)
		"dols":_show("children",kin.children.size()+_dol_child)
		"paths": _show("gifts",3)
		"album": _show("paths",2)
		"gifts","memo": _show("person",1 if page=="gifts" else 6)
		"scene","ask": _show(_return,_previous)

func _ask(action:String,arg:String)->void:
	_choice=action
	_arg=arg
	_return=page
	_previous=cursor
	_confirm=false
	_elapsed=0.0
	page="ask"
	queue_redraw()

func _scene(title:String,body:String,pic:int,after:String,at:=0)->void:
	_heading=title
	_line=body
	_image=pic
	_return=after
	_previous=at
	_elapsed=0.0
	page="scene"
	_play(pic==0 or pic==2)
	queue_redraw()

func _child(n:int)->void:
	var row:Dictionary=kin.children[n]
	var stage:String=kin.child_stage(farm,n)
	var age:int=farm.day-row.born
	var line:String
	if stage=="아기":
		line=["작은 손이 내 손가락을 꼭 쥔다. 창문에 비친 햇살이 이불 위에서 춤춘다.","손바닥에 콩알만 한 보조개가 쏙 들어간다. 옹알이를 따라 하니 까르르 웃는다."][age%2]
	elif stage=="유아":
		line=["“또! 또!” 마당의 민들레 홀씨를 불어 주자 고사리 같은 손으로 하늘을 가리킨다.","문턱에 놓인 작은 고무신 한 켤레. 오늘은 혼자 신었다며 두 발을 쭉 내민다."][age%2]
	elif stage=="청소년":
		line=["“학교 끝나고 산길을 그렸어. 제일 먼저 표시한 곳은 우리 집이야.”","“바람에 나뭇잎이 뒤집히면 비가 온다던데. 내일 같이 살펴볼래?”"][age%2]
	elif stage=="견습생":
		line=["“진흙에 난 자국을 보니 멧돼지가 지나갔나 봐. 내년엔 나도 같이 갈래.”","“이제는 혼자서도 밭에 물을 줄 수 있어. 다음엔 산길을 가르쳐 줘.”"][age%2]
	elif stage=="성인":
		if farm.party.member==n:
			line="“내가 뒤를 볼게. 짐승이 달려든 뒤에 같이 공격하자.”  ·  동행 Lv.%d"%farm.party.level(n)
		elif farm.party.busy(farm,n):
			line="“오늘 함께한 산길, 정말 좋았어. 내일도 같이 갈까?”"
		elif farm.household.busy(farm,n):
			line="“오늘은 집안일을 맡았어. 산에는 내일 같이 가자.”"
		else:
			line="“오늘은 같이 산에 갈까? 나도 이제 내 몫을 할 수 있어.”"
	else:
		line=["“오늘은 내가 물 주는 날! 새싹들이 얼마나 컸는지 자로 재 봤어.”","“내 이름을 쓴 나무 팻말을 만들었어. 우리 밭에 꽂아도 돼?”","“저녁상엔 내가 고른 채소도 올려 줘. 잎이 제일 예쁜 걸로 골랐어.”"][age%3]
	var item:=Dol.picked(kin,n)
	if item!="" and (farm.day-row.dol_day)%3==0 and not farm.party.busy(farm,n) and not farm.household.busy(farm,n):
		line=Dol.VOICES[item][2 if age>=Family.ADULT else 1 if age>=Family.APPRENTICE else 0]
	_arg=str(n)
	_choice="child"
	var title:String=row.name+"의 하루   ·   "+stage
	if item!="":title+="   ·   "+Dol.OPTIONS[item][1]
	_scene(title,line,2,"children",n)

func _dol_memory()->void:
	var child:Dictionary=kin.children[_dol_child]
	var item:=Dol.picked(kin,_dol_child)
	var entry:Array=Dol.OPTIONS[item]
	_choice="pick_dol"
	_arg=item
	_scene("%s의 돌잡이   ·   %s   ·   %s"%[child.name,entry[0],entry[1]],
		entry[4]+"   "+Dol.effect(item),2,"children",kin.children.size()+_dol_child)

func _act(action:String,arg:String)->void:
	var err:=_why(action,arg)
	if err!="":
		if page=="ask": _back()
		note=err
		queue_redraw()
		return
	match action:
		"person":
			who=int(arg)
			_show("person",0 if _near() else 5)
		"paths","album": _show(action)
		"entry":
			var pair:Array=kin.journal(who)[int(arg)]
			var o:=Paths.offer(farm,who,int(arg),pair[1])
			_choice="entry"
			_scene(_stamp(pair[0])+"  ·  "+o.action,o.text,-1,"album",cursor)
		"guide": close_view(who)
		"list": _show("list",who)
		"gifts","memo","home","names","children": _show(action)
		"child": _child(int(arg))
		"dols":
			_dol_child=int(arg)
			if Dol.picked(kin,_dol_child)=="":_show("dols")
			else:_dol_memory()
		"pick_dol":
			if page!="ask":_ask(action,arg)
			elif Dol.choose(kin,_dol_child,farm.day,arg):_dol_memory()
			else:_back()
		"read":
			_choice="read"
			_scene(P[who].titles[int(arg)],kin.story_text(who,int(arg)),1,"memo",cursor)
		"photo":
			_choice="photo"
			_scene("우리의 혼례   ·   "+_stamp(kin.married_day),P[who].vow,0,page,cursor)
		_:
			if ACTIONS.has(action) and page!="ask":
				_ask(action,arg)
				return
			_choice=action
			_arg=arg
			var at:=cursor
			var before:int=kin.points(who)
			var title:String=P[who].name
			var message:=""
			var bg:=-1
			var after:="person"
			match action:
				"talk": message=kin.talk(farm,who)
				"shared":
					var index:int=kin.journal(who).size()
					var o:=Paths.offer(farm,who,index,int(arg))
					title=Paths.TITLES[who]+"  ·  %d장"%(index+1)
					message=kin.share(farm,who,int(arg))
					after="paths"
					at=2
				"gift":
					message=kin.gift(farm,who,arg)
					at=1
				"story":
					title=kin.story_title(who)
					message=kin.story(farm,who)
					bg=1
				"confess":
					title="우리, 오늘부터"
					message=kin.confess(farm,who)
					bg=1
				"date":
					message=kin.date(farm,who)
					title="둘이서 걷는 길   ·   %d번째"%kin.dates(who)
					bg=1
				"propose":
					title="함께할 내일"
					message=kin.propose(farm,who)
					bg=1
				"wedding":
					title="우리의 혼례   ·   "+_stamp(farm.day)
					message=kin.wedding(farm,who)
					bg=0
					after="home"
					at=0
				"part": message=kin.part(farm,who)
				"welcome":
					title="반가워, "+arg
					message=kin.welcome(farm,arg)
					after="home"
					bg=2
					at=4
				"help_farm":
					title={"water":"텃밭에 내리는 작은 비","rest":"잠깐, 나란히","forage":"풀잎 사이의 선물"}[arg]
					message=kin.help_farm(farm,arg)
					bg=3
					after="home"
			var earned:int=kin.points(who)-before
			if earned>0: title+="      호감도 +%d"%earned
			_scene(title,message,bg,after,at)

func _stamp(day:int)->String:
	return "%d년 %s %d일"%[1+floori((day-1)/112.0),["봄","여름","가을","겨울"][floori((day-1)/28.0)%4],1+(day-1)%28]

func _cols()->int:
	if page in ["paths","album"]: return 1
	return 3 if page=="list" else 1 if page in ["gifts","memo","children"] else 2

func _box_for(n:int)->Rect2:
	if page=="gifts": return Rect2(265,118+n*43,329,38)
	if page=="paths": return Rect2(265,145+n*48,329,41)
	if page=="dols" or (page=="ask" and _return=="dols"):return DolArt.box(n)
	if page=="children":return Rect2(265,120+n*43,329,37)
	if page=="list": return Rect2(23+(n%3)*200,64+floori(n/3.0)*117,194,111)
	if _cols()==1: return Rect2(265,138+n*47,329,40)
	return Rect2(262+(n%2)*172,126+floori(n/2.0)*40,166,35)

func _select(n:int)->void:
	if n<0 or n>=_buttons.size(): return
	cursor=n
	_act(_buttons[n][0],_buttons[n][2])

func _input(e:InputEvent)->void:
	if not visible or not _focus: return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_F2: close_view();return
		if k==KEY_ESCAPE: _back();return
		var enter:=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
		if page=="ask":
			if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB]: _confirm=not _confirm
			elif k==KEY_Y or (enter and _confirm): _act(_choice,_arg)
			elif k==KEY_N or enter: _back()
		elif page=="scene":
			if enter: _back()
		elif not _buttons.is_empty():
			var n:=_buttons.size()
			note=""
			if k>=KEY_1 and k<=KEY_8:
				if page=="list" and k-KEY_1<n: cursor=k-KEY_1
				else: _select(k-KEY_1)
			elif k in [KEY_LEFT,KEY_A]: cursor=posmod(cursor-1,n)
			elif k in [KEY_RIGHT,KEY_D,KEY_TAB]: cursor=posmod(cursor+1,n)
			elif k in [KEY_UP,KEY_W]: cursor=posmod(cursor-_cols(),n)
			elif k in [KEY_DOWN,KEY_S]: cursor=posmod(cursor+_cols(),n)
			elif enter: _select(cursor)
		queue_redraw()
	elif e is InputEventMouse:
		get_viewport().set_input_as_handled()
		var pt:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		var click:bool=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not e.double_click
		if click and X.has_point(pt):
			_back()
			return
		if page=="ask":
			if click and NO.has_point(pt): _back()
			elif click and YES.has_point(pt): _act(_choice,_arg)
		elif page=="scene":
			if click and NEXT.has_point(pt): _back()
		elif click or e is InputEventMouseMotion:
			for n in _buttons.size():
				if _box_for(n).has_point(pt):
					if n!=cursor:
						cursor=n
						note=""
					if click: _select(n)
					break
		queue_redraw()

func _rect(r:Rect2,c:Color,edge:=Color.TRANSPARENT,radius:=6)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	style.anti_aliasing=false
	if edge.a>0:
		style.set_border_width_all(1)
		style.border_color=edge
	draw_style_box(style,r)

func _text(line:String,x:float,y:float,w:int,sz:=12,tint:=INK,center:=false)->void:
	while sz>9 and _font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w: sz-=1
	draw_string(_font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,sz,tint)

func _para(line:String,x:int,y:int,w:int,sz:=14,tint:=INK,gap:=21)->void:
	var current:=""
	for token in line.split(" "):
		var test:String=token if current=="" else current+" "+token
		if _font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w:
			_text(current,x,y,w,sz,tint)
			y+=gap
			current=token
		else: current=test
	if current!="": _text(current,x,y,w,sz,tint)

func _heart(p:Vector2,unit:float,c:Color)->void:
	for row in 6:
		var data:String=["0110110","1111111","1111111","0111110","0011100","0001000"][row]
		for col in 7:
			if data[col]=="1": draw_rect(Rect2(p+Vector2(col,row)*unit,Vector2.ONE*unit),c)

func _hearts(i:int,x:int,y:int,wide:=false)->void:
	var value:int=kin.points(i)
	var step:=19 if wide else 10
	for k in 10:
		var at:=Vector2(x+step*k,y)
		_heart(at,2 if wide else 1,BERRY if value>k*10 else Color("#cdbf9e"))
	if wide: _text("%d / 100"%value,x,y+34,185,12,WINE,true)

func _card(i:int)->void:
	var r:=_box_for(i)
	var on:=cursor==i
	var tint:=Color(SHADES[i])
	var info:=_location(i)
	var col:=IVORY if on else INK
	if on: _rect(r.grow(2),GOLD)
	_rect(r,MOSS if on else IVORY,PINE if on else EARTH)
	var x:int=roundi(r.position.x)
	var y:int=roundi(r.position.y)
	_rect(Rect2(x+5,y+5,78,101),tint)
	Art.sprite(self,"yeon_portraits",i,Rect2(x+5,y+7,78,99))
	_rect(Rect2(x+6,y+6,17,17),PINE,Color.TRANSPARENT,4)
	_text(str(i+1),x+6,y+19,17,10,GOLD,true)
	_text(P[i].name,x+91,y+24,60,15,col)
	_text(kin.stage(i),x+149,y+24,39,11,GOLD if on else WINE,true)
	_text(P[i].job,x+91,y+43,101,11,col)
	_hearts(i,x+91,y+52)
	_text(str(kin.points(i))+" / 100",x+91,y+75,95,11,GOLD if on else TEA)
	_text(str(info.label),x+91,y+96,95,11,col)

func _draw_family()->void:
	var names:Array=[]
	for n in kin.children.size():
		var child:Dictionary=kin.children[n]
		names.append(child.name+" · "+kin.child_stage(farm,n))
	_rect(Rect2(31,70,209,216),Color("#ead5ad"))
	Art.sprite(self,"yeon_days",2,Rect2(34,73,203,137),Color.WHITE,false)
	Art.sprite(self,"yeon_home",0,Rect2(43,104,65,94))
	Art.sprite(self,"yeon_folk",who,Rect2(162,98,64,100))
	for n in kin.children.size(): _draw_child(n,120+34*n,204)
	_text(P[who].name+" 씨와 결혼한 지 %d일"%(farm.day-kin.married_day+1),34,231,203,13,INK,true)
	if names.is_empty():
		_text("우리 둘의 작은 농장",34,261,203,12,TEA,true)
	else:
		for j in names.size():
			var age:int=farm.day-kin.children[j].born
			var line:String=names[j]
			for milestone in [Family.TODDLER,Family.OLDER,Family.TEEN,Family.APPRENTICE,Family.ADULT]:
				if age<milestone:
					line+="   ·   %d일 뒤 성장"%(milestone-age)
					break
			if age>=Family.ADULT and farm.frontier:
				line+="   ·   동행 Lv.%d"%farm.party.level(j)
			_text(line,34,254+j*20,203,11,TEA,true)

func _draw_child(i:int,x:float,y:float)->void:
	var stage:String=kin.child_stage(farm,i)
	if stage=="아기":
		Art.sprite(self,"yeon_home",1,Rect2(x-21,y-43,42,43))
	else:
		var h:int={"유아":52,"어린이":69,"청소년":76,"견습생":82,"성인":89}[stage]
		var grown:=stage in ["견습생","성인"]
		Art.sprite(self,"neighbors" if grown else "yeon_folk",Family.Party.HIKERS[i] if grown else 6+i,Rect2(x-h*0.34,y-h,h*0.68,h))

func _detail()->void:
	var entry:Dictionary=P[who]
	var home:=page in ["home","children","names"]
	if home: _draw_family()
	else:
		_rect(Rect2(31,67,209,220),Color(SHADES[who]),EARTH)
		Art.sprite(self,"yeon_portraits",who,Rect2(53,70,165,172))
		_rect(Rect2(31,232,209,55),IVORY,EARTH)
		_hearts(who,44,243,true)
	var label:=str(entry.name)+"   ·   "+str(entry.job)+"   ·   "+str(entry.age)+"세"
	if home: label="우리 집   ·   "+_stamp(kin.married_day)+"에 올린 혼례"
	_text(label,263,85,332,16,PINE)
	var detail:String=entry.hobby
	match page:
		"gifts": detail="하루에 한 가지   ·   선물하기 또는 함께할 일"
		"paths":
			var count:int=kin.journal(who).size()
			detail="%s  ·  %d/3장  ·  일주일에 한 장씩"%[Paths.TITLES[who],count]
			if count<3:
				_text(Paths.ENTRIES[who][count][0],263,133,333,13,PINE)
			else:
				_text("함께한 세 날을 일지에 남겼어요.",263,133,333,13,PINE)
		"album": detail=Paths.TITLES[who]+"   ·   함께 쓴 일지"
		"memo": detail="함께 만든 추억   ·   %d / 2"%kin.stories(who)
		"names": detail="아이 이름을 고르고 두 사람의 마음을 확인하세요."
		"children": detail="오늘의 이야기와 첫돌의 추억을 펼쳐 보세요."
		"home":
			detail="오늘 함께한 일   ·   "+str({"water":"텃밭 물 주기","rest":"마루에서 쉬기","forage":"들나물 찾기"}.get(kin.help_kind,"한 번")) if kin.help_day==farm.day else "가족과 하루 한 번   ·   물 주기, 채집, 휴식 중 하나"
			if not _location(who).home: detail="배우자 외출 중   ·   평일 17시 귀가, 주말에는 농장에서 만나요."
		"person":
			if not _near(): detail="지금   ·   "+str(_location(who).label)+"    /    "+kin.stage(who)
			elif kin.partner==who and kin.proposed!=who:
				detail="교제 %d/%d일   ·   나들이 %d/%d번   ·   추억 %d/2"%[farm.day-kin.dating_day, Family.COURTSHIP,kin.dates(who),Family.MIN_DATES,kin.stories(who)]
			elif kin.partner==who or kin.spouse==who:
				detail=kin.stage(who)+"   ·   나들이 %d번   ·   추억 %d / 2"%[kin.dates(who),kin.stories(who)]
			else: detail=kin.stage(who)+"   ·   "+detail
	_text(detail,263,108,335,12,TEA)
	for n in _buttons.size():
		var cmd:Array=_buttons[n]
		var r:=_box_for(n)
		var on:=cursor==n
		var off:=_why(cmd[0],cmd[2])!=""
		_rect(r,PINE if on else Color("#ecdfc3") if off else IVORY,MOSS if on else EARTH)
		_text(str(n+1),r.position.x+3,r.get_center().y+4,24,11,GOLD if on else TEA,true)
		_text(cmd[1],r.position.x+29,r.get_center().y+5,int(r.size.x)-33,13,IVORY if on else TEA if off else INK)
	if page=="memo" and kin.spouse!=who:
		_text("첫 추억은 호감도 20, 두 번째는 60부터 만들어요.",266,263,328,11,TEA)
	if page=="children" and kin.children.size()<2:
		_text("첫째를 맞고 %d일 뒤부터 둘째를 맞을 수 있어요."%Family.SIBLING_GAP,266,263,328,11,TEA)

func _question()->void:
	draw_rect(Rect2(0,0,640,360),Color("#0a211dcc"))
	_rect(Rect2(105,78,430,203),IVORY,EARTH,9)
	var title:String=ACTIONS.get(_choice,"")+"   ·   "+P[who].name
	var body:String=WORDS.get(_choice,"")
	if _choice=="pick_dol":
		title=kin.children[_dol_child].name+"의 돌잡이   ·   "+Dol.OPTIONS[_arg][0]
		body=Dol.effect(_arg)+". 선택한 재능은 바꿀 수 없어요. 이대로 정할까요?"
	_text(title,128,114,383,18,WINE,true)
	if _choice=="shared":
		var o:=Paths.offer(farm,who,kin.journal(who).size(),int(_arg))
		body="%s  ·  %s  ·  %d분. 오늘은 선물 대신 같이할까요?"%[o.action,o.need,o.time]
	if _choice=="gift": body="%s 한 개를 건넬까요? 오늘의 선물은 한 번만 줄 수 있어요."%P[who].gifts[P[who].likes.find(_arg)]
	if _choice=="welcome": body="아이 이름을 ‘%s’로 정할까요? 두 사람의 농장에서 함께 자랄 거예요."%_arg
	_para(body,137,151,367,14,INK,23)
	_rect(YES,PINE if _confirm else PAPER,EARTH)
	_rect(NO,PAPER if _confirm else PINE,EARTH)
	_text("N   다음에",174,234,134,13,TEA if _confirm else IVORY,true)
	_text("Y   "+("기러기 놓기" if _choice=="wedding" else "좋아요"),336,234,134,13,IVORY if _confirm else TEA,true)
	_text("← →  선택      Enter  확인      Esc  돌아가기",122,266,397,11,TEA,true)

func _wood_goose()->void:
	# A carved goose on the low wedding table.
	for r in [Rect2(290,217,58,6),Rect2(295,222,5,11),Rect2(338,222,5,11)]: draw_rect(r,Color("#673932"))
	draw_rect(Rect2(291,216,56,3),Color("#e99b47"))
	for r in [Rect2(307,207,21,9),Rect2(325,197,5,16),Rect2(324,196,9,6),Rect2(303,205,7,6)]:
		draw_rect(r,Color("#773a20"))
	draw_rect(Rect2(309,208,14,5),Color("#cf7936"))
	draw_rect(Rect2(333,199,5,2),GOLD)
	draw_rect(Rect2(329,197,2,2),Color.BLACK)
	draw_rect(Rect2(324,203,7,2),BERRY)
	draw_rect(Rect2(327,205,2,6),Color("#3687a0"))

func _scene_draw()->void:
	if _image<0:
		_rect(Rect2(25,25,590,311),IVORY,EARTH,12)
		_rect(Rect2(37,37,219,287),Color(SHADES[who]))
		Art.sprite(self,"yeon_portraits",who,Rect2(37,51,219,273))
		_text(_heading,278,81,308,17,WINE)
		_hearts(who,278,101)
		_para(_line,278,158,306,15,PINE,25)
		_text(kin.stage(who)+"   ·   마음 "+str(kin.points(who))+" / 100",278,279,288,13,TEA)
	else:
		# Keep the full width and a little ground in front of the subjects.
		var tex:=Art.world_texture("yeon_days")
		if tex!=null:
			var part:=Art.world_source_box("yeon_days",_image)
			var h:=part.size.x*245.0/640
			part.position.y+=(part.size.y-h)*[0.50,0.55,0.62,0.62][_image]
			part.size.y=h
			draw_texture_rect_region(tex,Rect2(0,0,640,245),part)
		if _image==2 and _choice=="child":
			_draw_child(int(_arg),320,210)
			_heart(Vector2(312,113),2,BERRY)
		else:
			var together:=_image in [2,3]
			var x:=219 if together else 275
			var y:=214
			var she:=417 if together else 366
			if _choice=="pick_dol":
				x=193
				she=447
			draw_circle(Vector2(x,y-6),16,Color("#4a261a40"))
			draw_circle(Vector2(she,y-6),16,Color("#4a261a40"))
			Art.sprite(self,"yeon_home",2 if _image==0 else 0,Rect2(x-39,y-103,78,103))
			Art.sprite(self,"yeon_brides" if _image==0 else "yeon_folk",who,Rect2(she-40,y-105,80,105))
			if _image==0: _wood_goose()
			if _choice=="pick_dol":DolArt.celebration(self,_arg)
			elif together:
				for i in kin.children.size():
					_draw_child(i,320 if kin.children.size()==1 else 293+55*i,224)
			if _image==0 or _choice in ["confess","date","propose","welcome"]:
				_heart(Vector2(309,76+sin(_time*3)*3 if not _gentle else 76),3,BERRY)
			if not _gentle and _image in [0,1,3]:
				for i in 22:
					var px:=fposmod(i*117+_elapsed*18+sin(i+_elapsed)*12,635)
					var py:=fposmod(i*61+_elapsed*(19+i%12),239)
					draw_rect(Rect2(px,py,3+i%3,2),Color("#ffe2bdbb") if _image!=0 else Color("#fab4bfee"))
		_rect(Rect2(18,15,221,30),Color("#183f36ed"),EARTH)
		var stamp_day:int=kin.married_day if _choice=="photo" else farm.day
		if _choice=="pick_dol":stamp_day=kin.children[_dol_child].dol_day
		_text("솔내마을   ·   "+_stamp(stamp_day),18,35,221,13,IVORY,true)
		_rect(Rect2(0,242,640,118),IVORY,EARTH,0)
		_text(_heading,29,271,557,17,WINE)
		_para(_line,29,296,420,14,PINE,20)
	_rect(NEXT,PINE)
	_text("Enter   계속",465,319,137,14,IVORY,true)

func _draw()->void:
	if not visible or farm==null: return
	_rect(Rect2(0,0,640,360),Color("#0f241ff0"),Color.TRANSPARENT,0)
	if page=="scene":
		_scene_draw()
		return
	_rect(Rect2(11,9,618,342),PAPER,TEA,11)
	_rect(Rect2(15,12,610,43),PINE)
	var heading:String={"list":"인연 수첩","home":"우리 가족","person":"마주 앉아","memo":"우리의 추억","gifts":"마음을 담아","paths":"함께할 일","album":"함께 쓴 일지","names":"새 식구","children":"아이의 하루","dols":"첫돌  ·  돌잡이"}.get(_return if page=="ask" else page,"인연 수첩")
	_heart(Vector2(31,28),2,BERRY)
	_text(heading,54,41,199,19,IVORY)
	_text(_stamp(farm.day)+"     ·     "+("솔내마을" if village else "우리 농장"),255,39,247,12,GOLD,true)
	_rect(X,Color("#ebd9ae"))
	_text("Esc   "+("닫기" if page=="list" else "뒤로"),514,38,96,12,INK,true)
	if page=="list":
		for i in P.size(): _card(i)
	elif page=="dols" or (page=="ask" and _return=="dols"):DolArt.draw(self,_dol_child)
	else: _detail()
	_rect(Rect2(22,301,596,40),Color("#ead9b3"))
	_text(_prompt(),30,326,580,13,WINE if note!="" else TEA,true)
	if page=="ask": _question()
