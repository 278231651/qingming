extends Node2D
## 青冥问道 —— 状态 / 数值 / 战斗 / 存档

signal changed
signal broke_through(realm_index: int, realm_name: String)
signal offline_gain(amount: float, seconds: float)
signal rebirthed(gain: float)
signal event_ready(ev: Dictionary)
signal enemy_killed(floor_num: int, stones: float)
signal item_dropped(item: Dictionary)
signal hit_dealt(amount: float, crit: bool, emul: float)
signal boss_event(kind: String)
signal chapter_cleared(index: int, name: String)
signal achievement_unlocked(name: String, desc: String, reward: String)
signal burst_spawned
signal burst_activated

const SAVE_PATH := "user://qingming_save.json"
const REALM_POW := 2.2
const OFFLINE_CAP := 8.0 * 3600.0
const OFFLINE_RATE := 0.5

const REALMS := [
	{"name": "炼气", "title": "炼气期", "sub": "引气入体 · 洗髓伐骨"},
	{"name": "筑基", "title": "筑基期", "sub": "筑就道基 · 稳固灵台"},
	{"name": "金丹", "title": "金丹期", "sub": "结丹如芥 · 抱元守一"},
	{"name": "元婴", "title": "元婴期", "sub": "元婴出窍 · 神游千里"},
	{"name": "化神", "title": "化神期", "sub": "炼神返虚 · 心念通玄"},
	{"name": "炼虚", "title": "炼虚境", "sub": "炼虚合道 · 身与道合"},
	{"name": "合体", "title": "合体境", "sub": "法身一体 · 万象归元"},
	{"name": "大乘", "title": "大乘境", "sub": "大乘之境 · 举手为法"},
	{"name": "渡劫", "title": "渡劫期", "sub": "引动天雷 · 九死一生"},
	{"name": "飞升", "title": "飞升", "sub": "羽化登仙 · 云海无涯"},
]

const SUB_MAX := 10
const SUB_BASE := 40.0
const SUB_GROWTH := 1.20
const SUB_OUT := 1.05
const STAGE_OUT := 1.35
const STAGE_QI_MULT := 2.5
const STAGE_STONE_BASE := 60.0
const REBIRTH_NEED := 1.75

const TONGTIAN := [
	{"stage": 1, "boss": "守路 · 石将", "art": "镇岳印", "kind": "qi", "value": 0.12},
	{"stage": 2, "boss": "断桥 · 阴吏", "art": "渡厄铃", "kind": "stone", "value": 0.15},
	{"stage": 3, "boss": "血河 · 渡者", "art": "血河舟", "kind": "atk", "value": 0.15},
	{"stage": 4, "boss": "无相 · 剑傀", "art": "无相剑匣", "kind": "qi", "value": 0.18},
	{"stage": 5, "boss": "雷池 · 天罚", "art": "引雷幡", "kind": "atk", "value": 0.20},
	{"stage": 6, "boss": "忘川 · 孟婆", "art": "忘川灯", "kind": "stone", "value": 0.25},
	{"stage": 7, "boss": "星陨 · 古神", "art": "星陨盘", "kind": "qi", "value": 0.25},
	{"stage": 8, "boss": "太虚 · 道影", "art": "太虚镜", "kind": "atk", "value": 0.28},
	{"stage": 9, "boss": "天门 · 守关者", "art": "天门钥", "kind": "qi", "value": 0.30},
	{"stage": 10, "boss": "上界 · 仙尊", "art": "仙尊骨", "kind": "atk", "value": 0.40},
]

const MANOR := [
	{"id": "court", "name": "仙庭", "desc": "仙庭加持，灵气 +50%/层"},
	{"id": "guard", "name": "仙兵", "desc": "仙兵助战，战力 +50%/层"},
	{"id": "vault", "name": "仙库", "desc": "仙库充盈，灵石 +50%/层"},
]

const UPGRADES := [
	{"id": "tuna", "name": "吐纳诀", "desc": "调息吐纳，每秒引气 +1", "cost": 30.0, "growth": 1.22,
		"kind": "base", "value": 1.0, "unlock": 0},
	{"id": "array", "name": "聚灵阵", "desc": "刻阵聚灵，产气 +20%", "cost": 400.0, "growth": 1.42,
		"kind": "pct", "value": 0.20, "unlock": 0},
	{"id": "pill", "name": "培元丹", "desc": "丹药淬体，产气 +35%", "cost": 6000.0, "growth": 1.70,
		"kind": "pct", "value": 0.35, "unlock": 0},
	{"id": "vein", "name": "地脉", "desc": "引地脉入阵，产气 ×1.4", "cost": 1.2e5, "growth": 2.6,
		"kind": "comp", "value": 1.4, "unlock": 0},
	{"id": "star", "name": "星辰引", "desc": "引星力入体，产气 +30%", "cost": 4.0e6, "growth": 1.75,
		"kind": "pct", "value": 0.30, "unlock": 12},
	{"id": "swordcode", "name": "太虚剑典", "desc": "剑意化罡，产气 ×1.25", "cost": 2.0e8, "growth": 2.4,
		"kind": "comp", "value": 1.25, "unlock": 30},
	{"id": "purple", "name": "紫府真解", "desc": "紫府洞开，产气 +50%", "cost": 5.0e10, "growth": 1.85,
		"kind": "pct", "value": 0.50, "unlock": 50},
	{"id": "chaos", "name": "混元一炁", "desc": "混元归一，产气 ×1.35", "cost": 8.0e13, "growth": 2.6,
		"kind": "comp", "value": 1.35, "unlock": 80},
]

const TALENTS := [
	{"id": "dao", "name": "悟道", "desc": "灵气产出 +20%/层", "icon": "道"},
	{"id": "sword", "name": "御剑", "desc": "战力 +25%/层", "icon": "剑"},
	{"id": "seal", "name": "闭关", "desc": "离线效率 +10%/层", "icon": "关"},
	{"id": "bond", "name": "仙缘", "desc": "弟子加成 +15%/层", "icon": "缘"},
	{"id": "stone", "name": "灵石", "desc": "灵石获取 +20%/层", "icon": "石"},
]

const DISCIPLE_TITLES := [
	["外门弟子", "杂役弟子", "守山弟子", "采药童子"],
	["内门弟子", "丹房执事", "藏经阁书吏", "剑庐执剑"],
	["真传弟子", "剑冢传人", "执法堂首座", "一脉真传"],
	["仙缘化身", "道统嫡传", "云海真君", "太虚谪仙"],
]

const ORIGINS := [
	"出身江南水乡的渔家",
	"生于北地雪原的猎户之家",
	"自小被弃在道观门前",
	"原是山下药铺的学徒",
	"家中三代都是剑修",
	"本是走江湖卖艺的",
	"母亲病重，背着药篓上山求医",
]

const CHANCES := [
	"因一场雷雨悟得引气之法",
	"梦中得仙人授诀",
	"以一枚古玉换得入门机缘",
	"循着失踪兄长的线索一路追到山门",
	"曾一人斩退山中妖兽",
	"读残卷三日不眠，竟通了任督",
]

const CLOSING_M := [
	"他握剑时手极稳，从不与人多说半句。",
	"他性子硬，认准的事九头牛也拉不回。",
	"他常独自在山门后练剑，天亮才回。",
	"他话不多，却在同门受欺时第一个出头。",
]
const CLOSING_F := [
	"她握剑时手极稳，从不与人多说半句。",
	"她性子冷，认定的事九头牛也拉不回。",
	"她常独自在后山采药，天亮才回。",
	"她话不多，却在同门受欺时第一个出头。",
]

const TEMPERS := [
	"性子沉静，寡言少语。",
	"性情跳脱，爱与人比剑。",
	"待人温和，唯独对丹药痴迷。",
	"外冷内热，护短得很。",
	"行事谨慎，从不与人争锋。",
	"话少，但记性极好。",
]

const SURNAMES := ["云", "青", "洛", "赤", "白", "玄", "太", "无", "紫", "沧", "素", "重"]
const GIVEN_M := ["中鹤", "阳子", "霄", "机", "虚", "渊", "尘", "长庚", "无咎", "照野"]
const GIVEN_F := ["水寒", "芷", "妄", "霜", "衣", "青璃", "素心", "晚照", "疏影", "怜星"]
const RARITY := [
	{"name": "凡", "mult": 1.0, "color": Color(0.72, 0.76, 0.80)},
	{"name": "灵", "mult": 1.7, "color": Color(0.48, 0.88, 0.86)},
	{"name": "天", "mult": 2.8, "color": Color(0.98, 0.84, 0.50)},
	{"name": "仙", "mult": 4.6, "color": Color(1.0, 0.58, 0.92)},
]

