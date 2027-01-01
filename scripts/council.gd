extends RefCounted
## The ledger belongs to one homestead. Derived estimates never mutate it.
## Time, goods and public funds change only after a successful second confirmation.
const RESIDENTS:=["village","farmer","smith","grandma","mail","market","food","seeds","cook"]
const TASKS:=["골목 청소","어르신 반찬 나눔","장터 일손","숲길 정비"]
const SERVICE_NOTES:=["만식과 물길을 막은 낙엽을 걷어요.","순덕 어르신과 이웃집에 반찬을 나눠요.","옥분과 오일장 천막을 펴고 짐을 날라요.","태경과 망가진 숲길 계단을 손봐요."]
const NEIGHBORS:=["farmer","grandma","market","smith"]
const THANKS:=["만식 씨가 빗자루를 건넸다. 골목 끝까지 물이 잘 흐른다.","반찬통을 돌려받았다. 안에는 어르신의 손편지가 들었다.","비가 내려도 장을 펼 수 있게 옥분 씨와 줄을 단단히 묶었다.","등굣길의 낡은 나무 계단을 태경 씨와 함께 갈았다."]
const NAMES:=["농수로","오일장","마을 쉼터","생태숲"]
const COSTS:=[2400,3800,5600]
const SEASONS:=["봄","여름","가을","겨울"]
const OFFICE_HOURS:="오전 9시부터 오후 6시까지 열려요."
const REQUIREMENTS:=[30000,6,38,10]
const TITLES:=["재산","인맥","호감도","봉사"]
const DAYS:=112
const WEEK:=7
const MAX_FUND:=22000
const BASE_GRANT:=9600
const REQUEST_RATE:=80
const SPONSOR:=120
const EVENT_NAMES:=["모내기 잔치","야시장","마을 잔치","숲 해설회"]
const MAX_DAY:=4000000
const TRACKS:=["mountain","land","water","cave"]
const TRACK_NAMES:=["산 · 임업과 사냥","땅 · 농업과 축산","물 · 낚시와 잠수","동굴 · 채광과 전투"]
const TRACK_INFO:=[
	"숲 일손 품삯 +20% · 내 가게의 목재, 버섯 등 임산물 판매 +10%",
	"밭과 목장 품삯 +20% · 내 가게 농축산물 판매 +10% · 농기계 임대 10% 추가 할인",
	"가게 품삯 +20% · 내 가게 수산물 판매 +10% · 챔질 여유 0.2초, 잠수 공기 3초 추가",
	"광산 품삯 +20% · 내 가게의 광석과 던전 전리품 판매 +10%"
]
const PRIORITIES:=[3,0,1,2]
var industry:=""
var chosen_on:=0
var joined:=0
var last_service:=0
var counts:Array[int]=[0,0,0,0]
var talks:Dictionary={}
var last_vote:=0
var result:=0
var wins:=0
var won_year:=0
var funds:=0
var levels:Array[int]=[0,0,0,0]
var last_project:=0
var events:=0
var honors:=0
var history:Array[String]=[]

static func year(day:int)->int:
	return floori((day-1)/112.0)+1

static func quarter(day:int)->int:
	return floori((day-1)/28.0)

static func week(day:int)->int:
	return floori((day-1)/7.0)

static func stamp(day:int)->String:
	return "%d년 %s %d일"%[year(day),SEASONS[quarter(day)%4],posmod(day-1,28)+1]

func chief(day:int)->bool:
	return won_year>0 and day>=(won_year-1)*DAYS+99 and day<(won_year+1)*DAYS+99

# The village keeps its permanent works, but the economic mandate ends
# with the elected term. A new chief gets a fresh decision on election day.
func direction(day:int)->String:
	if chosen_on==0 or day<chosen_on or not chief(day):return ""
	return industry

func rank(day:int)->String:
	if chief(day):return "명예 이장" if honors>0 else "마을 이장"
	if wins>0:return "전임 이장"
	if joined>0:return "청년회 간사" if service()>=8 else "청년회원"
	return "마을 주민"

func service()->int:
	return counts[0]+counts[1]+counts[2]+counts[3]

func total()->int:
	return levels[0]+levels[1]+levels[2]+levels[3]

func _note(day:int,text:String)->String:
	history.push_front(stamp(day)+"  "+text)
	if history.size()>24:history.pop_back()
	return text

