extends RefCounted
## The two routes share the same pixel scale. Sky uses frost, wind and
## translucent ice. The descent runs from kiln rock to a sea of fire.
const Pixel = preload("res://scripts/depth_art.gd")

const COATS := [
	[Color("240e24"), Color("651e39"), Color("bd3925"), Color("f56f2f"), Color("ffcd41"), Color("643c56"), Color("fff5b4"), Color("7cfff9")],
	[Color("120e23"), Color("272036"), Color("504258"), Color("88616b"), Color("d17a4e"), Color("f1b76f"), Color("fff8bf"), Color("ff315c")],
	[Color("1d0e28"), Color("40182d"), Color("8f2332"), Color("ee4039"), Color("ff9237"), Color("fac645"), Color("fff5c0"), Color("78ffb5")],
	[Color("220d30"), Color("621442"), Color("ad1444"), Color("e52930"), Color("fa6424"), Color("ffa21d"), Color("ffffbd"), Color("a7f5ff")],
	[Color("150c29"), Color("341634"), Color("72113f"), Color("b31d36"), Color("ff332b"), Color("ef7622"), Color("ffd665"), Color("56ffff")],
	[Color("111932"), Color("1e4154"), Color("347081"), Color("79bbbc"), Color("c6f4e6"), Color("ef9d88"), Color("fffdf5"), Color("ff4545")],
	[Color("151638"), Color("292552"), Color("484164"), Color("735390"), Color("99aacf"), Color("f39d54"), Color("f4ffff"), Color("ffee76")],
	[Color("0d1840"), Color("252756"), Color("324c99"), Color("328ab7"), Color("53dcff"), Color("ffac5f"), Color("ecffff"), Color("fffccb")],
	[Color("141432"), Color("202654"), Color("4550b3"), Color("4479e0"), Color("5ac5ee"), Color("a7fffa"), Color("eeffff"), Color("ff314b")],
	[Color("150e34"), Color("392776"), Color("5143d2"), Color("317fe2"), Color("4ee3ff"), Color("94ffef"), Color("fdffff"), Color("ff355e")],
]

const NEWT := [
	".................0....",
	"................02.0..",
	"......00.......023020.",
	"....00330...0.0233320.",
	"..0024442000300234320.",
	".02034343403200134310.",
	".01001111100100244000.",
	".022077300020123400...",
	".02307702221024320....",
	".01220022223234210....",
	"..012222424432210.....",
	"...0111232322210......",
	"....05521105210.......",
	"...065340.05530.......",
	"..0444110.044210......",
	"..00000...000000......",
]

const BOAR := [
	"........0000000........",
	"..000..022333220..000..",
	"..0510033442443300150..",
	"..0520123331333210250..",
	"...02101121112110120...",
	"....013332131233310....",
	"....001441333144100....",
	".00.021114323411120.00.",
	".060027700111007720060.",
	".060027703343307720060.",
	".056000223454322000650.",
	"..0560044555554400650..",
	"...01560021012006510...",
	"....011002111200110....",
	"....012100000001210....",
	"....013211111112310....",
	"....021100000001120....",
	"....0000.......0000....",
]

const SPIDER := [
	"....0......0......0....",
	"...020.000040000.020...",
	"..0330033324233300330..",
	"..0320034445444300230..",
	"..3200234366634320023..",
	".032023432444234320230.",
	".020223221121122322020.",
	".020112100000001211020.",
	"0.0001002111112001000.0",
	"03000112070207021100030",
	".032200077070770002230.",
	"..0011120701070211100..",
	".020012241101142210020.",
	".3100.01300300310.0013.",
	".210..00300300300..012.",
	".00..02.01.0.10.20..00.",
	".....00.0.....0.00.....",
]

const EAGLE := [
	"0...........0...........0",
	"030.........2.........030",
	"0240.......030.......0420",
	".0340.0....030....0.0430.",
	".02340200.03530.00204320.",
	".00134230024542003243100.",
	"..022534302565203435220..",
	"..012353440333044353210..",
	"...0012522077702252100...",
	"....02235301210353220....",
	"....01112321512321110....",
	"......0010215120100......",
	".........0212120.........",
	"........032121230........",
	".......04301210340.......",
	".......00.02320.00.......",
	"..........02220..........",
	".........0202020.........",
	".........00.0.00.........",
]