const EQUIP_SLOTS := [
	{"id": "sword", "name": "法器", "nouns": ["青锋", "赤霄", "玄霜", "太虚", "斩月", "听雨"]},
	{"id": "pendant", "name": "灵佩", "nouns": ["灵犀", "凝神", "沧海", "素心", "照影", "空明"]},
	{"id": "robe", "name": "道袍", "nouns": ["云纹", "玄水", "紫霞", "星落", "风回", "烟岚"]},
]

const REALMS_2 := [
	{"name": "真仙", "title": "真仙", "sub": "褪去凡骨 · 仙体初成"},
	{"name": "玄仙", "title": "玄仙", "sub": "玄之又玄 · 众妙之门"},
	{"name": "金仙", "title": "金仙", "sub": "金性不朽 · 寿与天齐"},
	{"name": "太乙", "title": "太乙金仙", "sub": "太乙救苦 · 超脱三界"},
	{"name": "大罗", "title": "大罗金仙", "sub": "大罗之上 · 不入轮回"},
	{"name": "仙君", "title": "仙君", "sub": "统御一域 · 号令群仙"},
	{"name": "仙帝", "title": "仙帝", "sub": "执掌天庭 · 万仙朝拜"},
	{"name": "仙尊", "title": "仙尊", "sub": "一念星河动 · 一怒天地崩"},
	{"name": "道祖", "title": "道祖", "sub": "证得混元 · 执掌大道"},
	{"name": "无极", "title": "混元无极", "sub": "万劫不磨 · 与道同存"},
]

const CHAPTERS := [
	{"name": "幽谷", "sub": "雾锁深谷", "from": 1, "to": 25, "bg": "res://assets/bg_valley.png",
		"monsters": ["fox", "shanxiao"], "boss": "谷主 · 青魈", "boss_art": "boss_valley", "reward": 3},
	{"name": "灵矿洞窟", "sub": "幽光灵石", "from": 26, "to": 50, "bg": "res://assets/bg_secret.png",
		"monsters": ["xuanshe", "yinkui"], "boss": "窟主 · 晶鳞", "boss_art": "boss_cave", "reward": 4},
	{"name": "剑冢", "sub": "万剑无主", "from": 51, "to": 75, "bg": "res://assets/bg_swordtomb.png",
		"monsters": ["jiaolong", "shanxiao"], "boss": "剑主 · 无面", "boss_art": "boss_sword", "reward": 5},
	{"name": "云海天阙", "sub": "白玉仙阶", "from": 76, "to": 100, "bg": "res://assets/bg_palace.png",
		"monsters": ["jiaolong", "yinkui"], "boss": "天将 · 金甲", "boss_art": "boss_heaven", "reward": 6},
	{"name": "星海", "sub": "星河倒悬", "from": 101, "to": 125, "bg": "res://assets/bg_palace.png",
		"monsters": ["jiaolong", "shanxiao"], "boss": "星主 · 沉璧", "boss_art": "boss_heaven", "reward": 7},
	{"name": "血海", "sub": "血浪滔天", "from": 126, "to": 150, "bg": "res://assets/bg_swordtomb.png",
		"monsters": ["xuanshe", "jiaolong"], "boss": "血祖 · 无相", "boss_art": "boss_sword", "reward": 8},
	{"name": "归墟", "sub": "万灵归寂", "from": 151, "to": 175, "bg": "res://assets/bg_secret.png",
		"monsters": ["yinkui", "xuanshe"], "boss": "墟主 · 蚀骨", "boss_art": "boss_cave", "reward": 9},
	{"name": "太虚", "sub": "道尽虚空", "from": 176, "to": 200, "bg": "res://assets/bg_valley.png",
		"monsters": ["jiaolong", "yinkui"], "boss": "虚主 · 无我", "boss_art": "boss_valley", "reward": 10},
]

const ELEMENTS := [
	{"name": "金", "color": Color(0.88, 0.93, 1.0)},
	{"name": "木", "color": Color(0.62, 0.95, 0.66)},
	{"name": "水", "color": Color(0.58, 0.86, 1.0)},
	{"name": "火", "color": Color(1.0, 0.64, 0.52)},
	{"name": "土", "color": Color(0.96, 0.84, 0.58)},
]

# 金克木、木克土、土克水、水克火、火克金
const BEATS := {0: 1, 1: 4, 4: 2, 2: 3, 3: 0}

const SKILLS := [
	{"id": "sword", "name": "御剑术", "desc": "单体 400%", "cd": 8.0, "mult": 4.0, "kind": "damage"},
	{"id": "myriad", "name": "万剑归宗", "desc": "单体 900%", "cd": 18.0, "mult": 9.0, "kind": "damage"},
	{"id": "aura", "name": "聚灵诀", "desc": "10 秒伤害 +40%", "cd": 20.0, "mult": 1.4, "kind": "buff", "dur": 10.0},
]

const ENEMY_GROWTH := 1.12
const BOSS_SHIELD_RATIO := 0.35
const BOSS_RAGE_TIME := 120.0
const CHAPTER_BOSS_HP := 4.2
const CHAPTER_BOSS_SHIELD := 0.5
const CHAPTER_BOSS_RAGE := 150.0
const BOSS_WIND_TIME := 15.0
const BOSS_WARN_TIME := 1.5
const BOSS_STUN_TIME := 3.0
const BOSS_BREAK_TIME := 10.0

const NORMAL_LIMIT := 20.0
const BOSS_LIMIT := 120.0
const FAST_KILL_RATIO := 0.4
const FAST_KILL_BONUS := 1.5

const MERCY_MAX := 5
const MERCY_STEP := 0.25

const BURST_MULT := 5.0
const BURST_DURATION := 30.0

const COMBO_WINDOW := 1.5
const COMBO_STEP := 0.02

const ACHIEVEMENTS := [
	{"id": "first_break", "name": "初入修行", "desc": "首次突破境界", "stones": 100.0, "insight": 0.0},
	{"id": "combo10", "name": "十 连 击", "desc": "打出 10 连击", "stones": 0.0, "insight": 1.0},
	{"id": "qi10k", "name": "小有积蓄", "desc": "本世累计灵气 1 万", "stones": 200.0, "insight": 0.0},
	{"id": "first_clear", "name": "初战告捷", "desc": "通关一个章节", "stones": 0.0, "insight": 2.0},
	{"id": "five_disc", "name": "门庭渐盛", "desc": "门下满 5 人", "stones": 500.0, "insight": 0.0},
	{"id": "ascend", "name": "剑 指 飞 升", "desc": "境界达到飞升", "stones": 0.0, "insight": 5.0},
]

const HIT_INTERVAL := 0.4
const CRIT_BASE := 0.05
const CRIT_MULT := 1.6
const MAX_SKILL_LV := 10

const AFFIX_DEFS := [
	{"k": "qi", "name": "灵气", "min": 3.0, "max": 9.0},
	{"k": "atk", "name": "战力", "min": 3.0, "max": 9.0},
	{"k": "stone", "name": "灵石", "min": 3.0, "max": 9.0},
	{"k": "offline", "name": "离线", "min": 2.0, "max": 7.0},
	{"k": "crit", "name": "暴击", "min": 2.0, "max": 9.0},
]

const RARITY_NAMES := ["凡品", "灵品", "天品", "仙品"]
const SCHOOLS := [
	{"name": "剑道", "color": Color(0.72, 0.88, 1.0)},
	{"name": "丹道", "color": Color(1.0, 0.78, 0.62)},
	{"name": "符道", "color": Color(0.82, 0.74, 1.0)},
]

const MAX_PLUS := 15
const MAX_STARS := 5

const RARITY_COLORS := [
	Color(0.72, 0.76, 0.80), Color(0.48, 0.88, 0.86),
	Color(0.98, 0.84, 0.50), Color(1.0, 0.58, 0.92),
]

const MONSTER_NAMES := {
	"fox": "妖狐", "shanxiao": "山魈", "xuanshe": "玄蛇",
	"yinkui": "阴傀", "jiaolong": "噬灵蛟", "demon": "魔影",
}