func greet(person:String,day:int)->bool:
	if not RESIDENTS.has(person) or day<113:return false
	var row:Array=talks.get(person,[0,0])
	if row[1]>=day or row[0]>=6:return false
	talks[person]=[row[0]+1,day]
	return row[0]==2

func assets(f)->int:
	var worth:int=f.coins
	for i in f.coop.SITES.size():
		if f.coop.stage(i)>0:worth+=int(f.coop.SITES[i].price)
	for id in f.FarmBuildings.FEES:
		if f.housing_built(id):
			worth+=int(f.FarmBuildings.FEES[id][0])
			if f.housing_level(id)>=2:worth+=int(f.FarmBuildings.FEES[id][1])
	worth+=[0,800,4000][clampi(f.home_level-1,0,2)]
	return worth

func _support(f)->Dictionary:
	# Community groups and repeated contacts count, not the same greeting spammed.
	var contacts:=0
	var fond:=0
	for k in talks:
		var n:int=talks[k][0]
		if n>=3:contacts+=1
		fond+=mini(n,4)
	var mentors:int=f.coop.mentors()
	var desk:=0
	for n in f.jobs.snapshot().visits:
		if n>0:desk+=1
	var bonds:=0
	var warm:=0
	for i in 6:
		var points:int=f.family.points(i)
		if points>=8:bonds+=1
		warm+=mini(3,floori(points/8.0))
	var network:=mini(12,contacts+mentors+mini(4,desk)+bonds)
	var varied:=0
	var credit:=0
	for amount in counts:
		if amount>0:varied+=1
		credit+=mini(4,amount)*2
	var favor:=mini(100,mini(fond,20)+mini(12,mentors*2)+mini(12,desk*2)+mini(12,warm)+credit+mini(12,service()/3)+mini(8,total()))
	if f.frontier:favor=mini(100,favor+f.neighborhood.rank()*2)
	var wealth:=assets(f)
	# Publicly visible, deterministic ballot. Capital gives at most 4 of 31 votes.
	var votes:=mini(4,floori(wealth/30000.0))+mini(7,network*3/5)+mini(9,favor/11)+mini(5,service()/6)+varied
	# Two local seats care about completed works and community gatherings.
	if total()>=4:votes+=1
	if total()>=8 and events>0:votes+=1
	if last_service>0 and f.day-last_service>=28:votes=maxi(0,votes-3)
	return {"wealth":wealth,"network":network,"favor":favor,"votes":votes}

func _election_day(day:int)->int:
	var y:=maxi(3,year(day))
	if won_year>0:y=maxi(y,won_year+2)
	if last_vote>0:y=maxi(y,year(last_vote)+1)
	return (y-1)*112+99

func _qualify(f,s:Dictionary)->String:
	if joined==0:return "먼저 청년회에 가입하세요."
	if f.day<_election_day(f.day):return stamp(_election_day(f.day))+"부터 출마 가능"
	if f.day-joined<84:return "가입한 지 84일이 지나야 해요."
	var need:=[s.wealth,s.network,s.favor,service()]
	for i in 4:
		if need[i]<REQUIREMENTS[i]:return "%s %d 더 필요해요."%[TITLES[i],REQUIREMENTS[i]-need[i]]
	return ""

func request(day:int)->int:
	# Rotate within the four seasons, with a different starting point every year.
	var k:=posmod(quarter(day)+year(day)-1,4)
	for offset in 4:
		if levels[(k+offset)%4]<3:return (k+offset)%4
	return k

func cost(i:int,day:int)->int:
	var base:int=1600 if levels[i]>=3 else COSTS[levels[i]]
	var policy:=TRACKS.find(direction(day))
	# A project qualifying in both ways still receives a single reduction.
	var preferred:bool=policy>=0 and PRIORITIES[policy]==i
	return base*REQUEST_RATE/100 if request(day)==i or preferred else base

func _project_desc(i:int)->String:
	var lv:=mini(3,levels[i]+1)
	if levels[i]>=3:return "잔칫상 · 기력 20, 체력과 마나 5 회복."
	match i:
		0:return "밭 %d칸 급수 · 농기계 임대 %d%% 할인."%[lv*2,10*lv]
		1:return "직판 좌판 보너스가 %d%%로 올라요."%(20+lv*3)
		2:return "벤치에서 쉴 때 기력 %d 추가 회복."%(lv*2)
		_:return "채집 기력 −%d · 잣나무 숲 보호."%lv