const MASK := [
	".00.....00.0.00.....00.",
	".050....0504050....050.",
	".0650..042353240..0560.",
	".066000211252112000660.",
	"..0551043324233401550..",
	"..0052422235322242500..",
	"..0222155653565512220..",
	".054444112414211444450.",
	"..0032110020200112300..",
	".050027771000177720050.",
	"..0420177002007710240..",
	"00354010002320001045300",
	"03100234501010543200130",
	".002061334434433160200.",
	"..0216500010100056120..",
	"..0020506060606050200..",
	"...01555050505055510...",
	"...02100400000400120...",
	"....011233333332110....",
	".....0000111110000.....",
]

const HARE := [
	"...00.......00...",
	"..0630.....0360..",
	"..06520...02560..",
	"..06520...02560..",
	"..06520...02560..",
	"...06420.02460...",
	"....062000260....",
	"...00666466600...",
	"..0644466644460..",
	"..0660064600660..",
	"..0667706077660..",
	"..0467706077640..",
	"...03556665530...",
	"...02346664320...",
	"..0632223222360..",
	"..0644466644460..",
	"..0322211122230..",
	"..0644000004460..",
	"..00000...00000..",
]

const OWL := [
	".0.................0.",
	"042.......0.......240",
	".0430...00300...0340.",
	".0343000334330003430.",
	"..02644444444444620..",
	".0346666664666666430.",
	".0246000066600006420.",
	".0236077006007706320.",
	"..02607700600770620..",
	".0024600065600064200.",
	"030234666616666432030",
	"020133442343244331020",
	"032012466646664210230",
	"014201246363642102410",
	".0320122234322210230.",
	"..01001234343210010..",
	"...0..055202550..0...",
	"......0000.0000......",
]

const STAG := [
	"...00....0...0....00...",
	"..0640..040.040..0460..",
	".004200.020.020.002400.",
	"06023000430.03400032060",
	"03202333400.00433320230",
	".0430003440.0443000340.",
	"..0220.0420.0240.0220..",
	".0000..023000320..0000.",
	".06330.034444430.03360.",
	"..0132132266622312310..",
	"...00132664646623100...",
	".....0127734377210.....",
	"......02770407720......",
	"......02113631120......",
	".......062161260.......",
	".......046212640.......",
	".......016616610.......",
	"......04301110340......",
	"......03210001230......",
	".......0110.0110.......",
]

const WOLF := [
	"..00.............00..",
	"..040....000....040..",
	"..06400004340000460..",
	"..06530033333003560..",
	"..06521224442212560..",
	"..03211346664311230..",
	".0010324664664230100.",
	".0632120644460212360.",
	".0462770106010772640.",
	"..02377101610177320..",
	".0632004433344002360.",
	"..02466664146666420..",
	"...012446626644210...",
	"....0123466643210....",
	"...043011242110340...",
	"..04521101210112540..",
	"..032100.010.001230..",
	".066620..010..026660.",
	".000000...0...000000.",
]

const FOX := [
	"......0....0....0......",
	".....040..060..040.....",
	"..0..0620045400260..0..",
	".030.0542064602450.030.",
	".063003420535024300360.",
	".046210200202002012640.",
	"..0452004404044002540..",
	"0.0234066556556604320.0",
	"640.040643464346040.046",
	"56420406244644260402465",
	"35421046007670064012453",
	"02442006777677760024420",
	"00243106400600460134200",
	"06311104666166640111360",
	".064210246666642012460.",
	"..0443210344430123440..",
	"..0133220136310223310..",
	"....011046424640110....",
	"......01112121110......",
	".......000000000.......",
]

