extends RefCounted
## Each stratum has its own silhouette and mineral cut. The symbols 0–7
## mean ink, shade, body, light, glint, trim, white and a living eye.
const PALETTES := [
	[Color("#281724"), Color("#592626"), Color("#9e4131"), Color("#db7634"), Color("#ffca54"), Color("#654646"), Color("#fff4ac"), Color("#98ffed")],
	[Color("#111629"), Color("#272553"), Color("#4356a8"), Color("#499edd"), Color("#95f6ff"), Color("#c6a2fd"), Color("#fffbed"), Color("#ffd259")],
	[Color("#101f2b"), Color("#165044"), Color("#278763"), Color("#75c262"), Color("#bce975"), Color("#f6bc4f"), Color("#fff7b8"), Color("#ff785b")],
	[Color("#291934"), Color("#493278"), Color("#724ba9"), Color("#ba77f3"), Color("#e39ff6"), Color("#84ecf2"), Color("#fff6de"), Color("#ffd268")],
	[Color("#251825"), Color("#5d222e"), Color("#bb3928"), Color("#f7732e"), Color("#ffbd43"), Color("#894354"), Color("#ffffbb"), Color("#8ffffe")],
	[Color("#091524"), Color("#1e2951"), Color("#39496f"), Color("#228ba8"), Color("#66e9e4"), Color("#9766d8"), Color("#f1ffff"), Color("#ffa753")],
	[Color("#141b2c"), Color("#263659"), Color("#566e92"), Color("#98c1e0"), Color("#deeafd"), Color("#7498ba"), Color("#ffffff"), Color("#eafaff")],
	[Color("#371c29"), Color("#803624"), Color("#bb5b1c"), Color("#ee9529"), Color("#fdd844"), Color("#ffb325"), Color("#fff7a2"), Color("#fff1b5")],
	[Color("#0d2131"), Color("#113c40"), Color("#116b5c"), Color("#16b484"), Color("#7deaa9"), Color("#3ad7ab"), Color("#eeffda"), Color("#bffff7")],
	[Color("#130d29"), Color("#231e45"), Color("#373567"), Color("#6859a8"), Color("#b593ff"), Color("#64c7dc"), Color("#d4faff"), Color("#97f8ff")],
	[Color("#10222d"), Color("#23323d"), Color("#51616a"), Color("#879184"), Color("#e6c695"), Color("#217879"), Color("#9fffff"), Color("#4eeec5")],
	[Color("#321e22"), Color("#65402c"), Color("#84533c"), Color("#a86b43"), Color("#d39765"), Color("#da9155"), Color("#f4c87c"), Color("#f2b460")],
	[Color("#141f3f"), Color("#20355f"), Color("#2c4b7a"), Color("#366890"), Color("#629fc0"), Color("#44a9b8"), Color("#92e7f5"), Color("#a6f2ff")],
	[Color("#0c292a"), Color("#1a493c"), Color("#2e6049"), Color("#4f8964"), Color("#8cae77"), Color("#59a772"), Color("#96c879"), Color("#73cbbb")],
	[Color("#291e42"), Color("#3d305e"), Color("#563a79"), Color("#8259ad"), Color("#b28ed5"), Color("#bd7eb6"), Color("#e2caff"), Color("#e6affb")],
	[Color("#3a1b2d"), Color("#612630"), Color("#95402d"), Color("#ab472a"), Color("#e76529"), Color("#ff8e1c"), Color("#ffd87b"), Color("#ffb237")],
	[Color("#0d1528"), Color("#162432"), Color("#163446"), Color("#1e5364"), Color("#258384"), Color("#32a598"), Color("#89e6eb"), Color("#64ccf0")],
]

const STAG := [
	"........00.00........",
	".......030.030.......",
	".......0230320.......",
	"........02220........",
	".........040.........",
	"........04440........",
	"..00..003444300..00..",
	".020.03443333320.020.",
	".0130034320234300310.",
	".012023320123320210..",
	"....00233201233200...",
	"..002132220122221200.",
	"..021022110001120120.",
	"..010.003222300.010..",
	".0010040771770400100.",
	".020..007717700..020.",
	"..00..031000130..00..",
	"..0100.0340430.0010..",
	".......00...00.......",
]