func _row(id:String,title:String,desc:String,cost_label:String,reason:String,level:=0)->Dictionary:
	return {"id":id,"title":title,"desc":desc,"cost":cost_label,"reason":reason,"level":level}

func _hours(f)->String:
	return "" if f.minute_of_day>=540 and f.minute_of_day<1080 else OFFICE_HOURS

func _directions(f)->Array:
	var options:=[]
	var today:int=f.day
	var current:=direction(today)
	var end:=(won_year+1)*DAYS+98
	for i in TRACKS.size():
		var selected:bool=current==TRACKS[i]
		var reason:=""
		if not chief(today):reason="이장으로 당선되면 결정할 수 있어요."
		elif selected:reason="현재 마을이 키우는 분야예요."
		elif chosen_on and chosen_on+DAYS>today:
			reason=("변경 가능일 · "+stamp(chosen_on+DAYS)) if chosen_on+DAYS<=end else "다음 임기에 다시 결정할 수 있어요."
		else:reason=_hours(f)
		var status:="임기 끝까지 적용" if not selected else "현재 추진 중"
		var item:=_row("focus"+str(i),TRACK_NAMES[i],TRACK_INFO[i],status,reason)
		item["project"]=NAMES[PRIORITIES[i]]+" 사업비 20% 절약"
		item["selected"]=selected
		item["preview"]="결정 후 112일 또는 임기 종료까지 바꿀 수 없어요."
		item["end"]=stamp(end) if chief(today) else ""
		options.append(item)
	return options

func info(f)->Dictionary:
	var s:=_support(f)
	var y:=year(f.day)
	var current:=chief(f.day)
	var join_reason:=""
	if joined>0:join_reason=stamp(joined)+" 가입"
	elif f.day<113:join_reason="2년 차 봄에 가입할 수 있어요."
	else:join_reason=_hours(f)
	var rows:=[]
	var projects:=[]
	var stats:=[]
	var used:=last_service>0 and week(last_service)==week(f.day)
	for i in 4:
		var r:=""
		if joined==0:r="먼저 청년회에 가입하세요."
		elif used:r="다음 봉사는 "+stamp((week(f.day)+1)*7+1)
		elif i==2 and f.day%5!=0:r="다음 장날은 "+stamp(f.day+5-f.day%5)
		elif i==1 and f.coins<200:r="반찬 재료비 200원이 필요해요."
		elif i==3 and f.item_count("wood")<2:r="목재 2개가 필요해요."
		elif not f.vitals.can_spend(4):r="기력이 4 필요해요."
		else:r=_hours(f)
		rows.append(_row("work"+str(i),TASKS[i],SERVICE_NOTES[i],["60분 · 기력 4","60분 · 200원 · 기력 4","60분 · 기력 4","60분 · 목재 2 · 기력 4"][i],r))
		var p:=""
		var price:=cost(i,f.day)
		if not current:p="이장 임기 중에 결정할 수 있어요."
		elif last_project>0 and quarter(last_project)==quarter(f.day):p="다음 계절에 다시 의논해요."
		elif funds<price:p="마을 기금 %d원 부족"%(price-funds)
		else:p=_hours(f)
		var title:String=EVENT_NAMES[i] if levels[i]>=3 else NAMES[i]
		var item:=_row("plan"+str(i),title,_project_desc(i),"30분 · 기금 %d원"%price,p,levels[i])
		var after:int=funds-price
		item["preview"]="완공 %d/12 · 집행 후 %d원"%[total()+1,after] if levels[i]<3 else ("이번 철 공사를 쉬어요. 남은 공사 %d단계 · 잔액 %d원"%[12-total(),after] if total()<12 else "명예 이장 · 잔치 후 %d원"%after)
		projects.append(item)
		stats.append({"title":TITLES[i],"value":[s.wealth,s.network,s.favor,service()][i],"need":REQUIREMENTS[i]})
	var reason:=_qualify(f,s)
	if reason=="":reason=_hours(f)
	var term:="선거 · "+stamp(_election_day(f.day))+"~28일"
	if current:term="임기 · %d년 겨울 14일까지"%(won_year+2)
	var goal:="마을 F4 · 2년 차부터 청년회 가입" if y==1 else "청년회에 가입하고 이웃과 인사해요."
	if joined:
		goal="일손과 인사로 인맥을 넓혀요. 같은 주민은 사흘 인사해요."
		if service()<10:goal="주 1회 봉사 · 장날, 골목, 숲길, 반찬 나눔"
		elif current:goal="6 마을 방향에서 키울 산업을 정해 보세요." if direction(f.day)=="" else "주민 제안과 마을 주력 사업은 기금 20% 절약"
		elif reason=="":goal="과반 16표로 당선 · 결과는 마을 기록에 남아요."
		elif s.votes>=16:goal=term
		if last_service>0 and f.day-last_service>=28:goal="봉사를 한 계절 쉬었어요. 일손을 보태면 3표를 되찾아요."
	var ballot:="과반 16표 · 임기 2년 · 겨울 15~28일"
	if last_vote>0:ballot="직전 %d표 %s · 과반 16표 · 임기 2년"%[result,"당선" if result>=16 else "낙선"]
	s.merge({"year":y,"season":SEASONS[quarter(f.day)%4],"day":posmod(f.day-1,28)+1,
	"joined":joined>0,"chief":current,"role":rank(f.day),"fond":s.favor,"funds":funds,"money":f.coins,"term":term,"goal":goal,
	"request":"주민 제안 · "+(EVENT_NAMES[request(f.day)] if levels[request(f.day)]>=3 else NAMES[request(f.day)])+"  20% 절약",
	"directions":_directions(f),"industry":direction(f.day),
	"service":service(),"history":history.duplicate(),"stats":stats,"actions":rows,"projects":projects,
	"join":_row("join","청년회 가입","이웃과 일하며 마을 일을 배워요.","가입비 없음",join_reason),
	"election":_row("vote","이장 연임 도전" if wins else "이장 출마",ballot,"투표 60분",reason)})
	return s

