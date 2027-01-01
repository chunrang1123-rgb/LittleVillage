extends RefCounted
## Empty nacre shell, a non-living find recovered on a successful dive.
const COLORS:=[Color("203d55"),Color("28667e"),Color("459eb1"),Color("8be0d6"),Color("f8ffeb"),Color("efa88d")]
const SHELL:=[
	".....00000.....",
	"...004434400...",
	"..04334343340..",
	".0432343432340.",
	"043332343233340",
	"033232333232330",
	"023323232323320",
	"022322232223220",
	".0123212123210.",
	"..01221112210..",
	"...011555110...",
	"...015454510...",
	"....0055500....",
	"......000......"
]
static func icon(canvas:CanvasItem,b:Rect2)->void:
	var side:=minf(b.size.x,b.size.y)/16.0
	var start:=b.get_center()-Vector2(7.5,7.0)*side
	for y in SHELL.size():
		for x in SHELL[y].length():
			var v:String=SHELL[y][x]
			if v==".":continue
			var tl:Vector2=(start+Vector2(x,y)*side).round()
			var br:Vector2=(start+Vector2(x+1,y+1)*side).round()
			canvas.draw_rect(Rect2(tl,br-tl),COLORS[int(v)])