const GEMS := [
	[Color("240f29"), Color("5b1327"), Color("9c1236"), Color("dd2333"), Color("ff4b43"), Color("ff9993"), Color("fff4b5"), Color("ff445b")],
	[Color("291338"), Color("62233e"), Color("b2402f"), Color("ed6227"), Color("fe961b"), Color("fccc53"), Color("fffdc0"), Color("ffc476")],
	[Color("1c1031"), Color("421645"), Color("841d6e"), Color("c62877"), Color("ff4d92"), Color("ff9fd7"), Color("fffadc"), Color("ff7ea2")],
	[Color("2c0e1c"), Color("56213b"), Color("9a375c"), Color("de5128"), Color("ff9230"), Color("ffe12a"), Color("fffff7"), Color("fff182")],
	[Color("120e2c"), Color("321432"), Color("641549"), Color("b00a4f"), Color("ff0b36"), Color("ff6831"), Color("ffff98"), Color("ff3344")],
	[Color("102135"), Color("0f3c48"), Color("106782"), Color("21c6be"), Color("55f6d8"), Color("95fef7"), Color("f7ffff"), Color("4aeccd")],
	[Color("0b1841"), Color("21236a"), Color("3847c3"), Color("497ffc"), Color("58b6ff"), Color("65f1ff"), Color("f6ffff"), Color("4394ff")],
	[Color("22192e"), Color("3b1f6f"), Color("5926c6"), Color("9245ee"), Color("b889ff"), Color("e3b8ff"), Color("ffffff"), Color("b575ff")],
	[Color("101833"), Color("224779"), Color("0577b3"), Color("119ce2"), Color("29eeff"), Color("91fbff"), Color("ffffff"), Color("4feeff")],
	[Color("161346"), Color("453da6"), Color("4e79e1"), Color("40c4ff"), Color("65f6ff"), Color("c7fdff"), Color("ffffff"), Color("90ffff")],
]

const RUBY := [
	"...0000000...",
	"..064555530..",
	".06443334530.",
	".054443334430",
	"0344665332110",
	"0235532222110",
	"0134412233110",
	".011231233210",
	"..0111112210.",
	"..001122100..",
	"...00000000..",
]

const SUNSPEAR := [
	"......00.....",
	"....0650.00..",
	"...06430050..",
	"...05420340..",
	"...05203320..",
	"..0540242000.",
	".06430220440.",
	".05321204320.",
	".05212234220.",
	".04111232100.",
	".0332233110..",
	"..01222110...",
	"...000000....",
]

const ROSE := [
	".........0....",
	"........060...",
	"...00.0650.00.",
	".053045430450.",
	".043044330320.",
	".013032123220.",
	"...0024453200.",
	".053465535340.",
	"05434645435330",
	"01233321322210",
	".001111211100.",
	"..000000000...",
]

const SOLAR := [
	".....000.....",
	"....05630....",
	".00055333000.",
	"0645564235440",
	".06544123220.",
	"..054203320..",
	".00461013200.",
	".04305042020.",
	"0321054601320",
	".00034423000.",
	"....02320....",
	".....000.....",
]

const HEART := [
	"......00......",
	".....0560.....",
	"....065420....",
	"..0054342100..",
	".034620013410.",
	".065205502410.",
	"05210365003120",
	"04300454001330",
	"01423022024210",
	".013541145210.",
	"..0014562100..",
	"....014210....",
	".....0000.....",
]

const DROP := [
	".....00.....",
	"....0650....",
	"....0540....",
	"...064320...",
	"...054320...",
	"..06534320..",
	".0645333320.",
	"066530044210",
	"054201035210",
	"032111232210",
	".0133554210.",
	"..01111110..",
	"...000000...",
]

const DIAMOND := [
	"...0000000...",
	"..065444430..",
	".06325343220.",
	"0654345433220",
	"0466666555430",
	".01442341110.",
	"..023134210..",
	"...0231320...",
	"....02120....",
	".....030.....",
	"......0......",
]

const COIL := [
	"....00000....",
	"..006654300..",
	".06543234430.",
	".05400102340.",
	"0431054301340",
	"0520634320230",
	"0420564210120",
	"0321044100220",
	".04300100320.",
	".02344455410.",
	"..011232210..",
	"....00000....",
]

const FLAKE := [
	"..00..0..00..",
	".06500400560.",
	"..053060350..",
	"...0456540...",
	".00004640000.",
	"0655403045550",
	".00005650000.",
	"...0465540...",
	"..043060340..",
	".05400300540.",
	"..00..0..00..",
]

const CROWN := [
	"......0......",
	".....060.....",
	"..00.0650.00.",
	".065046440460",
	".064056540450",
	".044052320530",
	".043026450430",
	".043042540420",
	".053210342410",
	"..0124565320.",
	"...02234410..",
	"....011110...",
	".....0000....",
]

const SHRINE := [
	"..........0..........",
	".........060.........",
	"........04640........",
	".0.....0456540.....0.",
	".040..032454230..040.",
	".0650043554553400560.",
	".0356453333333546530.",
	"..01234566666543210..",
	"..00511023232011500..",
	"...065546666645560...",
	"..01120010101002110..",
	"...0320...1...0230...",
	"...0450.......0540...",
	"...0540.......0450...",
	"...0230.......0320...",
	"...0430.......0340...",
	"...0320.......0230...",
	"...0330.......0330...",
	"...044200000002440...",
	"..05444556665544450..",
	"..01111222322211110..",
	".0466666666666666640.",
	".0000000000000000000.",
]