const BAT := [
	"........00...00........",
	".......0250.0520.......",
	"...00...05500550...00..",
	".0240..020332020..0420.",
	".032200032243220002230.",
	".034232010222010232430.",
	".0233420201001020243320",
	"01233401077077010433210",
	"01233401022022010433210",
	".0122321016666101232210",
	".011212200616001221110.",
	".010022101141101220010.",
	".00..0100143410010..00.",
	".....00..02120..00.....",
	".........020020........",
	".........00.00.........",
]

const TOAD := [
	"....0000.....0000....",
	"...034430...034430...",
	"...036770303077630...",
	"...0370704444070730..",
	"..00255502220555200..",
	"...034323333323430...",
	"...032224444422230...",
	"..00022100000122000..",
	"034402115555511204430",
	".03032016555561023030",
	"023020565655565020320",
	".02320115555551102320",
	".0121012111112101210.",
	"001130230001302031100",
	"023432430...034234320",
	"00.00.00.....00.00.00",
]

const MOTH := [
	".......00.00.......",
	"......030.030......",
	".......01010.......",
	"00000...020...00000",
	"0433400.030.0043340",
	"0344533024203354430",
	"0235542022202455320",
	"0234321011101234320",
	"0122210270720122210",
	".001111022220111100",
	".002322005001223200",
	".03554320502345530.",
	".03505410301450530.",
	".02354310301345320.",
	".01232101210123210.",
	"...0121010101210...",
	"...030..000..030...",
	"...020.......020...",
	"....00.......00....",
]

const CRAB := [
	"..00...............00..",
	".040.0...........0.040.",
	"034030...........030430",
	".023430.00...00.034320.",
	".012320073000370023210.",
	".001102074440470201100.",
	".002200034333430002200.",
	"..01011334344343311010.",
	"..00001243033034210000.",
	"..0210322300032230120..",
	"..0000232004002320000..",
	"...02101210401210120...",
	"..0100211114111120010..",
	"..00.0100222220010.00..",
	"....00.010...010.00....",
	"..01...00.....00...10..",
]

const SERPENT := [
	"......00...00.......",
	"...030.00300.030....",
	"...0330224220330....",
	"...0202346623020....",
	"...0021140411200....",
	"...0250102010520....",
	"...0277011177020....",
	"....011270007210....",
	"....01060006010.....",
	"..0014441000144100..",
	".023321001232014320.",
	".034201012442102430.",
	".033010104004010130.",
	"0200100202002001020.",
	"01022201145110143010",
	"01233323511523223310",
	"00122333344333322100",
	"..000111222111000...",
	".....000000000......",
]

const SILVER := [
	"......00........",
	"....0460.00.....",
	"...04640.0460...",
	"....035402460...",
	"..00463230340...",
	".04534312220000.",
	".04332213444460.",
	".03221204665530.",
	"002211165522230.",
	"026620342212110.",
	"046430221133440.",
	"035221111343320.",
	"011111552221110.",
	"..000000000000..",
]

const GOLD := [
	".......00000....",
	".....0644400....",
	"....064445530...",
	"....044552220...",
	"..00043233000...",
	".0644033064430..",
	"064445046444430.",
	"035532044553320.",
	"0023322023322220",
	"0464000320001210",
	"044443025544310.",
	"035322122533210.",
	".01111111111110.",
	"..000000000000..",
]

const JADE := [
	"......000......",
	".....04630.....",
	"....0465430....",
	"....04644320...",
	"....034435320..",
	"..00034453220..",
	".04503055322000",
	"045202353210560",
	"032202223210530",
	"022201222210320",
	"012104452211210",
	"001026543220100",
	"..010452222100.",
	"..00111111100..",
	"...0000000000..",
]

const OBSIDIAN := [
	".......00......",
	"......060......",
	".....06420.....",
	".....043220....",
	".....0321310...",
	"...000301240...",
	"..040030012400.",
	".06203001210360",
	"042032011102540",
	"032042111000320",
	"021106420210230",
	"011121340541120",
	"001131024510300",
	"..003112111300.",
	"....00000000...",
]

const PORTAL := [
	".....0000000.....",
	"..0004444444000..",
	".003332333233300.",
	"00332202220223300",
	"03222017771022230",
	"03220176667102230",
	"03210771117701230",
	"03210711111701230",
	"03210711011701230",
	"03210511011501230",
	"04410711011701440",
	"03310710001701330",
	"02210510001501220",
	"03210710001701230",
	"03210555555501230",
	"03210777777701230",
	"03310333433301330",
	"02210444444401220",
	"00003322222330000",
	"00222211111222200",
]