const EVENTS := [
	{
		"title": "崖畔奇遇",
		"text": "崖边石缝里嵌着一枚温润的灵石，隐约有灵光流转。",
		"choices": [
			{"text": "收入袖中（灵石 +30）", "effect": "stones", "value": 30.0},
			{"text": "就地炼化（灵气 +90 秒产出）", "effect": "qi", "value": 90.0},
			{"text": "推演其纹（仙缘 +1）", "effect": "insight", "value": 1.0},
		],
	},
	{
		"title": "云中老者",
		"text": "一位白须老者踏云而立，笑问：小友可愿听我一言？",
		"choices": [
			{"text": "虚心求教（随机功法 +1 重）", "effect": "upgrade", "value": 1.0},
			{"text": "以礼相赠（灵石 +20）", "effect": "stones", "value": 20.0},
			{"text": "长揖而别（灵气 +60 秒产出）", "effect": "qi", "value": 60.0},
		],
	},
	{
		"title": "妖气临门",
		"text": "一股腥风自山下来，似有妖兽窥伺洞府。",
		"choices": [
			{"text": "仗剑迎敌（秘境 +3 层，灵石 +15）", "effect": "floor", "value": 3.0},
			{"text": "闭门不出（灵气 +40 秒产出）", "effect": "qi", "value": 40.0},
		],
	},
	{
		"title": "灵台顿悟",
		"text": "心念忽如止水，天地灵气在识海中缓缓流转。",
		"choices": [
			{"text": "静心观想（灵气 +120 秒产出）", "effect": "qi", "value": 120.0},
			{"text": "斩去杂念（仙缘 +1）", "effect": "insight", "value": 1.0},
		],
	},
]

var qi: float = 0.0
var total_qi: float = 0.0
var play_time: float = 0.0
var stones: float = 0.0
var stones_total: float = 0.0
var insight: float = 0.0
var realm: int = 0
var sub: int = 0
var ascended := false
var manor: Dictionary = {"court": 0, "guard": 0, "vault": 0}
var floor_num: int = 1
var rebirths: int = 0
var levels: Dictionary = {}
var talents: Dictionary = {"dao": 0, "sword": 0, "seal": 0, "bond": 0, "stone": 0}
var disciples: Array = []
var equipment: Dictionary = {"sword": {}, "pendant": {}, "robe": {}}
var inventory: Array = []
var _item_uid := 0

var kills: int = 0
var max_floor: int = 1

var skill_levels: Dictionary = {"sword": 1, "myriad": 1, "aura": 1}
var skill_cd: Dictionary = {"sword": 0.0, "myriad": 0.0, "aura": 0.0}
var _auto_cast_cd := 0.0
var aura_timer: float = 0.0
var auto_skill := true
var _hit_accum := 0.0
var shield_max: float = 0.0
var shield: float = 0.0
var boss_rage: float = 0.0
var boss_wind: float = 0.0
var boss_stun: float = 0.0
var boss_break: float = 0.0
var boss_mercy := 0
var cleared: Array = []
var artifacts: Array = []
var legacy_atk := 0.0
var life_boost := 0.0
const LIFE_BOOST_TIME := 600.0
const LIFE_BOOST_MULT := 2.0
var tt_mode := false
var tt_progress: Dictionary = {}
var tt_stage := 0
var _tt_stash: Dictionary = {}
const TT_LIMIT := 240.0
var combo := 0
var _combo_t := 0.0
var achieved: Array = []
var burst_ready := false
var burst_time := 0.0
var _burst_cd := 75.0
var battle_timer := 0.0
var enemy_hp: float = 0.0
var enemy_max: float = 0.0

var pending_event: Dictionary = {}

var _avatar
var _vortex
var _medallion
var _ui
var _ui_tick := 0.0
var _save_tick := 0.0
var _last_time := 0.0
var _event_cd := 110.0
var _tap_cd := 0.0


func _fresh_levels() -> Dictionary:
	var d := {}
	for u in UPGRADES:
		d[str(u["id"])] = 0
	return d


func max_level(u: Dictionary) -> int:
	var comp := str(u["kind"]) == "comp"
	var base := 5 if comp else 10
	var stage_bonus := int(realm / 3) * (2 if comp else 4)
	var rebirth_bonus := rebirths * (1 if comp else 2)
	return base + stage_bonus + rebirth_bonus


func technique_unlocked(u: Dictionary) -> bool:
	return total_step() >= int(u["unlock"])


func _ready() -> void:
	levels = _fresh_levels()
	if OS.get_environment("DSH_SHOWCASE") == "1":
		qi = 1.3e6
		total_qi = 5.42e6
		play_time = 1530.0
		realm = 3
		stones = 268.0
		stones_total = 1840.0
		kills = 146
		floor_num = 23
		max_floor = 23
		insight = 2.0
		levels["tuna"] = 14
		levels["array"] = 6
		levels["pill"] = 3
		levels["vein"] = 1
		_try_recruit("灵")
		_try_recruit("天")
		equipment["sword"] = {"uid": 901, "slot": "sword", "name": "玄霜", "rarity": 2, "ilvl": 23,
			"affixes": [{"k": "qi", "v": 17.4}, {"k": "atk", "v": 12.1}, {"k": "stone", "v": 9.6}], "school": 0, "plus": 3, "stars": 2, "art": 1}
		equipment["pendant"] = {"uid": 902, "slot": "pendant", "name": "灵犀", "rarity": 1, "ilvl": 18,
			"affixes": [{"k": "qi", "v": 8.2}, {"k": "offline", "v": 4.5}], "school": 1, "plus": 1, "stars": 0, "art": 0}
		inventory.append({"uid": 903, "slot": "robe", "name": "紫霞", "rarity": 3, "ilvl": 23,
			"affixes": [{"k": "qi", "v": 26.8}, {"k": "atk", "v": 18.4}, {"k": "stone", "v": 14.2}, {"k": "offline", "v": 9.1}], "art": 1, "school": 2, "plus": 0, "stars": 0})
		inventory.append({"uid": 904, "slot": "sword", "name": "听雨", "rarity": 0, "ilvl": 21,
			"affixes": [{"k": "atk", "v": 6.3}], "art": 0, "school": 0, "plus": 0, "stars": 0})
		inventory.append({"uid": 905, "slot": "pendant", "name": "素心", "rarity": 2, "ilvl": 22,
			"affixes": [{"k": "stone", "v": 11.7}, {"k": "offline", "v": 5.9}, {"k": "qi", "v": 10.2}], "art": 1, "school": 0, "plus": 0, "stars": 0})
		_item_uid = 905
		if OS.get_environment("DSH_STONES") != "":
			stones = float(OS.get_environment("DSH_STONES"))
		_build_world()
		_spawn_enemy()
	else:
		_load_game()
		_build_world()
		_spawn_enemy()
		_apply_offline()

	if OS.get_environment("DSH_STEP") != "":
		var st := int(OS.get_environment("DSH_STEP"))
		if st > 0 and st % 10 == 0:
			realm = clampi(st / 10 - 1, 0, REALMS.size() - 1)
			sub = SUB_MAX
		else:
			realm = clampi(st / 10, 0, REALMS.size() - 1)
			sub = st % 10
		changed.emit()

	if OS.get_environment("DSH_FLOOR") != "":
		floor_num = maxi(1, int(OS.get_environment("DSH_FLOOR")))
		_spawn_enemy()
		changed.emit()

	if OS.get_environment("DSH_TT") != "":
		rebirths = int(OS.get_environment("DSH_TT"))
		realm = 9
		sub = 10
		total_qi = pow(10.0, 24)
		artifacts = [1, 2, 3]
		changed.emit()

	if OS.get_environment("DSH_RECRUIT") != "":
		stones = 1.0e6
		for i in int(OS.get_environment("DSH_RECRUIT")):
			recruit()
			stones = 1.0e6
		changed.emit()

	if OS.get_environment("DSH_ORB") == "1":
		burst_ready = true
		burst_spawned.emit()

	if OS.get_environment("DSH_BOSS") == "1":
		floor_num = 20
		boss_mercy = 2
		_spawn_enemy()
		changed.emit()
		if OS.get_environment("DSH_FREEZE") == "1":
			auto_skill = false
			set_process(false)

	if OS.get_environment("DSH_SHOT") != "":
		_take_shot()


