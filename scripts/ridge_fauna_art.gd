extends RefCounted
## All masks face right. Ankles stay on the ground while shoulders rise.
## # outline, d deep, s shade, o fur, l light, h sun, c cream, w eye, r blush.
const COATS={
"goral":["24222b","392e32","5e4940","8e7260","b49c7b","e0c6a0","ffefcd","df9681"],
"marten":["201b25","342532","66402d","ad6029","efa232","ffcd54","fff1b6","ef9683"],
"cat":["301e27","573022","90512b","c7843e","e9ae57","ffd680","fff1cc","f88875"],
"badger":["191929","2e2a3a","524853","7e7678","ab9e90","dbc9af","fff4d6","cc8171"],
"otter":["241927","482734","764133","a85837","c98047","f6b074","ffe4af","fa9c78"],
"monkey":["301922","5d302e","8e4330","be6235","ea984d","ffc371","ffe2a3","f79a7c"]}
const BODY={
"goral":[
".....############....###",
"...##dllhhhhlllss####do#",
"..#dsoooollllooolllddlo#",
".#sloolloooooollllololh#",
"#olllloooosoooolllolohh#",
"#ollloooooosoooolooohhc#",
"#ooloooolosoooooooohhcc#",
"#ooolsosssoossoosoohhcc#",
"#ooolossossossooooohcc#",
"#soooosssossssooooshcc#",
"#ssoossdssoossooosshh#",
".#sossdshhhhlsooossh#",
"..#ssdd######ssooss#",
"..#ssd#......#soos#",
"...###........####"],
"marten":[
"..................####",
"........##########sllh#",
"....####ssolllloollhhh#",
"..##sloloooolooollllhh#",
".#sloooooolllloolllhhc#",
"#sooooooollooolllhhhhc#",
"#ssossooooooolllohhhc#",
"#ssssdssooooooloohhc#",
".#dssdsssoooosssohl#",
"..#ddd##dsssssdds##",
"...###..#########"],
"cat":[
".....##########...#####",
"...##dlsdllllsd###dlhh#",
"..#sllslolddolhdlollllh#",
".#loddlhllslollllooldll#",
"#oldolldsoollolddollhlh#",
"#llodllllodoollsoloohhc#",
"#ollllohdoldolllodohhc#",
"#ooosolllhdolodlollohc#",
"#solldhlldollhslolohc#",
"#solloshlhlhhhloolhc#",
".#soloshhhcccclolhh#",
".#ssoos#######sool#",
"..#oss#.......#sol#",
"...###.........###"],
"badger":[
"......#########",
"....##olhlhloll###",
"...#olhllolhlhlloo##",
"..#ololhlolllolhlool#",
".#sllollooloolsollolh#",
"#soloolsoolosoolsollho#",
"#soolsooolossolosolllh#",
"#soossoosssossolosoolo#",
"#ssossssssssososssoss#",
"#dssdddsdssssdssddds#",
".#dddddssdsddssddddd#",
"..#dddddddddddddddd#",
"...####ddddd###ddd#",
".......#####...###"],
"otter":[
"...........########",
"......#####oollolll##",
"....##ollolloooloollo##",
"..##loolooolloooosoooh#",
".#oooooooooooooosoolhh#",
"#soosooossoooooossohhc#",
"#sssosssssssoosossohhc#",
".#ssssdsssssssdssohhc#",
"..#dddssslhhhhdssohc#",
"...###ssohhhhhdsshh#",
"......#############"],
"monkey":[
"......#######",
"....##lhhhlol##",
"...#llollollhhh#",
"..#loooolooohch#",
".#oloooossolhcc#",
".#looooooosohcc#",
"#ollooooossohcc#",
"#ollloosooshhcc#",
"#sllloososshhhc#",
"#oolllossslhhh#",
"#soolloosshhh#",
"#sssoooosshh#",
".#sssoosss##",
"..########"]}
const HEAD={
"goral":[
".##",
"..##.....##",
"...#d#....#d#",
"....#s#....#s#",
".###.#l#...#s#",
"#oll##sl#####",
".#srl#dshholh#",
"..#sssololoooh#",
"...#dsoooolhll#",
"....#ssoolw#llh#",
"....#soool##olhh##",
"....#soossssoohc###",
"....#ooohhhoohhc##",
"....#oohccchhhhc#",
"....#ohhccc#####",
"....#ohhcc#",
".....#hcc#",
"......#c#",
".......#"],
"marten":[
"....###...##",
"...#hll###sh#",
"...#rdddsdd#",
"...#ddsdsssd#",
"..#dssssshls#",
"..#ssdddw#dss##",
".#osdddd##dshh##",
".#lodssdsdccc##",
".#lhoohhccc###",
".#lhhhcc###",
"..#lhhh#",
"...####"],
"cat":[
"..##........##",
"..#l##....##l#",
"..#hrr####orr#",
"..#hroslldlo#",
"..#soslhldloh#",
".#lshdllldhld#",
".#olllhlhhllh#",
"#slsohdw#lhdll#",
".#shohd##hllhc##",
"#llshllhllchcr#",
".#shoohccc#cc#cc",
"..#hhccclccc#",
"...#hcccc###",
"....#####"],
"badger":[
"...####...##",
"..#hcch###ch#",
"..#dddllhhl#",
"..#ddsohchll#",
".#dssshhcchso#",
".#sohdddhcchdd#",
".#ohhcdww#cchds#",
".#ohccdd##dcchdd##",
"..#ohhccddddchhc###",
"..#sohhchhdcccch##",
"...#sohhhccccc##",
"....####hhc###",
"........###"],
"otter":[
"....#######",
"..##ohlllhl##",
".#oodooooollo#",
".#lsdsooollol#",
".#sssooolhholo#",
".#oooooow#ohhc##",
".#soooos##oc####",
"#ssohhhohhccl#cc#",
".#shhhccclc#cch#cc",
"..#hhcccccccc##",
"...#hccccch##",
"....#######"],
"monkey":[
"......#..##",
"......####l##",
"....##llohloo##",
"...#lllololoolh#",
"..#looooohhhhhl#",
"..#ooohhcrrrrhc#",
".###sohcrrhhhrh#",
"#hll#ohrrrw#hrw#",
"#hrrohhrlr##lr##",
"#lrrsohrrlhrrrh#",
".###soohlhr#r#rh#",
"...#ssoohrrlhlhh#",
"....#ooolhrrr##h#",
".....#slhhhrrhh#",
"......##lhhhh##",
"........#####"]}
# body origin, head origin, shin height, stride speed
const RIG={
"goral":[-13,-21,0,-32,9,9.2],
"marten":[-11,-14,5,-20,6,13.5],
"cat":[-11,-19,3,-26,8,10.3],
"badger":[-12,-16,3,-17,5,10.2],
"otter":[-12,-13,3,-16,5,12.3],
"monkey":[-8,-19,-4,-32,7,10.7]}
# Tail centreline runs from rump to tip. Radius includes dark edge.
const TAILS={
"goral":[[-11,-16,2],[-14,-17,2],[-16,-18,1],[-17,-19,0]],
"marten":[[-9,-9,3],[-13,-10,3],[-16,-12,3],[-19,-14,3],[-22,-15,3],[-25,-15,2],[-27,-14,1]],
"cat":[[-9,-13,2],[-12,-14,2],[-15,-13,2],[-17,-10,2],[-20,-9,2],[-23,-10,2],[-25,-12,2],[-26,-15,2],[-25,-17,1]],
"badger":[[-9,-9,2],[-12,-8,2],[-15,-7,2],[-17,-6,1]],
"otter":[[-9,-7,3],[-13,-6,3],[-16,-5,3],[-19,-4,2],[-22,-4,2],[-24,-5,1],[-26,-6,1],[-28,-7,0]],
"monkey":[[-5,-9,2],[-8,-8,2],[-11,-7,2],[-14,-8,2],[-16,-11,2],[-16,-14,2],[-14,-17,2],[-11,-17,2],[-10,-15,1]]}