func act(f,id:String)->String:
	var data:=info(f)
	var row:Dictionary={}
	for item in [data.join,data.election]+data.actions+data.projects+data.directions:
		if item.id==id:row=item
	if row.is_empty():return "진행할 일을 고르세요."
	if row.reason!="":return row.reason
	if id=="join":
		joined=f.day
		return _note(f.day,"청년회에 가입했어요. 다음 모임은 골목에서 만나요.")
	if id=="vote":
		last_vote=f.day
		result=data.votes
		f.tick(60.0/f.GAME_MINUTES_PER_SECOND)
		if result<16:return _note(f.day,"%d표로 낙선. 내년 겨울에 다시 만나요."%result)
		won_year=year(f.day)
		industry=""
		chosen_on=0
		wins+=1
		var grant:=mini(BASE_GRANT,MAX_FUND-funds)
		funds+=grant
		return _note(f.day,"%d표로 이장 당선! 마을 기금 +%d원 · 6 마을 방향에서 주력 산업을 정해요."%[result,grant])
	var i:=int(id.right(1))
	if id.begins_with("focus"):
		industry=TRACKS[i]
		chosen_on=f.day
		f.tick(30.0/f.GAME_MINUTES_PER_SECOND)
		return _note(f.day,"%s 육성 결정 · %s 사업비 20%% 절약 · 임기 끝까지 적용"%[TRACK_NAMES[i],NAMES[PRIORITIES[i]]])
	if id.begins_with("work"):
		if i==1:f.coins-=200
		if i==3:f.remove_item("wood",2)
		f.vitals.spend(4)
		counts[i]+=1
		last_service=f.day
		if f.frontier:f.neighborhood.neighbor(f.day)
		greet(NEIGHBORS[i],f.day)
		funds=mini(MAX_FUND,funds+SPONSOR)
		f.train_class(["forest","ranch","farm","forest"][i],1)
		f.tick(60.0/f.GAME_MINUTES_PER_SECOND)
		return _note(f.day,THANKS[i])
	var price:=cost(i,f.day)
	funds-=price
	last_project=f.day
	f.tick(30.0/f.GAME_MINUTES_PER_SECOND)
	if levels[i]>=3:
		events+=1
		f.vitals.recover(20,5,5)
		return _note(f.day,EVENT_NAMES[i]+" 개최 · 주민과 잔칫상을 나눴어요.")
	levels[i]+=1
	if total()==12:honors=f.day
	var note:="%s %d단계 완공 · 기금 −%d원"%[NAMES[i],levels[i],price]
	if honors==f.day:note+=" · 솔내 명예 이장"
	return _note(f.day,note)