func _build_world() -> void:
	var sky := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sky.gdshader")
	sky.material = mat
	sky.offset_right = 720.0
	sky.offset_bottom = 1280.0
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.z_index = -20
	add_child(sky)

	var vortex := ColorRect.new()
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/vortex.gdshader")
	vortex.material = vmat
	vortex.offset_left = 170.0
	vortex.offset_top = 322.0
	vortex.offset_right = 550.0
	vortex.offset_bottom = 702.0
	vortex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vortex.z_index = -5
	add_child(vortex)

	_vortex = vortex

	var medallion := Node2D.new()
	medallion.set_script(load("res://scripts/medallion.gd"))
	medallion.position = Vector2(360, 512)
	medallion.z_index = 0
	add_child(medallion)
	_medallion = medallion

	# 立绘：只接真实美术资源（assets/avatar.png）。手绘 SVG 版本达不到要求，已撤下。
	if ResourceLoader.exists("res://assets/avatar.png"):
		var avatar := Sprite2D.new()
		avatar.set_script(load("res://scripts/avatar.gd"))
		avatar.texture = load("res://assets/avatar.png")
		avatar.position = Vector2(360, 502)
		avatar.z_index = 1
		add_child(avatar)
		_avatar = avatar

	var fx := CanvasLayer.new()
	fx.set_script(load("res://scripts/fx.gd"))
	fx.layer = 3
	add_child(fx)
	add_child(fx.ambient_motes(Vector2(360, 512), 130.0))

	broke_through.connect(func(_i, rname): fx.play_breakthrough(rname))

	var ui := CanvasLayer.new()
	ui.set_script(load("res://scripts/ui.gd"))
	ui.layer = 2
	add_child(ui)
	ui.setup(self)
	_ui = ui


func set_scene_visible(on: bool) -> void:
	if _vortex:
		_vortex.visible = on
	if _medallion:
		_medallion.visible = on
	if _avatar:
		_avatar.visible = on


# ——— 灵气产出 ———

func disciple_qi_bonus() -> float:
	var s := 0.0
	for d in disciples:
		s += float(d["mult"]) * float(d["level"]) * 0.05
	return s


func disciple_atk_bonus() -> float:
	var s := 0.0
	for d in disciples:
		s += float(d["mult"]) * float(d["level"]) * 0.15
	return s


func tongtian_limit() -> int:
	if rebirths >= 9:
		return 10
	return clampi(rebirths, 0, 9)


func tongtian_power(stage: int) -> float:
	return 350.0 * pow(1.42, float(stage - 1))


func artifact_bonus(kind: String) -> float:
	var s := 0.0
	for st in artifacts:
		for row in TONGTIAN:
			if int(row["stage"]) == int(st) and str(row["kind"]) == kind:
				s += float(row["value"])
	return s


func artifact_set_count() -> int:
	return mini(artifacts.size(), 10)


func artifact_set_bonus() -> float:
	var n := artifact_set_count()
	if n >= 10:
		return 1.5
	if n >= 5:
		return 0.6
	if n >= 3:
		return 0.3
	return 0.0


func tongtian_hp(stage: int) -> float:
	# 双保险：既随段数指数增长，也随挑战者战力抬高，避免碾压
	var by_stage := tongtian_power(stage) * 260.0
	var by_player := attack() * (70.0 + 10.0 * float(stage))
	return maxf(by_stage, by_player)


func start_tongtian(stage: int) -> bool:
	if stage < 1 or stage > tongtian_limit():
		return false
	if artifacts.has(stage) or tt_mode:
		return false
	_tt_stash = {
		"floor": floor_num, "hp": enemy_hp, "max": enemy_max,
		"shield": shield, "shield_max": shield_max, "timer": battle_timer,
		"rage": boss_rage, "wind": boss_wind, "stun": boss_stun,
		"brk": boss_break, "mercy": boss_mercy,
	}
	tt_mode = true
	tt_stage = stage
	var hp := tongtian_hp(stage)
	enemy_max = hp
	enemy_hp = hp * float(tt_progress.get(stage, 1.0))
	shield_max = hp * 0.55
	shield = shield_max
	battle_timer = 0.0
	boss_rage = 45.0
	boss_wind = BOSS_WIND_TIME
	boss_stun = 0.0
	boss_break = 0.0
	boss_mercy = 0
	changed.emit()
	return true


func end_tongtian(win: bool) -> void:
	if not tt_mode:
		return
	if win:
		artifacts.append(tt_stage)
		tt_progress.erase(tt_stage)
	else:
		# 失败保留已打掉的血量，下次接着打（最多保留打到 40%）
		var left := clampf(enemy_hp / maxf(enemy_max, 1.0), 0.4, 1.0)
		tt_progress[tt_stage] = left
	var st := _tt_stash
	_tt_stash = {}
	tt_mode = false
	tt_stage = 0
	floor_num = int(st.get("floor", 1))
	enemy_max = float(st.get("max", 1.0))
	enemy_hp = float(st.get("hp", 1.0))
	shield_max = float(st.get("shield_max", 0.0))
	shield = float(st.get("shield", 0.0))
	battle_timer = float(st.get("timer", 20.0))
	boss_rage = float(st.get("rage", 120.0))
	boss_wind = float(st.get("wind", 0.0))
	boss_stun = float(st.get("stun", 0.0))
	boss_break = float(st.get("brk", 0.0))
	boss_mercy = int(st.get("mercy", 0))
	changed.emit()


func challenge_tongtian(stage: int) -> bool:
	if stage < 1 or stage > tongtian_limit():
		return false
	if artifacts.has(stage):
		return false
	if attack() < tongtian_power(stage):
		return false
	artifacts.append(stage)
	changed.emit()
	return true


func meta_bonus() -> float:
	var m := 1.0
	m += 0.20 * float(talents["dao"])
	m += disciple_qi_bonus() * (1.0 + 0.15 * float(talents["bond"]))
	m += 0.10 * float(rebirths)
	m += equip_bonus("qi") / 100.0
	m += 0.08 * float(cleared.size())
	m += 0.02 * float(achieved.size())
	m += artifact_bonus("qi")
	m *= 1.0 + artifact_set_bonus()
	return m


func tech_base() -> float:
	var base := 1.0
	for u in UPGRADES:
		if str(u["kind"]) != "base":
			continue
		base += float(u["value"]) * float(levels.get(str(u["id"]), 0))
	return base


func tech_mult() -> float:
	var mult := 1.0
	for u in UPGRADES:
		var lv := int(levels.get(str(u["id"]), 0))
		if lv <= 0:
			continue
		match str(u["kind"]):
			"pct":
				mult *= 1.0 + float(u["value"]) * float(lv)
			"comp":
				mult *= pow(float(u["value"]), float(lv))
	return mult


func rate() -> float:
	var mult := tech_mult()
	mult *= pow(SUB_OUT, float(total_step())) * pow(STAGE_OUT, float(realm))
	if ascended:
		mult *= 3.0 * (1.0 + 0.5 * float(manor["court"]))
	mult *= meta_bonus()
	if life_boost > 0.0:
		mult *= LIFE_BOOST_MULT
	if burst_time > 0.0:
		mult *= BURST_MULT
	return tech_base() * mult


func cost_of(id: String) -> float:
	for u in UPGRADES:
		if u["id"] == id:
			return float(u["cost"]) * pow(float(u["growth"]), float(levels.get(id, 0)))
	return INF


func buy(id: String) -> bool:
	for u in UPGRADES:
		if str(u["id"]) != id:
			continue
		if not technique_unlocked(u):
			return false
		if int(levels.get(id, 0)) >= max_level(u):
			return false
	var c := cost_of(id)
	if qi < c:
		return false
	qi -= c
	levels[id] = int(levels[id]) + 1
	changed.emit()
	return true


func realms() -> Array:
	return REALMS_2 if ascended else REALMS


func realm_title(i: int) -> String:
	var arr := realms()
	if i < 0 or i >= arr.size():
		return "无极"
	return str(arr[i]["title"])


func realm_name(i: int) -> String:
	var arr := realms()
	if i < 0 or i >= arr.size():
		return "无极"
	return str(arr[i]["name"])


func total_step() -> int:
	return realm * SUB_MAX + sub


func step_growth() -> float:
	return SUB_GROWTH + 0.01 * float(realm)


func power_factor() -> float:
	return pow(meta_bonus(), 0.85)


func step_need() -> float:
	var g := step_growth()
	return SUB_BASE * pow(g, float(total_step())) * power_factor() * pow(REBIRTH_NEED, float(mini(rebirths, 6)))