const FOSSIL := [
	"....1111111....",
	"...123444321...",
	"..13422112431..",
	".1421111112431.",
	".14212344321241",
	".13124111242131",
	".13141133141241",
	".13141243141331",
	".12142111341310",
	".03114444411310",
	"..131111111310.",
	"...1333333310..",
	"....01111110...",
]

const ICICLE := [
	"211222122112232131",
	"112223222133232221",
	".12303132113321210",
	".1340204310242012.",
	".1340.13201240.110",
	".1240.030.0240.00.",
	".1230.02..0240....",
	".0210.0...0130....",
	"..02......0240....",
	"..04......0130....",
	".........0210.....",
	"..........04......",
]

const LICHEN := [
	".122.211..2211.2..",
	"124313312342211310",
	"142122211142143120",
	"012341210021222410",
	".022231.011231210.",
	"..03111.02111420..",
	"..021.12020..110..",
	".023..1410..132...",
	".010..011..0210...",
	"0210...10..010....",
	"0320..120.02310...",
	".00..0140..010....",
	"......00....00....",
]

const AMETHYST := [
	".......03......",
	"......0430.....",
	".....043310....",
	".....032210....",
	".00..032210.00.",
	"0430.0322100430",
	"043210322104310",
	"032210322103210",
	"012210321013210",
	"011210121012110",
	".0121011101110.",
	"..01101110110..",
	"...11111111....",
]

const FISSURE := [
	"...01.......010..",
	"..01210....02510.",
	".012510..012510..",
	"..016211115521...",
	"...0125555610....",
	"...0126565210....",
	"..015521012510...",
	"..01510...015210.",
	".01210.....01510.",
	".01510......010..",
	".0125210....00...",
	"..0012510........",
	"....01250........",
	".....0110........",
]

const GEODE := [
	"......1111......",
	"....11233211....",
	"...1244453341...",
	"..145210112341..",
	".14531000001310.",
	".12510510001441.",
	".04300040100231.",
	".04510000550140.",
	".04430154300240.",
	".12342103202410.",
	".01234213354210.",
	"..012343444210..",
	"...0011221100...",
]

const BEASTS := [STAG,BAT,TOAD,MOTH,CRAB,SERPENT]
const STONES := {"B":SILVER,"H":GOLD,"J":JADE,"X":OBSIDIAN}
const TONES := {"B":6,"H":7,"J":8,"X":9}
const WALLS := [FOSSIL,ICICLE,LICHEN,AMETHYST,FISSURE,GEODE]

# Merge runs inside each row. Integer endpoints keep hard edges at both
# inventory and map sizes, even while the camera is scrolling.
static func _paint(c,r:Rect2,rows:Array,pal:Array,motion:float=0.,flap:bool=false,blink:bool=false,flash:bool=false)->void:
	var n:int=rows.size()
	var w:int=rows[0].length()
	var dx:=r.size.x/w
	var dy:=r.size.y/n
	var x0:=roundi(r.position.x)
	for y in n:
		var row:String=rows[y]
		var sy:=roundi(r.position.y+y*dy)
		var h:=roundi(r.position.y+(y+1)*dy)-sy
		var x:=0
		while x<w:
			var a:=x
			var symbol:=row.unicode_at(x)
			x+=1
			while x<w and row.unicode_at(x)==symbol:x+=1
			if symbol==46: continue
			var kind:int=symbol-48
			var tint:Color=pal[1 if blink and kind==7 else kind]
			if flash and kind>0:tint=tint.lerp(Color("#fff6db"),.73)
			var shift:=0
			if flap:
				var wing:=absf(float(a+x-w)/float(w))
				shift=roundi(motion*wing*wing)
			var left:=roundi(dx*a)
			var span:=roundi(dx*x)-left
			if span>0 and h>0:c.draw_rect(Rect2(x0+left,sy+shift,span,h),tint)

static func _gleam(c,p:Vector2,tint:Color,h:int)->void:
	var spot:=p.floor()
	c.draw_rect(Rect2(spot-Vector2(h,0),Vector2(h*2+1,1)),tint)
	if h>0:c.draw_rect(Rect2(spot-Vector2(0,h),Vector2(1,h*2+1)),tint)

