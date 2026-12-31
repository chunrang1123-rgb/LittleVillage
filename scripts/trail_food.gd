extends RefCounted
const BASIC:=["wild_chive","water_dropwort","chestnut_cap","pinecone"]
const RARE:=["mountain_garlic","deodeok","matsutake","pine_nuts"]
const ITEMS:={
	"wild_chive":["달래",95],"water_dropwort":["돌미나리",130],
	"chestnut_cap":["밤버섯",160],"pinecone":["솔방울",85],
	"mountain_garlic":["산마늘",345],"deodeok":["더덕",390],
	"matsutake":["송이",540],"pine_nuts":["잣",330],
	"old_ginseng":["백년산삼",1800],"old_knotweed":["백년하수오",1600],"snow_ginseng":["만년설삼",3200],
	"shadow_core":["어둑시니의 혼불",1100],"dragon_core":["이무기 내단",1550],"tiger_core":["산군의 내단",2050]
}
static func frame(id:String)->int:
	return ITEMS.keys().find(id)