func stage_full() -> bool:
	return sub >= SUB_MAX


func stage_need() -> float:
	return step_need() * STAGE_QI_MULT


func stage_stone_cost() -> float:
	return STAGE_STONE_BASE * float(realm + 1)


func maxed() -> bool:
	return realm >= REALMS.size() - 1 and sub >= SUB_MAX


func realm_need() -> float:
	if stage_full():
		return stage_need()
	return step_need()


func can_break() -> bool:
	if maxed():
		return false
	if stage_full():
		return qi >= stage_need() and stones >= stage_stone_cost()
	return qi >= step_need()


func do_break() -> bool:
	if not can_break():
		return false
	if stage_full():
		# 大境界突破：灵气 + 灵石 双门槛
		qi -= stage_need()
		stones -= stage_stone_cost()
		realm += 1
		sub = 0
		changed.emit()
		broke_through.emit(realm, realm_name(realm))
		return true
	qi -= step_need()
	sub += 1
	changed.emit()
	return true


func can_ascend() -> bool:
	return realm >= realms().size() - 1 and sub >= SUB_MAX \
		and rebirths >= 9 and artifacts.size() >= TONGTIAN.size() and not ascended


func ascend() -> bool:
	if not can_ascend():
		return false
	ascended = true
	legacy_atk = attack() * 0.3
	qi = 0.0
	total_qi = 0.0
	stones = 0.0
	floor_num = 1
	sub = 0
	realm = 0
	levels = _fresh_levels()
	disciples.clear()
	_spawn_enemy()
	changed.emit()
	return true


func manor_cost(id: String) -> float:
	return 3.0 + float(manor[id]) * 1.5


func buy_manor(id: String) -> bool:
	if not ascended:
		return false
	var c := manor_cost(id)
	if insight < c:
		return false
	insight -= c
	manor[id] = int(manor[id]) + 1
	changed.emit()
	return true


func tap_gain() -> float:
	if _tap_cd > 0.0:
		return 0.0
	_tap_cd = 0.22
	var gain := rate() * 5.0
	qi += gain
	total_qi += gain
	changed.emit()
	return gain


# ——— 五行与暴击 ———

func player_element() -> int:
	var it: Dictionary = equipment.get("sword", {})
	if it.is_empty():
		return 0
	return int(it.get("school", 0)) % 3


func enemy_element() -> int:
	return (floor_num - 1) % ELEMENTS.size()


func element_mult() -> float:
	var pe := player_element()
	var ee := enemy_element()
	if int(BEATS.get(pe, -1)) == ee:
		return 1.3
	if int(BEATS.get(ee, -1)) == pe:
		return 0.8
	return 1.0


func crit_chance() -> float:
	return clampf(CRIT_BASE + equip_bonus("crit") / 100.0, 0.0, 0.75)


func skill_ready(id: String) -> bool:
	return float(skill_cd.get(id, 0.0)) <= 0.0


func skill_mult(id: String) -> float:
	for sk in SKILLS:
		if str(sk["id"]) == id:
			return float(sk["mult"]) * (1.0 + 0.25 * float(int(skill_levels[id]) - 1))
	return 0.0


func skill_percent(id: String) -> int:
	return int(round(skill_mult(id) * 100.0))


func skill_cost(id: String) -> float:
	return 300.0 * pow(1.7, float(int(skill_levels[id]) - 1))


func upgrade_skill(id: String) -> bool:
	if int(skill_levels[id]) >= MAX_SKILL_LV:
		return false
	var c := skill_cost(id)
	if stones < c:
		return false
	stones -= c
	skill_levels[id] = int(skill_levels[id]) + 1
	changed.emit()
	return true


func cast_skill(id: String) -> bool:
	if not skill_ready(id):
		return false
	if is_boss() and boss_wind > 0.0 and boss_wind <= BOSS_WARN_TIME:
		boss_stun = BOSS_STUN_TIME
		boss_wind = BOSS_WIND_TIME
		boss_event.emit("interrupt")
	for sk in SKILLS:
		if str(sk["id"]) != id:
			continue
		if str(sk["kind"]) == "buff":
			aura_timer = float(sk["dur"])
		else:
			var dmg := attack() * skill_mult(id) * element_mult()
			var crit := randf() < crit_chance() + 0.15
			if crit:
				dmg *= CRIT_MULT
			hit_dealt.emit(dmg, crit, element_mult())
			_apply_damage(dmg)
		skill_cd[id] = float(sk["cd"])
		changed.emit()
		return true
	return false


func _do_hit() -> void:
	combo += 1
	_combo_t = COMBO_WINDOW
	var dmg := attack() * HIT_INTERVAL * element_mult() * combo_bonus()
	var crit := randf() < crit_chance()
	if crit:
		dmg *= CRIT_MULT
	if aura_timer > 0.0:
		dmg *= 1.4
	hit_dealt.emit(dmg, crit, element_mult())
	_apply_damage(dmg)


# ——— 秘境 ———

func attack() -> float:
	var base := 10.0 + 12.0 * float(realm) + 1.5 * float(sub)
	base *= 1.0 + 0.5 * float(manor["guard"])
	base *= 1.0 + artifact_bonus("atk")
	# 修为越高，出手越重（对数增长，随灵气总量）
	var cultivation := 1.0 + 0.4 * log(maxf(1.0, total_qi)) / log(10.0)
	var power := base * cultivation * (1.0 + disciple_atk_bonus()) * (1.0 + 0.35 * float(talents["sword"])) \
		* (1.0 + equip_bonus("atk") / 100.0)
	return power + legacy_atk


func enemy_sprite() -> String:
	if tt_mode:
		return "tt%d" % tt_stage
	if is_chapter_boss():
		return str(chapter()["boss_art"])
	if is_boss():
		return "demon"
	var pool := chapter_monsters()
	return str(pool[(floor_num - 1) % pool.size()])


func enemy_name() -> String:
	if tt_mode:
		for row in TONGTIAN:
			if int(row["stage"]) == tt_stage:
				return "通天 · " + str(row["boss"])
		return "通天守关"
	if is_chapter_boss():
		return str(chapter()["boss"])
	if is_boss():
		return "守关 · 魔影"
	return str(MONSTER_NAMES.get(enemy_sprite(), "妖物"))


func combo_bonus() -> float:
	return 1.0 + minf(float(combo), 20.0) * COMBO_STEP


func battle_limit() -> float:
	if tt_mode:
		return TT_LIMIT
	return BOSS_LIMIT if is_boss() else NORMAL_LIMIT


func battle_left() -> float:
	return maxf(0.0, battle_limit() - battle_timer)


func is_chapter_boss() -> bool:
	return floor_num == int(chapter()["to"])


func is_boss() -> bool:
	if tt_mode:
		return true
	if is_chapter_boss():
		return true
	return floor_num % 10 == 0 and floor_num < floor_cap()


func floor_cap() -> int:
	# 秘境不再受境界限制，能打多深看战力
	return 9999


func chapter_index() -> int:
	return clampi((floor_num - 1) / 25, 0, CHAPTERS.size() - 1)


func chapter() -> Dictionary:
	return CHAPTERS[chapter_index()]


func chapter_bg() -> String:
	return str(chapter()["bg"])


func chapter_monsters() -> Array:
	return chapter()["monsters"]


func at_cap() -> bool:
	return floor_num >= floor_cap()


func _spawn_enemy() -> void:
	if tt_mode:
		return
	var base := 30.0 * pow(ENEMY_GROWTH, float(floor_num - 1))
	if is_chapter_boss():
		base *= CHAPTER_BOSS_HP
	elif is_boss():
		base *= 2.8
	enemy_max = base
	enemy_hp = base
	battle_timer = 0.0
	shield_max = 0.0
	shield = 0.0
	boss_rage = 0.0
	boss_wind = 0.0
	boss_stun = 0.0
	boss_break = 0.0
	if is_boss():
		shield_max = base * (CHAPTER_BOSS_SHIELD if is_chapter_boss() else BOSS_SHIELD_RATIO)
		shield = shield_max
		boss_rage = CHAPTER_BOSS_RAGE if is_chapter_boss() else BOSS_RAGE_TIME
		boss_wind = BOSS_WIND_TIME


func boss_damage_mult() -> float:
	var m := 1.0
	if boss_break > 0.0:
		m *= 2.0
	if boss_stun > 0.0:
		m *= 1.5
	m *= 1.0 + MERCY_STEP * float(boss_mercy)
	return m