const CREATURES := [NEWT,BOAR,SPIDER,EAGLE,MASK,HARE,OWL,STAG,WOLF,FOX]
const CUTS := [RUBY,SUNSPEAR,ROSE,SOLAR,HEART,DROP,DIAMOND,COIL,FLAKE,CROWN]

const LAND := [
	[Color("322633"), Color("493641"), Color("714937"), Color("ac7a48"), Color("d89f58"), Color("c94324"), Color("f69022"), Color("ffee8b")],
	[Color("251d2e"), Color("44303f"), Color("754143"), Color("b95c47"), Color("ed7f49"), Color("e63315"), Color("ff7b1b"), Color("fff08a")],
	[Color("34172d"), Color("542344"), Color("702046"), Color("af2846"), Color("f04947"), Color("f02714"), Color("ff8412"), Color("ffff7b")],
	[Color("2b1428"), Color("551b2f"), Color("8d1d2d"), Color("b92a37"), Color("e64827"), Color("fd310c"), Color("ff9006"), Color("fffc70")],
	[Color("220e26"), Color("47102c"), Color("6b1235"), Color("9f283e"), Color("ef5541"), Color("ff3005"), Color("ffb700"), Color("ffff94")],
	[Color("405c64"), Color("284953"), Color("347374"), Color("509391"), Color("90c9be"), Color("77a7a9"), Color("bddcd2"), Color("eef4dc")],
	[Color("3e6280"), Color("173255"), Color("1c5274"), Color("358492"), Color("82d2cf"), Color("6a9db6"), Color("badde1"), Color("e2ffed")],
	[Color("497ca5"), Color("192e56"), Color("235691"), Color("3c8bbf"), Color("6be1f2"), Color("709bd8"), Color("b1e9fc"), Color("eaf9ff")],
	[Color("6b96c6"), Color("1e3761"), Color("2c5dd4"), Color("4599ec"), Color("78eeff"), Color("8dc3ff"), Color("ceefff"), Color("f6ffff")],
	[Color("86b4dc"), Color("172672"), Color("254ab4"), Color("3d77d9"), Color("57f7ff"), Color("8dc4ff"), Color("d0ffff"), Color("ffffff")],
]


static func _tier(n:int,sky:bool)->int:
	return clampi(floori(n/20.0),0,4)+(5 if sky else 0)

static func beast(c,n:int,sky:bool,box:Rect2,phase:float,flash:bool=false)->void:
	var idx:=_tier(n,sky)
	var pal:Array=COATS[idx]
	var special:=n%20==19
	var flap:=idx==3 or idx==6
	var wave:=sin(phase*(12.0 if flap else 5.0))
	var r:=box.grow_individual(-1,-2,-1,-2)
	if special:
		var radius:=minf(box.size.x,box.size.y)*0.47
		c.draw_circle(box.get_center(),radius,Color(pal[5],0.13+0.07*wave))
		r=r.grow_individual(1,0,1,1)
	if not flap:
		r=r.grow_individual(0,roundf(wave),0,0)
	var blink:=fposmod(phase+idx*0.47,3.5)<0.075
	Pixel._paint(c,r,CREATURES[idx],pal,wave*2.0,flap,blink,flash)
	if special:
		for j in 3:
			var age:=fposmod(phase*1.1+j/3.0,1.0)
			var point:=box.position+box.size*Vector2(0.5+0.41*sin(age*TAU+j),0.86-0.78*age)
			Pixel._gleam(c,point,pal[6],int(age<0.23))

static func vein(c,symbol:String,box:Rect2,phase:float)->void:
	var id:="abcdefghij".find(symbol)
	if id<0 or symbol.length()!=1:return
	var pal:Array=GEMS[id]
	var pulse:=sin(phase*4.0+id)
	var side:=minf(box.size.x,box.size.y)
	c.draw_circle(box.get_center(),side*0.49,Color(pal[7],0.20+0.06*pulse))
	var r:=box.grow_individual(-2,-2,-2,-3)
	var base:=box.position+Vector2(box.size.x*0.18,box.size.y-3.0)
	c.draw_rect(Rect2(base.floor(),Vector2(floorf(box.size.x*0.64),2)),pal[0])
	c.draw_rect(Rect2(base.floor()+Vector2(1,0),Vector2(floorf(box.size.x*0.64)-2,1)),pal[5])
	r.position.y+=roundf(pulse)
	Pixel._paint(c,r,CUTS[id],pal)
	var glint:=box.position+box.size*(Vector2(0.25,0.31) if pulse>0 else Vector2(0.78,0.63))
	Pixel._gleam(c,glint,pal[6],1+int(absf(pulse)>0.89))

