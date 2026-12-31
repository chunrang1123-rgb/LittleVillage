extends RefCounted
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