func _apply_damage(dmg: float) -> void:
	if is_boss() and shield > 0.0:
		shield -= dmg * 0.6
		if shield <= 0.0:
			shield = 0.0
			boss_break = BOSS_BREAK_TIME
			boss_event.emit("break")
		return
	enemy_hp -= dmg * boss_damage_mult()
	if enemy_hp <= 0.0:
		_kill_enemy()


func _retreat() -> void:
	if tt_mode:
		end_tongtian(false)
		boss_event.emit("retreat")
		return
	floor_num = maxi(1, floor_num - 1)
	_spawn_enemy()
	boss_event.emit("retreat")
	changed.emit()


func _boss_timeout() -> void:
	if tt_mode:
		end_tongtian(false)
		boss_event.emit("fail")
		return
	# 狂暴：守关失利，退回上一层，但累积「战意」补偿
	boss_mercy = mini(MERCY_MAX, boss_mercy + 1)
	floor_num = maxi(1, floor_num - 1)
	_spawn_enemy()
	boss_event.emit("fail")
	changed.emit()


func slash() -> float:
	var dmg := attack() * 5.0
	enemy_hp -= dmg
	if enemy_hp <= 0.0:
		_kill_enemy()
	changed.emit()
	return dmg


func stone_reward() -> float:
	var r := (1.2 + 12.0 * log(maxf(1.0, float(floor_num))) / log(10.0)) * (1.0 + 0.20 * float(talents["stone"]))
	r *= 1.0 + minf(float(combo), 20.0) * 0.01
	if battle_timer <= battle_limit() * FAST_KILL_RATIO:
		r *= FAST_KILL_BONUS
	r *= 1.0 + equip_bonus("stone") / 100.0
	r *= 1.0 + 0.5 * float(manor["vault"])
	r *= 1.0 + artifact_bonus("stone")
	if floor_num % 10 == 0:
		r *= 6.0
	return r


func _kill_enemy() -> void:
	if tt_mode:
		end_tongtian(true)
		enemy_killed.emit(tt_stage, 0.0)
		return
	kills += 1
	if is_chapter_boss():
		var idx := chapter_index()
		if not cleared.has(idx):
			cleared.append(idx)
			insight += float(chapter()["reward"])
			stones += 120.0 * (idx + 1)
			chapter_cleared.emit(idx, str(chapter()["name"]))
	if battle_timer <= battle_limit() * FAST_KILL_RATIO:
		boss_event.emit("fast")
	if is_boss():
		boss_mercy = 0
	var gain := stone_reward()
	stones += gain
	stones_total += gain
	var f := floor_num
	if floor_num >= floor_cap():
		# 境界不足，止步于此：原地刷资源
		_spawn_enemy()
	else:
		floor_num += 1
		max_floor = maxi(max_floor, floor_num)
		_spawn_enemy()
	enemy_killed.emit(f, gain)
	_maybe_drop()
	changed.emit()


# ——— 法宝 ———

func item_mult(it: Dictionary) -> float:
	return (1.0 + 0.08 * float(it.get("plus", 0))) * (1.0 + 0.15 * float(it.get("stars", 0)))


func equip_bonus(stat: String) -> float:
	var sum := 0.0
	for slot in equipment.keys():
		var it: Dictionary = equipment[slot]
		if it.is_empty():
			continue
		var m := item_mult(it)
		for a in it["affixes"]:
			if str(a["k"]) == stat:
				sum += float(a["v"]) * m
	sum += set_bonus_value(stat)
	return sum


func school_counts() -> Dictionary:
	var counts := {}
	for slot in equipment.keys():
		var it: Dictionary = equipment[slot]
		if it.is_empty():
			continue
		var sc := int(it.get("school", 0))
		counts[sc] = int(counts.get(sc, 0)) + 1
	return counts


func set_bonus_info() -> Dictionary:
	var best := -1
	var best_n := 0
	for k in school_counts().keys():
		if int(school_counts()[k]) > best_n:
			best_n = int(school_counts()[k])
			best = int(k)
	if best < 0 or best_n < 2:
		return {"n": 0, "school": -1, "qi": 0.0, "atk": 0.0}
	if best_n >= 3:
		return {"n": 3, "school": best, "qi": 25.0, "atk": 15.0}
	return {"n": best_n, "school": best, "qi": 10.0, "atk": 0.0}


func set_bonus_value(stat: String) -> float:
	var info := set_bonus_info()
	if stat == "qi":
		return float(info["qi"])
	if stat == "atk":
		return float(info["atk"])
	return 0.0


func enhance_cost(it: Dictionary) -> float:
	if it.is_empty():
		return INF
	var plus := int(it.get("plus", 0))
	return (18.0 + float(it["ilvl"]) * 4.0) * (1.0 + 0.38 * float(plus)) * (1.0 + float(it["rarity"]) * 0.45)


func enhance(slot_id: String) -> bool:
	var it: Dictionary = equipment.get(slot_id, {})
	if it.is_empty() or int(it.get("plus", 0)) >= MAX_PLUS:
		return false
	var c := enhance_cost(it)
	if stones < c:
		return false
	stones -= c
	it["plus"] = int(it.get("plus", 0)) + 1
	equipment[slot_id] = it
	changed.emit()
	return true


func star_materials(it: Dictionary) -> int:
	var n := 2 + int(it.get("stars", 0))
	return n


func star_cost(it: Dictionary) -> float:
	if it.is_empty():
		return INF
	return (60.0 + float(it["ilvl"]) * 10.0) * (1.0 + float(it.get("stars", 0)))


func star_ready_count(slot_id: String) -> int:
	var n := 0
	for x in inventory:
		if str(x["slot"]) == slot_id:
			n += 1
	return n


func star_up(slot_id: String) -> bool:
	var it: Dictionary = equipment.get(slot_id, {})
	if it.is_empty() or int(it.get("stars", 0)) >= MAX_STARS:
		return false
	var need := star_materials(it)
	if star_ready_count(slot_id) < need:
		return false
	var c := star_cost(it)
	if stones < c:
		return false
	# 消耗评分最低的同槽法宝
	var idxs: Array = []
	for i in inventory.size():
		if str(inventory[i]["slot"]) == slot_id:
			idxs.append(i)
	idxs.sort_custom(func(a, b): return item_score(inventory[a]) < item_score(inventory[b]))
	var picked: Array = []
	for i in need:
		picked.append(idxs[i])
	picked.sort()
	picked.reverse()
	for i in picked:
		inventory.remove_at(i)
	stones -= c
	it["stars"] = int(it.get("stars", 0)) + 1
	equipment[slot_id] = it
	changed.emit()
	return true


func item_score(it: Dictionary) -> float:
	if it.is_empty():
		return 0.0
	var s := 0.0
	for a in it["affixes"]:
		s += float(a["v"])
	return s + float(it["rarity"]) * 2.0


func roll_item() -> Dictionary:
	var roll := randf()
	var rarity := 0
	if roll > 0.96:
		rarity = 3
	elif roll > 0.83:
		rarity = 2
	elif roll > 0.55:
		rarity = 1
	var slot: Dictionary = EQUIP_SLOTS[randi() % EQUIP_SLOTS.size()]
	var noun: String = slot["nouns"][randi() % slot["nouns"].size()]
	var count := 1 + rarity
	var pool: Array = AFFIX_DEFS.duplicate()
	var affixes: Array = []
	for i in count:
		if pool.is_empty():
			break
		var idx := randi() % pool.size()
		var def: Dictionary = pool[idx]
		pool.remove_at(idx)
		var base := randf_range(float(def["min"]), float(def["max"]))
		var v := base * (1.0 + 0.45 * float(rarity)) * (1.0 + 0.02 * float(floor_num))
		affixes.append({"k": str(def["k"]), "v": snappedf(v, 0.1)})
	_item_uid += 1
	return {
		"uid": _item_uid, "slot": str(slot["id"]), "name": noun,
		"rarity": rarity, "ilvl": floor_num, "affixes": affixes,
		"school": randi() % 3, "plus": 0, "stars": 0, "art": randi() % 2,
	}


func salvage_value(it: Dictionary) -> float:
	return (5.0 + float(it["ilvl"]) * 0.6) * (1.0 + float(it["rarity"]) * 0.8)