static func gate(c,n:int,sky:bool,box:Rect2,phase:float)->void:
	var pal:Array=GEMS[_tier(n,sky)]
	var mid:=box.position+box.size*Vector2(0.5,0.62)
	var glow:=sin(phase*3.2)
	c.draw_circle(box.get_center(),minf(box.size.x,box.size.y)*0.5,Color(pal[7],0.21+0.1*glow))
	c.draw_circle(mid,minf(box.size.x,box.size.y)*0.22,Color(pal[0],0.9))
	Pixel._paint(c,box,SHRINE,pal)
	var jewel:=mid.round()+Vector2(0,roundf(glow))
	for i in range(-2,3):
		var w:=2-absi(i)
		c.draw_rect(Rect2(jewel.x-w,jewel.y+i,w*2+1,1),pal[6 if w<2 else 4])
	for j in 2:
		var age:=fposmod(phase*0.72+j*0.5,1.0)
		Pixel._gleam(c,box.position+box.size*Vector2(0.33+j*0.34,0.8-age*0.36),pal[6],1)

# Compose small, immutable 24 px tile sets on first use. The 99 floors
# of one route need only five sets, each with 16 cliff and 16 path cuts.
static var _tiles:Dictionary={}

static func _path_tile(im:Image,x:int,i:int,k:int)->void:
	var sky:=k>=5
	var tier:=k%5
	var pal:Array=LAND[k]
	var base:Color=pal[0]
	var tint:=base.lerp(pal[1],0.018*(i%4))
	im.fill_rect(Rect2i(x,0,24,24),tint)
	if sky and (i*9)%16<=tier+2:
		# Drifting snow piles settle in shallow hollows on the path.
		var rim:=base.lerp(pal[6],0.34)
		var snow:=base.lerp(pal[7],0.45)
		var y:=6+i%11
		var u:=x+2+i%4
		im.fill_rect(Rect2i(u,y,13,4),rim)
		im.fill_rect(Rect2i(u+2,y-1,9,6),rim)
		im.fill_rect(Rect2i(u+3,y-2,6,5),snow)
		im.fill_rect(Rect2i(u+1,y,10,2),snow)
		im.fill_rect(Rect2i(u+13,y+2,5,2),rim)
		im.fill_rect(Rect2i(u+15,y-1,2,1),snow)
	elif not sky and tier>=1 and i%3==1:
		# Faint radiance on scorched rock, below the intensity of a trap.
		var y:=6+i%10
		var u:=x+3+i%6
		im.fill_rect(Rect2i(u-2,y-1,15,4),tint.lerp(pal[3],0.19))
		im.fill_rect(Rect2i(u,y-3,9,8),tint.lerp(pal[3],0.23))
		im.fill_rect(Rect2i(u+1,y+3,4,1),tint.darkened(0.28))
		im.fill_rect(Rect2i(u+7,y-3,4,1),tint.darkened(0.28))
	# Short ash brush marks and thin striations of wind-scoured ice.
	var light:=base.lerp(pal[6] if sky else pal[2],0.14)
	for p in 8:
		var u:=(p*13+i*7+p*i)%17+1
		var v:=(p*7+i*5+p*i)%21+1
		im.fill_rect(Rect2i(x+u,v,p%4+1,1),light if p%3 else tint.darkened(0.14))
		if p==0:
			im.fill_rect(Rect2i(x+u+1,v+1,4,1),light)
	if i%4==1 and not sky:
		# A forked hairline fracture. Never as bright as an ore sprite.
		for j in range(14):
			var u:=x+5+j
			var v:=5+roundi(0.63*j)+int(j%6<3)
			im.set_pixel(u,v,tint.darkened(0.23))
			var lit:Color=pal[4 if sky else 5]
			im.set_pixel(u,v+1,tint.lerp(lit,0.17+0.095*tier))
			if j>7:im.set_pixel(x+20-j,v,tint.darkened(0.22))
	elif sky and tier>=2 and i%6==0:
		for j in 12:
			im.fill_rect(Rect2i(x+16-j,4+j,4,1),base.lerp(pal[6],0.15))
			im.set_pixel(x+22-j,4+j,base.lerp(pal[6],0.24))
	elif not sky and i%5==0:
		for j in 4:
			var u:=x+2+(i*3+j*5)%20
			var v:=3+(j*7+i)%18
			im.set_pixel(u,v,base.lerp(pal[4],0.48))