func snapshot()->Dictionary:
	var data:={"joined":joined,"last_service":last_service,"counts":counts.duplicate(),"talks":talks.duplicate(true),
	"last_vote":last_vote,"result":result,"wins":wins,"won_year":won_year,"funds":funds,"levels":levels.duplicate(),
	"last_project":last_project,"events":events,"honors":honors,"history":history.duplicate()}
	if chosen_on:data["industry"]={"id":industry,"day":chosen_on}
	return data

func empty()->bool:
	return joined==0 and talks.is_empty()

static func _num(x:Variant,hi:int)->bool:
	return (x is int or x is float) and is_finite(x) and x>=0 and x<=hi and x==floorf(x)

func restore(data:Variant,day:int)->bool:
	# Restore into a fresh ledger. The owning farm commits it only after all checks.
	if not data is Dictionary or data.size()!=14+int(data.has("industry")):return false
	for key in ["joined","last_service","last_vote","last_project","honors","events","wins","won_year"]:
		if not _num(data.get(key),day):return false
	if not _num(data.get("funds"),MAX_FUND) or not _num(data.get("result"),31):return false
	for key in ["counts","levels"]:
		if not data.get(key) is Array or data[key].size()!=4:return false
		for x in data[key]:
			if not _num(x,3 if key=="levels" else day):return false
	if not data.get("history") is Array or data.history.size()>24:return false
	for line in data.history:
		if not line is String or line.length()>128 or "\n" in line:return false
		history.append(line)
	if not data.get("talks") is Dictionary:return false
	for id in data.talks:
		var t:Variant=data.talks[id]
		if not id in RESIDENTS or not t is Array or t.size()!=2 or not _num(t[0],6) or not _num(t[1],day) or t[0]<1 or t[0]>t[1]-112:return false
		talks[id]=[int(t[0]),int(t[1])]
	for i in 4:
		counts[i]=int(data.counts[i])
		levels[i]=int(data.levels[i])
	joined=int(data.joined)
	last_service=int(data.last_service)
	last_vote=int(data.last_vote)
	result=int(data.result)
	wins=int(data.wins)
	won_year=int(data.won_year)
	funds=int(data.funds)
	events=int(data.events)
	honors=int(data.honors)
	last_project=int(data.last_project)
	industry=""
	chosen_on=0
	if data.has("industry"):
		var decision:Variant=data.industry
		if not decision is Dictionary or decision.size()!=2 or not decision.get("id") in TRACKS:return false
		if not _num(decision.get("day"),day) or wins==0:return false
		chosen_on=int(decision.day)
		industry=decision.id
		if not chief(chosen_on) or (result>=16 and chosen_on<last_vote):return false
	if joined==0:return service()+last_service+last_vote+result+wins+won_year+funds+events+total()+honors+last_project==0 and history.is_empty()
	if joined<113 or history.is_empty() or (last_service==0)!=(service()==0):return false
	if service()>0 and (last_service<joined or service()>week(last_service)-week(joined)+1):return false
	if (last_vote==0)!=(result==0) or (wins==0)!=(won_year==0):return false
	if last_vote and (last_vote<323 or last_vote-joined<84 or posmod(last_vote-1,112)<98 or service()<10):return false
	if wins>0 and (won_year<3 or won_year>year(last_vote) or wins>(won_year-1)/2 or joined+84>won_year*112):return false
	if result>=16 and (wins==0 or won_year!=year(last_vote)):return false
	if result<16 and wins and year(last_vote)<won_year+2:return false
	# Even the least expensive history must fit all income received.
	var spent_min:int=events*1600
	for count in levels:
		for i in count:spent_min+=COSTS[i]
	if funds+spent_min*REQUEST_RATE/100>service()*SPONSOR+wins*BASE_GRANT:return false
	# A winter election divides the first and last winters into half terms.
	if total()+events>9*wins:return false
	if (total()+events>0)!=(last_project>0) or (honors>0)!=(total()==12):return false
	if events and levels.max()<3:return false
	if honors and (honors>last_project or quarter(honors)-quarter(323)<11):return false
	if last_project and (wins==0 or last_project<323 or last_project<joined+84 or last_project>=(won_year+1)*112+99 or total()+events>quarter(last_project)-quarter(323)+1):return false
	return true