func equip_item(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var it: Dictionary = inventory[index]
	var slot: String = str(it["slot"])
	var old: Dictionary = equipment.get(slot, {})
	inventory.remove_at(index)
	if not old.is_empty():
		inventory.append(old)
	equipment[slot] = it
	changed.emit()
	return true


func salvage_item(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var it: Dictionary = inventory[index]
	stones += salvage_value(it)
	inventory.remove_at(index)
	changed.emit()
	return true


func _maybe_drop() -> void:
	var chance := 0.16 + minf(float(floor_num), 40.0) * 0.004
	if floor_num % 10 == 0:
		chance = 1.0
	if randf() > chance:
		return
	var it := roll_item()
	if inventory.size() >= 24:
		var worst := 0
		for i in inventory.size():
			if item_score(inventory[i]) < item_score(inventory[worst]):
				worst = i
		if item_score(it) > item_score(inventory[worst]):
			stones += salvage_value(inventory[worst])
			inventory.remove_at(worst)
		else:
			stones += salvage_value(it)
			return
	inventory.append(it)
	item_dropped.emit(it)


# ——— 弟子 ———

func recruit_cost() -> float:
	return 40.0 * pow(1.55, float(disciples.size()))


func recruit() -> Dictionary:
	if stones < recruit_cost():
		return {}
	stones -= recruit_cost()
	var roll := randf()
	var tier := 0
	if roll > 0.97:
		tier = 3
	elif roll > 0.83:
		tier = 2
	elif roll > 0.55:
		tier = 1
	var d := _try_recruit(str(RARITY[tier]["name"]))
	changed.emit()
	return d


func _try_recruit(rarity_name: String) -> Dictionary:
	var tier := 0
	for i in RARITY.size():
		if RARITY[i]["name"] == rarity_name:
			tier = i
	var female := randf() < 0.5
	var given: Array = GIVEN_F if female else GIVEN_M
	var nm: String = SURNAMES[randi() % SURNAMES.size()] + str(given[randi() % given.size()])
	var titles: Array = DISCIPLE_TITLES[tier]
	var title: String = str(titles[randi() % titles.size()])
	var closes: Array = CLOSING_F if female else CLOSING_M
	var story: String = "%s，%s。%s%s" % [
		ORIGINS[randi() % ORIGINS.size()],
		CHANCES[randi() % CHANCES.size()],
		TEMPERS[randi() % TEMPERS.size()],
		str(closes[randi() % closes.size()]),
	]
	var d := {
		"name": nm, "tier": tier, "mult": float(RARITY[tier]["mult"]), "level": 1,
		"title": title, "story": story, "school": randi() % 3,
		"gender": "f" if female else "m",
	}
	disciples.append(d)
	return d


func disciple_portrait(d: Dictionary) -> String:
	var high: bool = int(d.get("tier", 0)) >= 2
	if str(d.get("gender", "m")) == "f":
		return "xian" if high else "ling"
	return "tian" if high else "fan"


func levelup_cost(index: int) -> float:
	if index < 0 or index >= disciples.size():
		return INF
	return 25.0 * float(disciples[index]["level"]) * (1.0 + 0.15 * float(disciples[index]["level"]))


func levelup(index: int) -> bool:
	var c := levelup_cost(index)
	if stones < c:
		return false
	stones -= c
	disciples[index]["level"] = int(disciples[index]["level"]) + 1
	changed.emit()
	return true


# ——— 转世 ———

func can_rebirth() -> bool:
	return realm >= 3


func rebirth_gain() -> float:
	return float(6 + 2 * realm + int(floor_num) / 4)


func do_rebirth() -> bool:
	if not can_rebirth():
		return false
	var gain := rebirth_gain()
	legacy_atk = attack() * 0.3
	insight += gain
	rebirths += 1
	life_boost = LIFE_BOOST_TIME
	qi = 0.0
	total_qi = 0.0
	stones = 0.0
	realm = 0
	sub = 0
	floor_num = 1
	max_floor = 1
	kills = 0
	levels = _fresh_levels()
	disciples.clear()
	_spawn_enemy()
	rebirthed.emit(gain)
	changed.emit()
	return true


# ——— 天赋 ———

func talent_cost(id: String) -> float:
	return 1.0 + float(talents[id])


func buy_talent(id: String) -> bool:
	var c := talent_cost(id)
	if insight < c:
		return false
	insight -= c
	talents[id] = int(talents[id]) + 1
	changed.emit()
	return true


# ——— 奇遇 ———

func _roll_event() -> void:
	if not pending_event.is_empty():
		return
	var ev: Dictionary = EVENTS[randi() % EVENTS.size()]
	pending_event = ev.duplicate(true)
	event_ready.emit(pending_event)


func resolve_event(index: int) -> void:
	if pending_event.is_empty():
		return
	var choices: Array = pending_event["choices"]
	if index < 0 or index >= choices.size():
		return
	var ch: Dictionary = choices[index]
	match str(ch["effect"]):
		"stones":
			stones += float(ch["value"])
		"qi":
			qi += rate() * float(ch["value"])
		"insight":
			insight += float(ch["value"])
		"upgrade":
			var ids: Array = levels.keys()
			var pick: String = str(ids[randi() % ids.size()])
			levels[pick] = int(levels[pick]) + 1
		"floor":
			floor_num += int(ch["value"])
			_spawn_enemy()
	pending_event = {}
	_event_cd = randf_range(100.0, 170.0)
	changed.emit()


# ——— 主循环 ———

func _process(delta: float) -> void:
	_tap_cd = maxf(0.0, _tap_cd - delta)

	var gain := rate() * delta
	qi += gain
	total_qi += gain
	play_time += delta

	# 战斗：每 0.4 秒结算一击，可暴击
	_hit_accum += delta
	while _hit_accum >= HIT_INTERVAL:
		_hit_accum -= HIT_INTERVAL
		_do_hit()

	# 战斗计时：超时即失败（普通层后退，守关狂暴）
	battle_timer += delta
	if battle_timer >= battle_limit() and enemy_hp > 0.0:
		if is_boss():
			_boss_timeout()
		else:
			_retreat()
			return
	if is_boss():
		boss_rage = maxf(0.0, boss_rage - delta)
		if boss_break > 0.0:
			boss_break = maxf(0.0, boss_break - delta)
		if boss_stun > 0.0:
			boss_stun = maxf(0.0, boss_stun - delta)
		else:
			boss_wind = maxf(0.0, boss_wind - delta)
			if boss_wind <= 0.0 and enemy_hp > 0.0:
				# 蓄力完成：护盾恢复 + 回血
				shield = minf(shield_max, shield + shield_max * 0.30)
				enemy_hp = minf(enemy_max, enemy_hp + enemy_max * 0.18)
				boss_wind = BOSS_WIND_TIME
				boss_event.emit("charge")

	# 自动施放（逻辑层驱动，界面隐藏时也生效）
	if auto_skill and _auto_cast_cd <= 0.0:
		for sk in SKILLS:
			if skill_ready(str(sk["id"])):
				cast_skill(str(sk["id"]))
				_auto_cast_cd = 0.3
				break
	_auto_cast_cd = maxf(0.0, _auto_cast_cd - delta)

	# 技能冷却与状态
	for k in skill_cd.keys():
		skill_cd[k] = maxf(0.0, float(skill_cd[k]) - delta)
	aura_timer = maxf(0.0, aura_timer - delta)

	# 奇遇
	if pending_event.is_empty():
		_event_cd -= delta
		if _event_cd <= 0.0:
			_roll_event()

	if life_boost > 0.0:
		life_boost = maxf(0.0, life_boost - delta)
	if burst_time > 0.0:
		burst_time = maxf(0.0, burst_time - delta)
	elif not burst_ready:
		_burst_cd -= delta
		if _burst_cd <= 0.0:
			burst_ready = true
			burst_spawned.emit()

	if _combo_t > 0.0:
		_combo_t -= delta
		if _combo_t <= 0.0:
			combo = 0

	_ui_tick += delta
	if _ui_tick >= 0.1:
		_ui_tick = 0.0
		_check_achievements()
		changed.emit()
	_save_tick += delta
	if _save_tick >= 5.0:
		_save_tick = 0.0
		save_game()


# ——— 灵气喷发 ———

func activate_burst() -> bool:
	if not burst_ready:
		return false
	burst_ready = false
	burst_time = BURST_DURATION
	_burst_cd = randf_range(70.0, 120.0)
	burst_activated.emit()
	changed.emit()
	return true


# ——— 成就 ———

func _unlock(id: String) -> bool:
	if achieved.has(id):
		return false
	var a := {}
	for item in ACHIEVEMENTS:
		if str(item["id"]) == id:
			a = item
			break
	if a.is_empty():
		return false
	achieved.append(id)
	stones += float(a["stones"])
	insight += float(a["insight"])
	var parts: Array = []
	if float(a["stones"]) > 0.0:
		parts.append("灵石 +%s" % str(int(a["stones"])))
	if float(a["insight"]) > 0.0:
		parts.append("仙缘 +%d" % int(a["insight"]))
	achievement_unlocked.emit(str(a["name"]), str(a["desc"]), " · ".join(parts))
	return true


func _check_achievements() -> void:
	if realm >= 1:
		_unlock("first_break")
	if combo >= 10:
		_unlock("combo10")
	if total_qi >= 1.0e4:
		_unlock("qi10k")
	if not cleared.is_empty():
		_unlock("first_clear")
	if disciples.size() >= 5:
		_unlock("five_disc")
	if realm >= 9:
		_unlock("ascend")


# ——— 存档 ———

func save_game() -> void:
	_last_time = Time.get_unix_time_from_system()
	if OS.get_environment("DSH_SHOWCASE") == "1":
		return
	var data := {
		"v": 2,
		"qi": qi, "total": total_qi, "play": play_time,
		"stones": stones, "stones_total": stones_total,
		"insight": insight, "realm": realm, "sub": sub, "floor": floor_num, "rebirths": rebirths,
		"ascended": ascended, "manor": manor,
		"kills": kills, "max_floor": max_floor,
		"levels": levels, "talents": talents, "disciples": disciples,
		"skill_levels": skill_levels, "auto_skill": auto_skill, "mercy": boss_mercy,
		"cleared": cleared, "achieved": achieved, "artifacts": artifacts, "legacy_atk": legacy_atk,
		"tt_progress": tt_progress, "life_boost": life_boost,
		"equipment": equipment, "inventory": inventory, "uid": _item_uid,
		"time": _last_time,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_last_time = Time.get_unix_time_from_system()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	qi = float(parsed.get("qi", 0.0))
	total_qi = float(parsed.get("total", qi))
	play_time = float(parsed.get("play", 0.0))
	stones = float(parsed.get("stones", 0.0))
	stones_total = float(parsed.get("stones_total", stones))
	insight = float(parsed.get("insight", 0.0))
	realm = int(parsed.get("realm", 0))
	sub = int(parsed.get("sub", 0))
	ascended = bool(parsed.get("ascended", false))
	var mn = parsed.get("manor", {})
	if typeof(mn) == TYPE_DICTIONARY:
		for k in manor.keys():
			manor[k] = int(mn.get(k, 0))
	floor_num = maxi(1, int(parsed.get("floor", 1)))
	rebirths = int(parsed.get("rebirths", 0))
	kills = int(parsed.get("kills", 0))
	max_floor = maxi(1, int(parsed.get("max_floor", floor_num)))
	_last_time = float(parsed.get("time", 0.0))

	var lv = parsed.get("levels", {})
	if typeof(lv) == TYPE_DICTIONARY:
		for k in levels.keys():
			levels[k] = int(lv.get(k, 0))
	var tl = parsed.get("talents", {})
	if typeof(tl) == TYPE_DICTIONARY:
		for k in talents.keys():
			talents[k] = int(tl.get(k, 0))
	var eq = parsed.get("equipment", {})
	if typeof(eq) == TYPE_DICTIONARY:
		for k in equipment.keys():
			var v = eq.get(k, {})
			equipment[k] = v if typeof(v) == TYPE_DICTIONARY else {}
	var inv = parsed.get("inventory", [])
	if typeof(inv) == TYPE_ARRAY:
		inventory.clear()
		for it in inv:
			if typeof(it) == TYPE_DICTIONARY:
				inventory.append(it)
	_item_uid = int(parsed.get("uid", inventory.size()))
	var sl = parsed.get("skill_levels", {})
	if typeof(sl) == TYPE_DICTIONARY:
		for k in skill_levels.keys():
			skill_levels[k] = int(sl.get(k, 1))
	auto_skill = bool(parsed.get("auto_skill", true))
	boss_mercy = int(parsed.get("mercy", 0))
	legacy_atk = float(parsed.get("legacy_atk", 0.0))
	life_boost = float(parsed.get("life_boost", 0.0))
	var tp = parsed.get("tt_progress", {})
	if typeof(tp) == TYPE_DICTIONARY:
		tt_progress.clear()
		for k in tp.keys():
			tt_progress[int(k)] = float(tp[k])
	var ar = parsed.get("artifacts", [])
	if typeof(ar) == TYPE_ARRAY:
		artifacts.clear()
		for v in ar:
			artifacts.append(int(v))
	var ac = parsed.get("achieved", [])
	if typeof(ac) == TYPE_ARRAY:
		achieved.clear()
		for v in ac:
			achieved.append(str(v))
	var cl = parsed.get("cleared", [])
	if typeof(cl) == TYPE_ARRAY:
		cleared.clear()
		for v in cl:
			cleared.append(int(v))
	var ds = parsed.get("disciples", [])
	if typeof(ds) == TYPE_ARRAY:
		disciples.clear()
		for d in ds:
			if typeof(d) == TYPE_DICTIONARY:
				disciples.append({
					"name": str(d.get("name", "无名")),
					"tier": int(d.get("tier", 0)),
					"mult": float(d.get("mult", 1.0)),
					"level": int(d.get("level", 1)),
					"title": str(d.get("title", "外门弟子")),
					"story": str(d.get("story", "")),
					"school": int(d.get("school", 0)),
					"gender": str(d.get("gender", "m")),
				})


func _apply_offline() -> void:
	if _last_time <= 0.0:
		return
	var dt := Time.get_unix_time_from_system() - _last_time
	if dt < 60.0:
		return
	var capped := minf(dt, OFFLINE_CAP)
	var eff := OFFLINE_RATE + 0.10 * float(talents["seal"]) + equip_bonus("offline") / 100.0
	var gain := rate() * capped * eff
	if gain <= 0.0:
		return
	qi += gain
	offline_gain.emit(gain, dt)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func _take_shot() -> void:
	if OS.get_environment("DSH_FREEZE") == "1":
		auto_skill = false
		set_process(false)
	if OS.get_environment("DSH_EVENT") == "1":
		await get_tree().create_timer(0.8).timeout
		_roll_event()
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DSH_SHOT"))
		get_tree().quit()
		return
	if OS.get_environment("DSH_ASCEND") != "":
		rebirths = 9
		realm = 9
		sub = 10
		ascend()
		realm = int(OS.get_environment("DSH_ASCEND"))
		sub = 3
		changed.emit()

	if OS.get_environment("DSH_TTBATTLE") != "":
		rebirths = 9
		realm = 9
		sub = 10
		total_qi = pow(10.0, 22)
		talents = {"dao": 6, "sword": 8, "seal": 3, "bond": 3, "stone": 3}
		start_tongtian(int(OS.get_environment("DSH_TTBATTLE")))
		_ui._switch(4)
		await get_tree().create_timer(0.8).timeout

	var tab_env := OS.get_environment("DSH_TAB")
	if tab_env != "" and int(tab_env) > 0:
		await get_tree().create_timer(0.6).timeout
		_ui._switch(int(tab_env))
		if OS.get_environment("DSH_FX") == "1" and int(tab_env) == 1:
			await get_tree().create_timer(0.5).timeout
			_ui.pages[1].show_fx()
			await get_tree().create_timer(0.12).timeout
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DSH_SHOT"))
		get_tree().quit()
		return
	if OS.get_environment("DSH_DETAIL") == "1":
		await get_tree().create_timer(0.6).timeout
		_ui._switch(2)
		await get_tree().create_timer(0.6).timeout
		_ui._show_disciple(0)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DSH_SHOT"))
		get_tree().quit()
		return
	if OS.get_environment("DSH_FREEZE") == "1":
		auto_skill = false
		set_process(false)
	if OS.get_environment("DSH_SHOT_BREAK") == "1":
		await get_tree().create_timer(1.0).timeout
		do_break()
		await get_tree().create_timer(0.32).timeout
	else:
		var delay := 2.5
		if OS.get_environment("DSH_SHOT_DELAY") != "":
			delay = float(OS.get_environment("DSH_SHOT_DELAY"))
		await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("DSH_SHOT"))
	get_tree().quit()