static func _ice_tile(im:Image,x:int,i:int,k:int)->void:
	var pal:Array=LAND[k]
	var tier:=k-5
	im.fill_rect(Rect2i(x,24,24,24),pal[1])
	# Side facets, transparent blue icicles and a heavy cornice above.
	for j in 6:
		var r:=(i*7+j*5+i*j)%13
		var sx:=x+j*4
		var foot:=46-r%3
		im.fill_rect(Rect2i(sx,25,4,foot-25),pal[2+r%2])
		im.fill_rect(Rect2i(sx,26,1,foot-26),pal[1])
		im.fill_rect(Rect2i(sx+1,35,1,foot-35),pal[3])
		if r%5<=tier:
			var h:=5+r%6
			im.fill_rect(Rect2i(sx+1,31,3,h),pal[4])
			im.fill_rect(Rect2i(sx+1,31,1,h-2),pal[6])
			im.fill_rect(Rect2i(sx+2,31+h,1,2),pal[4])
		var edge:=31+roundi(2.0*sin(1.8*j+i)+1.3*cos(0.6*i))
		im.fill_rect(Rect2i(sx,24,4,edge-22),pal[5])
		im.fill_rect(Rect2i(sx,24,4,edge-24),pal[6])
		im.fill_rect(Rect2i(sx,24,4,edge-26),pal[7])
		if r%4==2:im.fill_rect(Rect2i(sx,26,3,1),pal[6])
	# Dark fir silhouettes near the tree line. Above it only blue ice remains.
	if (tier<2 and i%4==2) or i==7:
		for a in 2:
			var stem:=x+7+a*11
			var y:=25+a*4
			im.fill_rect(Rect2i(stem-1,y+4,3,11),pal[1])
			for j in 11:
				var w:=floori(j/3.0)+j%3
				im.fill_rect(Rect2i(stem-w,y+j,1+w*2,2),pal[1])
				im.fill_rect(Rect2i(stem-w,y+j,1+w,1),pal[2])
				if j%3==0:im.fill_rect(Rect2i(stem-w,y+j,1+w,1),pal[6])

static func _lava_tile(im:Image,x:int,i:int,k:int)->void:
	var pal:Array=LAND[k]
	var dark:Color=Color("150e20")
	im.fill_rect(Rect2i(x,24,24,24),dark)
	# Columns of basalt meet the edge of the lava river.
	var foot:=46-mini(3,k)
	for j in 4:
		var sx:=x+j*6
		var h:=(i*7+j*3)%5
		im.fill_rect(Rect2i(sx,25,5,foot-25),pal[1])
		im.fill_rect(Rect2i(sx+1,27,1,foot-28),pal[2])
		im.fill_rect(Rect2i(sx,26,6,6+h),pal[2])
		im.fill_rect(Rect2i(sx+1,25,5,5+h),pal[3])
		im.fill_rect(Rect2i(sx+1,25,4,1),pal[4])
		im.fill_rect(Rect2i(sx+1,29+h,5,1),pal[2])
		if k>=2:
			im.fill_rect(Rect2i(sx,foot,6,47-foot),pal[5])
			im.fill_rect(Rect2i(sx,foot+1,6,1+h%2),pal[6])
			im.fill_rect(Rect2i(sx+2,foot+1,2,1),pal[7])
			im.fill_rect(Rect2i(sx+2,foot-1,4,1),pal[3])
	if _spill(i,k):
		# Molten spill, brightest along its moving core.
		var w:=1+mini(i%4,k)
		for j in 23:
			var sx:=x+_stream(i,j)
			var span:=w+int(j>=17)+int(j<4)
			im.fill_rect(Rect2i(sx-span,24+j,span*2+1,1),pal[5])
			im.fill_rect(Rect2i(sx+1-span,24+j,span,1),pal[6])
			if j%6<4:im.set_pixel(sx,24+j,pal[7])
	elif i%3==2:
		# Twin spurs of dark rock jut out over the molten edge.
		for j in 2:
			var h:=9+(i+j*4)%8
			var peak:=x+5+11*j+i%3
			for v in h:
				var w:=1+floori(3.0*v/h)
				im.fill_rect(Rect2i(peak-w,28+v,2*w+1,1),dark)
				im.fill_rect(Rect2i(peak-w+1,28+v,w,1),pal[2])
				im.set_pixel(peak+w,28+v,pal[4])
	else:
		for j in 12:
			var sx:=x+4+(i*7)%13+roundi(sin(j*0.7)*2)
			im.set_pixel(sx,24+j,pal[1])
			im.set_pixel(sx+1,24+j,pal[4] if k>=2 else pal[2])