var canvas:CanvasItem
var ink:Dictionary
var base:Vector2
var unit:float
var mirror:bool
func dot(x:int,y:int,w:int,h:int,k:String)->void:
	canvas.draw_rect(Rect2(base+Vector2(-x-w if mirror else x,y)*unit,Vector2(w,h)*unit),ink[k])

func stamp(mask:Array,x:int,y:int)->void:
	for line:String in mask:
		var i:=0
		while i<line.length():
			var j:=i+1
			while j<line.length() and line[i]==line[j]:j+=1
			if line[i]!=".":dot(x+i,y,j-i,1,line[i])
			i=j
		y+=1

func tail(id:String,dy:int,wave:float)->void:
	var parts:Array=TAILS[id]
	for layer in 2:
		for i in parts.size():
			var seg:Array=parts[i]
			var r:int=seg[2]-layer
			if r<0:continue
			var x:int=seg[0]
			var y:int=seg[1]+dy+roundi(wave*i/(parts.size()-1))
			var k:="#"
			if layer:
				k="s"
				if id=="cat":k="l" if i%2==1 else "d"
				if id=="marten":k="s" if i<2 else "d"
				if id=="monkey":k="o"
				if id=="badger":k="l"
			if r>=2:
				dot(x-r+1,y-r,r*2-1,r*2+1,k)
				dot(x-r,y-r+1,r*2+1,r*2-1,k)
			else:dot(x-r,y-r,r*2+1,r*2+1,k)
			if layer and r>=1:dot(x-r+1,y-r,r,1,"s" if k=="d" else "l")

