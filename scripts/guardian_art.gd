extends RefCounted
const Art = preload("res://scripts/minhwa_art.gd")
const SPIRIT_INDEX := {"cheongryong":12,"baekho":13,"jujak":14,"hyeonmu":15}
const SPIRIT_ROW := {"cheongryong":0,"baekho":1,"jujak":2,"hyeonmu":3}
static func stage_frame(id: String,stage: int,alert := false) -> int:
	if not SPIRIT_ROW.has(id): return -1
	var age := clampi(stage,0,2)
	return int(SPIRIT_ROW[id])*4+ (3 if age==2 and alert else age)

const SPIRIT_GLOW := {
	"cheongryong":Color("#89d9c5"), "baekho":Color("#f7eede"),
	"jujak":Color("#ffba72"), "hyeonmu":Color("#c0ce91")}
const PIXELS := {
"cheongryong":["           a a     ","          aaaa     ","         ccccbc    "," b       cddddd    "," b     bcccdccceee ","bbbbbcccccccccccee "," bbcdddcdddcdddd   ","  bccccccccccdd    ","       cc  cc      "],
"baekho":["            aa aa  ","            aaaaa  "," b         aacaaa  ","baa  aaaaaaaadaaa  ","  aaaaacaaacaaaaee ","   aaacaaaaaacaaaa ","   aaaaaaaaaaaaa   ","     aa    aaa     ","     bb    bbb     "],
"jujak":["             a     ","            aaa    ","            accc   ","  d        acccbe  "," ddd    acaaccccee ","  ddd  acccaacccc  "," aadddaccacdcdcc   ","    aaaaaccccc     ","       d   d       "],
"hyeonmu":["        aaaa       ","      aaaaaaaa     ","     aacccaacaa    ","   aaccaaacccaaa   "," bbaaccaaccaacbbbc ","bbaaaaaacaaaaabdbb ","   accaaaaaaaaebbb ","    aa     aa      ","    bb     bb      "]}
const PALETTES := {
"cheongryong":{"a":"#ffe09b","b":"#2a6e6c","c":"#439f98","d":"#8cddba","e":"#e6e6b0"},
"baekho":{"a":"#fff1df","b":"#909ba0","c":"#52636b","d":"#25383e","e":"#e7b4a3"},
"jujak":{"a":"#b9483a","b":"#512c32","c":"#ec794d","d":"#ffc36a","e":"#ffe2a1"},
"hyeonmu":{"a":"#4d7664","b":"#92b08d","c":"#c0bd8d","d":"#203a36","e":"#b3cba0"}}
static func draw_pet(c: CanvasItem,p: Vector2,id: String,stage: int,phase: float,face := 1,scale_factor := 1.0) -> void:
	if not PIXELS.has(id): return
	# A growing companion stays feet-anchored to the same follow target.
	# The larger silhouette and distinct aura mark each development stage.
	var age := clampi(stage,0,2)
	var height := float([24,33,43][age])*scale_factor
	var width := float([32,44,58][age])*scale_factor
	var bob := sin(phase)*1.2*scale_factor
	if id == "jujak": bob = -2.0*scale_factor+bob
	var ground := p+Vector2(0,bob)
	var shade: Color = SPIRIT_GLOW[id]
	# Layered oval contact shadows look natural on grass, sand and snow.
	for j in range(2):
		var oval := PackedVector2Array()
		for i in range(16):
			var a := TAU*float(i)/16.0
			oval.append(p+Vector2(cos(a)*width*0.32*(1.0-j*0.22),sin(a)*(2.0-j*0.6)*scale_factor+1))
		c.draw_colored_polygon(oval,Color(0.13,0.21,0.16,0.13+j*0.08))
	var bounds := Rect2(ground-Vector2(width*0.5,height),Vector2(width,height))
	if Art.sprite(c,"spirits",stage_frame(id,age,sin(phase*0.55)>0.88),bounds,Color.WHITE,true,face>0) or Art.sprite(c,"animals",int(SPIRIT_INDEX[id]),bounds,Color.WHITE,true,face>0):
		# Young spirits leave a tiny twinkle; mature spirits have softly
		# orbiting gold-edged particles in their own elemental color.
		if age > 0:
			var n := 2 if age == 1 else 4
			for i in range(n):
				var angle := phase*0.72+i*TAU/float(n)
				var at := ground+Vector2(cos(angle)*width*0.44,sin(angle)*height*0.24-height*0.38)
				var alpha := 0.55+sin(angle+phase*0.6)*0.32
				c.draw_circle(at.round(),maxf(1.0,scale_factor)*1.4,Color(shade,alpha*0.38))
				c.draw_rect(Rect2(at.round(),Vector2(1,1)*scale_factor),Color(shade,alpha))
				if age == 2:
					c.draw_rect(Rect2(at.round()+Vector2(0,-scale_factor),Vector2(scale_factor,scale_factor)),Color("#fbe1ab"))
		return
	var s := scale_factor * float([1.0,1.4,1.8][clampi(stage,0,2)])
	var u := maxf(1.0,roundf(1.6*s))
	var rows: Array = PIXELS[id]
	var palette: Dictionary = PALETTES[id]
	var o := p+Vector2(0,roundf(sin(phase)*1.4*s))
	c.draw_rect(Rect2(p-Vector2(8,1)*s,Vector2(16,3)*s),Color("#203c3444"))
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			if not palette.has(row[x]): continue
			var at := o+Vector2((x-9)*face,y-rows.size())*u
			c.draw_rect(Rect2(at.round(),Vector2(u,u)),Color(palette[row[x]]))
	if stage == 2:
		for i in range(4):
			var at := p + Vector2(cos(phase*0.7+i*1.57)*23,sin(phase*0.7+i*1.57)*8-18)*s
			c.draw_rect(Rect2(at.round(),Vector2(2,2)),Color("#ffe5a0"))