static func _spill(i:int,k:int)->bool:
	return (i*7)%16<1+2*k

static func _stream(i:int,j:int)->int:
	return 10+i%5+roundi(1.4*sin(j*(0.16+0.03*(i%6))+i)+0.9*sin(j*0.61))

static func _atlas(k:int)->Texture2D:
	if not _tiles.has(k):
		var im:=Image.create(384,48,false,Image.FORMAT_RGBA8)
		for i in 16:
			_path_tile(im,i*24,i,k)
			if k>=5:_ice_tile(im,i*24,i,k)
			else:_lava_tile(im,i*24,i,k)
		_tiles[k]=ImageTexture.create_from_image(im)
	return _tiles[k]

static func terrain(c,n:int,sky:bool,cell:Vector2i,box:Rect2,wall:bool,phase:float)->void:
	var k:=_tier(n,sky)
	var i:=posmod(cell.x*37+cell.y*59+cell.x*cell.y*13+n*7,137)%16
	c.draw_texture_rect_region(_atlas(k),box,Rect2(i*24,24 if wall else 0,24,24))
	var pal:Array=LAND[k]
	var special:=n%20==19
	var at:=box.position
	if wall:
		if not sky and _spill(i,k):
			var j:=int(phase*13+i*3)%22
			var u:=_stream(i,j)
			c.draw_rect(Rect2(at+Vector2(u-1,j),Vector2(2,2)),pal[7])
		elif sky and sin(phase*2.5+i*2)>0.91:
			Pixel._gleam(c,at+Vector2(5+i%14,13+i%5),pal[7],2)
		if special and (i==2 or i==13):
			# A recurring gilded mountain crest marks the five shrine halls.
			var tint:Color=Color("ffdf72") if sky else Color("ffe198")
			var p:=at+Vector2(12,12)
			for j in range(-4,5):
				var span:=4-absi(j)
				c.draw_rect(Rect2(p.x-span-1,p.y+j,3+2*span,1),Color("241537"))
				c.draw_rect(Rect2(p.x-span,p.y+j,1,1),tint)
				c.draw_rect(Rect2(p.x+span,p.y+j,1,1),tint)
			Pixel._gleam(c,p,tint,int(sin(phase*3+i)>0.5))
	elif special and i%5==2:
		Pixel._gleam(c,at+Vector2(3+i,16-i%7),Color(pal[7],0.55),int(sin(phase*4+i)>0.52))

static func weather(c,n:int,sky:bool,phase:float)->void:
	var k:=_tier(n,sky)
	var tier:=k%5
	var special:=n%20==19
	var pal:Array=LAND[k]
	# Leave a 2 px margin so sparks and drifting snow stay inside the viewport.
	var total:=12+9*tier+(20 if special else 0)
	for i in total:
		var speed:float=212.0/30.0*(2+i%6)
		var age:=fposmod(phase*speed+i*71.0,212.0)
		var drift:=sin(phase*TAU/3.0+i)*5.0
		if sky:drift+=phase*(404.0/30.0)*(1+i%2)
		var x:=20+floori(fposmod(i*107.0+drift,404.0))
		var y:=41+floori(age if sky else 211.99-age)
		var alpha:=clampf(minf(age,212.0-age)/24.0,0.0,1.0)*(0.53+0.12*(i%4))
		var glow:=Color(pal[7 if sky else 5+i%3],alpha)
		if special and i%8==1:
			Pixel._gleam(c,Vector2(x,y),glow,1)
		elif sky:
			c.draw_rect(Rect2(x,y,1+i%2,1+int(i%3==0)),glow)
		else:
			c.draw_rect(Rect2(x,y,1,1+i%2),glow)