func limb(x:int,h:int,front:bool,phase:float,moving:bool,dy:int,fur:String,id:String)->void:
	var swing:=roundi(cos(phase)*2.5) if moving else 0
	var up:=roundi(maxf(0,sin(phase))*2.5) if moving else 0
	var knee:=x+roundi(swing*.5)+(0 if front or not moving else -1)
	var ankle:=x+swing
	var height:=h-dy
	var bend:=-ceili(height*.5)-up
	var pad:="d" if id in ["badger","marten","goral","monkey"] else ("h" if id=="cat" else "s")
	var near:=fur!="d"
	# Angle the shin to the planted foot and carry the colour of each haunch
	# onto the front-facing leg so the step remains connected at full reach.
	for layer in 2:
		for y in range(-height-1,bend+1):
			var step:=inverse_lerp(float(-height-1),float(bend),float(y))
			var xx:=roundi(lerpf(x,knee,step))
			var r:=2-layer
			dot(xx-r,y,2*r+1,1,"#" if not layer else fur)
			if layer and near and y<bend-1:dot(xx+1,y,1,1,"l")
		for y in range(bend,-up):
			var xx:=roundi(lerpf(knee,ankle,inverse_lerp(float(bend),float(-up),float(y))))
			var w:=2-layer
			dot(xx-w,y,2*w,1,"#" if not layer else ("s" if near else fur))
		dot(ankle-2+layer,-up-3+layer,5-2*layer,3-2*layer,"#" if not layer else pad)
		if layer and near:
			dot(x-1,-height-2,3,2,fur)
			dot(x+1,-height-2,1,2,"l")
			if id in ["cat","otter"]:dot(ankle+1,-up-2,1,1,"c")

func render(id:String,t:float,moving:bool)->void:
	var rig:Array=RIG[id]
	var phase:float=t*rig[5]
	var dy:=-roundi(absf(sin(phase))*1.8) if moving else 0
	var nod:=roundi(cos(t*2.8)) if not moving else roundi(cos(phase))
	var x:int=rig[0]+4
	var front:int=5 if id!="monkey" else 2
	var h:int=rig[4]
	if id=="monkey":front=3
	if id=="cat":front=7
	if id=="goral":front=6
	dot(-13,-1,26,2,"_")
	dot(-10,-2,21,4,"_")
	tail(id,dy,sin(t*3.4)*1.9+sin(phase)*float(moving))
	limb(x+4,h,false,phase,moving,dy,"d",id)
	limb(front-3,h,true,phase+PI,moving,dy,"d",id)
	stamp(BODY[id],rig[0],rig[1]+dy)
	limb(x,h,false,phase+PI,moving,dy,"o",id)
	limb(front,h,true,phase,moving,dy,"o" if id!="badger" else "d",id)
	if id=="monkey":
		dot(-1,-17+dy,9,2,"a")
		var lift:=roundi(sin(t*3.5))
		stamp([".ddd","dood","dold..##","dolod#rh#","dsolodlr#",".dsoold#","..dddd#"],0,-15+dy+lift)
		dot(4,-16+dy,3,3,"a")
		dot(5,-16+dy,1,2,"w")
		for i in 2:
			var xx:=15-i*30
			var yy:=-20+roundi(sin(t*3.1+i)*5)
			dot(xx-1,yy,3,1,"a")
			dot(xx,yy-2,1,5,"a")
			dot(xx,yy,1,1,"w")
	stamp(HEAD[id],rig[2],rig[3]+dy+nod)
	if id=="goral":
		stamp(["ohhhc","ohhcc","ohhc#","ohc#","oc#"],4,-19+dy+nod)
		dot(4,-16+dy,3,2,"h")
		dot(6,-14+dy,1,1,"c")

static func paint(c:CanvasItem,id:String,p:Vector2,t:float,left:bool,moving:bool,scale:float=1.0)->void:
	if not RIG.has(id):return
	var brush:=new()
	brush.canvas=c
	brush.base=p.round()
	brush.mirror=left
	brush.unit=scale
	brush.ink={"_":Color("12281d47"),"w":Color.WHITE,"a":Color("ffdf42")}
	for i in 8:brush.ink["#dsolhcr"[i]]=Color(COATS[id][i])
	if fposmod(t,3.7)<.10:brush.ink.w=brush.ink["#"]
	brush.render(id,t,moving)