static func vein(c,sym:String,rect:Rect2,phase:float)->void:
	if not STONES.has(sym):return
	var pal:Array=PALETTES[TONES[sym]]
	var t:=phase*3.8+rect.position.x*.2+rect.position.y*.14
	var center:=rect.get_center()
	c.draw_circle(center,minf(rect.size.x,rect.size.y)*.47,Color(pal[4],.085+.035*sin(t)))
	var r:=rect.grow_individual(-1,-2,-1,-1)
	_paint(c,r,STONES[sym],pal)
	var pulse:=sin(t)
	if pulse>.25:
		_gleam(c,rect.position+rect.size*Vector2(.27,.41),pal[6],2 if pulse>.83 else 1)
	elif pulse<-.5:
		_gleam(c,rect.position+rect.size*Vector2(.72,.73),pal[6],1)

static func beast(c,idx:int,rect:Rect2,phase:float,flash:bool)->void:
	if idx<0 or idx>=BEASTS.size():return
	var pal:Array=PALETTES[idx]
	var flap:=idx==1 or idx==3
	var t:=phase*(13. if flap else 6.)+idx
	var wave:=sin(t)
	var h:=2 if flap else 1
	var r:=rect.grow_individual(-1,-h,-1,-h)
	if not flap:
		if idx==5:
			r.position.x+=roundf(wave)
		elif idx==0 or idx==4:
			r.position.y+=roundf(wave)
		else:
			r=r.grow_individual(roundf(wave),-roundf(wave),roundf(wave),0)
	var blink:=fposmod(phase+idx*.51,3.8)<.073 and phase>0.
	_paint(c,r,BEASTS[idx],pal,2.*wave,flap,blink,flash)
	if idx==0 or idx==2 or idx==5:
		var shine:=.30 if idx==0 else (.38 if idx==2 else .2)
		_gleam(c,r.position+r.size*Vector2(.5,shine),pal[6],int(wave>.64))
	elif idx==4:
		for j in 2:
			var age:=fposmod(phase*1.9+j*.61,1.)
			var spark:=rect.position+rect.size*Vector2(.37+j*.25+.045*sin(age*TAU),.32-.26*age)
			_gleam(c,spark,pal[4 if age<.67 else 3],0)

static func gate(c,rect:Rect2,phase:float)->void:
	var pal:Array=PALETTES[10]
	var glow:=.5+.5*sin(phase*3.5)
	c.draw_circle(rect.get_center(),minf(rect.size.x,rect.size.y)*.49,Color(pal[7],glow*.22))
	_paint(c,rect.grow(-1),PORTAL,pal)
	var mid:=rect.get_center().floor()+Vector2(0,roundf(sin(phase*4.)))
	# A turquoise diamond beckons into the natural gallery.
	var light:Color=pal[6]
	c.draw_rect(Rect2(mid-Vector2(0,3),Vector2(1,6)),light)
	c.draw_rect(Rect2(mid-Vector2(1,2),Vector2(3,4)),light)
	c.draw_rect(Rect2(mid-Vector2(2,1),Vector2(5,2)),light)
	c.draw_rect(Rect2(mid-Vector2(0,1),Vector2(1,2)),pal[5])
	for j in 2:
		var t:=fposmod(phase*.7+j*.5,1.)
		_gleam(c,rect.position+rect.size*Vector2(.32+j*.36,.83-t*.46),pal[7],int(t<.12))

static func formation(c,idx:int,rect:Rect2,phase:float)->void:
	if idx<0 or idx>=WALLS.size():return
	var pal:Array=PALETTES[11+idx]
	var t:=phase+rect.position.x*.61+rect.position.y*.17
	var r:=rect.grow(-2.)
	if idx==1 or idx==2:r=r.grow_individual(1,2,1,-3)
	_paint(c,r,WALLS[idx],pal)
	if idx==1:
		var drip:=fposmod(t,1.8)
		if drip<.58:
			_gleam(c,r.position+Vector2(r.size.x*.595,r.size.y+drip*drip*11),pal[7],0)
	elif idx==4 or idx==5:
		c.draw_circle(r.get_center(),minf(r.size.x,r.size.y)*.4,Color(pal[5],.07+.06*sin(t*4.)))
	elif idx==3 and sin(t*3.2)>.62:
		_gleam(c,r.position+r.size*Vector2(.52,.18),pal[6],1)
