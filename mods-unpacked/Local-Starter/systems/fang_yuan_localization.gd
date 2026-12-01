extends Reference

const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const PATH_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd")

const PATH_NAMES = {
	"strength": "力道", "sword": "剑道", "flame": "炎道", "ice": "冰道", "lightning": "雷道",
	"poison": "毒道", "soul": "魂道", "water": "水道", "earth": "土道", "blood": "血道",
	"formation": "阵道", "heaven": "天道", "time": "宙道", "space": "宇道", "luck": "运道",
	"rule": "律道", "human": "人道", "metal": "金道", "wood": "木道", "wind": "风道",
	"light": "光道", "dark": "暗道", "qi": "气道", "sound": "音道", "star": "星道",
	"cloud": "云道", "dream": "梦道", "bone": "骨道", "blade": "刀道", "shadow": "影道",
	"phantom": "虚道", "moon": "月道", "transformation": "变化道", "enslavement": "奴道",
	"refinement": "炼道", "wisdom": "智道", "food": "食道", "theft": "偷道"
}
const PATH_NAMES_EN = {
	"strength": "Strength", "sword": "Sword", "flame": "Flame", "ice": "Ice", "lightning": "Lightning",
	"poison": "Poison", "soul": "Soul", "water": "Water", "earth": "Earth", "blood": "Blood",
	"formation": "Formation", "heaven": "Heaven", "time": "Time", "space": "Space", "luck": "Luck",
	"rule": "Rule", "human": "Human", "metal": "Metal", "wood": "Wood", "wind": "Wind",
	"light": "Light", "dark": "Dark", "qi": "Qi", "sound": "Sound", "star": "Star",
	"cloud": "Cloud", "dream": "Dream", "bone": "Bone", "blade": "Blade", "shadow": "Shadow",
	"phantom": "Phantom", "moon": "Moon", "transformation": "Transformation", "enslavement": "Enslavement",
	"refinement": "Refinement", "wisdom": "Wisdom", "food": "Food", "theft": "Theft"
}


static func path_name(path: String, english: bool) -> String:
	return str((PATH_NAMES_EN if english else PATH_NAMES).get(path, path))


static func group_name(group_id: String, english: bool) -> String:
	return str((PATH_CATALOG.GROUP_NAMES_EN if english else PATH_CATALOG.GROUP_NAMES).get(group_id, group_id))


static func is_english() -> bool:
	return TranslationServer.get_locale().begins_with("en")


static func aptitude_name(grade: String) -> String:
	return TranslationServer.translate(CULTIVATION.GRADE_LABELS.get(grade, "尚未开窍"))


static func register() -> void:
	var english = Translation.new()
	english.locale = "en"
	var chinese = Translation.new()
	chinese.locale = "zh"
	var messages = {
		"质变解锁：%s": "Breakthrough unlocked: %s",
		"【%s · %d 道痕 · 质变 %d/4】": "[%s · %d Dao marks · Breakthroughs %d/4]",
		"[已激活]": "[Active]", "[需 %d]": "[Need %d]",
		"目标流派：%s": "Target path: %s", "来源流派：%s": "Source path: %s",
		"定向刻痕 · 20 元石 + 2 凡材 · +10 道痕（每波一次）": "Engrave · 20 stones + 2 mortal materials · +10 marks (once per wave)",
		"定向刻痕 · %d 元石 + 2 凡材 · +10 道痕（每波一次）": "Engrave · %d stones + 2 mortal materials · +10 marks (once per wave)",
		"异道归流 · 24 元石 + 1 凡材 · 提取至多 15，转化 80%（每波一次）": "Converge · 24 stones + 1 mortal material · extract up to 15, convert 80% (once per wave)",
		"异道归流 · %d 元石 + 1 凡材 · 提取至多 15，转化 80%%（每波一次）": "Converge · %d stones + 1 mortal material · extract up to 15, convert 80%% (once per wave)",
		"定向刻痕：%s +%d 道痕。": "Engraved: %s +%d Dao marks.",
		"异道归流：%s -%d，%s +%d 道痕。": "Converged: %s -%d, %s +%d Dao marks.",
		"机缘参悟（每波 3 席，限择 1）": "Dao Insight Offers (3 per wave, choose 1)",
		"参悟 · %s · %d 元石 + 1 凡材 · +%d 痕": "Insight · %s · %d stones + 1 mortal · +%d marks",
		"参悟 · %s · 首悟 +%d 痕 +15 熟练 · %d 元石 + 1 凡材": "Insight · %s · First +%d marks +15 prof · %d stones + 1 mortal",
		"机缘参悟：%s +%d 道痕。": "Dao Insight: %s +%d Dao marks.",
		"本波已参悟": "Insight claimed this wave",
		"设为主修": "Set Main Path",
		"取消主修锁定": "Unlock Main Path",
		"已锁定主修：%s": "Main path locked: %s",
		"已解除主修锁定。": "Main path lock cleared.",
		"主修（已锁）": "Main (Locked)",
		"设为归流来源": "Set as Source",
		"选中流派：%s · %d / 1000 痕 · 特性倍率 ×%.2f": "Selected: %s · %d / 1000 marks · Trait Power ×%.2f",
		"流派境界：%s（%.1f） · 净倍率 ×%.2f（同道 +%.1f%% / 互斥 −%.1f%%）": "Attainment: %s (%.1f) · Net ×%.2f (Same +%.1f%% / Conflict −%.1f%%)",
		"其余 %d 道：0 痕": "Other %d paths: 0 marks",
		"其余 %d 道：未入门": "Other %d paths: 0 proficiency",
		"催动耗元：%.0f 真元": "Essence cost: %.0f",
		"催动耗元：0 真元（未开窍或非方源）": "Essence cost: 0 (not awakened or not Fang Yuan)",
		"初入修行随机开窍（十绝／甲／乙／丙／丁），依一至五转积蓄真元破境；实战催蛊累积流派熟练与道痕，同道相辅、异道互斥，流派境界可化解互斥并缩减杀招冷却。独立杀招由已核实凡蛊自动解锁，不占武器槽。": "Awaken with a random aptitude (Extreme, A, B, C, or D). Accumulate primeval essence and break through ranks one to five. Using Gu in battle builds path proficiency and Dao marks. Aligned paths reinforce one another, and conflicting paths interfere. Higher attainment eases conflicts and reduces killer move cooldowns. Verified mortal Gu automatically unlock independent killer moves without using weapon slots.",
		"十绝体": "Extreme Physique",
		"甲等": "Grade A",
		"乙等": "Grade B",
		"丙等": "Grade C",
		"丁等": "Grade D",
		"传承（兼容）": "Legacy",
		"尚未开窍": "Not yet awakened",
		"开窍大典 · %s": "Aperture Awakening · %s",
		"开窍大典 · 十绝觉醒": "Aperture Awakening · Extreme Physique",
		"一转青铜真元上限 %.0f / 1000": "Rank 1 bronze essence capacity %.0f / 1000",
		"一转青铜真元上限 1000（十成满盈）": "Rank 1 bronze essence capacity 1000 (full capacity)",
		"先天赐予%s道痕 +120、熟练度 +120（准大师）。": "Innate %s Dao marks +120 and proficiency +120 (Quasi-Master).",
		"每波空窍压力 +8，尽快大破转可清零压力。": "Aperture pressure rises by 8 each wave. A rank breakthrough clears it.",
		"真元海丰盈，可连续催蛊，破转亦较容易。": "An abundant essence sea supports sustained Gu use and easier breakthroughs.",
		"真元海充足，兼顾催蛊频率与破转成功率。": "A plentiful essence sea supports frequent Gu use and good breakthrough odds.",
		"真元储量有限，持续催蛊时宜留意消耗。": "Essence reserves are limited. Watch your consumption when using Gu continuously.",
		"真元海较浅，可用碎石补元，稳壁辅助破转。": "A shallow essence sea benefits from stone absorption and stabilization before a breakthrough.",
		"踏入仙途": "Begin Cultivation",
		"催蛊消耗真元，战斗中按 R 碎石补元。进入商店后积蓄修为、冲壁破转。": "Using Gu consumes primeval essence. Press R during combat to absorb a stone and replenish it. Build cultivation progress and attempt breakthroughs in the shop.",
		"破境悟道 · 第%d转悟得真元妙法": "Breakthrough Insight · Rank %d Essence Arts",
		"继续修行": "Continue Cultivating",
		"已习得所有真元妙法。": "You have learned every essence art.",
		"空窍修行": "Aperture Cultivation",
		"空窍破境": "Breakthrough",
		"道痕脉络": "Dao Marks",
		"流派境界": "Path Attainment",
		"炼蛊台": "Gu Refinery",
		"元石 %d | 凡材 %d | 灵材 %d | 珍材 %d | 炼道境界（%s） · 成功率 +%.0f%% | 炉火保底 +%.0f%%": "Primeval stones %d | Mortal %d | Spirit %d | Rare %d | Refinement attainment (%s) · Success +%.0f%% | Furnace pity +%.0f%%",
		"蛊材：凡材 %d · 灵材 %d · 珍材 %d": "Gu materials: Mortal %d · Spirit %d · Rare %d",
		"炼道境界 · %.1f · %s（成功 %d / 失败 %d）": "Refinement attainment · %.1f · %s (%d successes / %d failures)",
		"凡材": "Mortal material",
		"灵材": "Spirit material",
		"珍材": "Rare material",
		"酒虫与舍利蛊": "Liquor Worms and Relic Gu",
		"酒虫": "Liquor Worm",
		"七香酒虫": "Seven Fragrances Liquor Worm",
		"九眼酒虫": "Nine Eyes Liquor Worm",
		"酒魂虫": "Liquor Soul Worm",
		"炼制·酒虫": "Refine · Liquor Worm",
		"升炼·四味酒虫": "Upgrade · Four Flavors Liquor Worm",
		"升炼·七香酒虫": "Upgrade · Seven Fragrances Liquor Worm",
		"升炼·九眼酒虫": "Upgrade · Nine Eyes Liquor Worm",
		"推演·五转酒魂虫": "Devise · Rank 5 Liquor Soul Worm",
		"当前酒虫：%s": "Current Liquor Worm: %s",
		"酒虫已达五转": "Liquor Worm is rank 5",
		"酒虫精炼生效": "Liquor Worm refinement active",
		"酒虫精炼失效": "Liquor Worm refinement inactive",
		" · 酒虫待升炼": " · Upgrade Liquor Worm",
		"四味酒虫": "Four Flavors Liquor Worm",
		"四味酒虫 · 三转解锁": "Four Flavors Liquor Worm · Unlocks at Rank 3",
		"本波已炼成酒虫": "Liquor Worm already refined this wave",
		" · 酒虫 +%d阶": " · Liquor Worm +%d stages",
		"青铜舍利蛊": "Bronze Relic Gu",
		"赤铁舍利蛊": "Red Iron Relic Gu",
		"白银舍利蛊": "White Silver Relic Gu",
		"黄金舍利蛊": "Gold Relic Gu",
		"紫晶舍利蛊": "Purple Crystal Relic Gu",
		"巅峰无法使用舍利蛊": "Relic Gu cannot be used at peak stage",
		"资质炼蛊": "Aptitude Refinement",
		"资质蕴华蛊": "Aptitude Enrichment Gu",
		"血颅夺资术": "Blood Skull Aptitude Seizure",
		"十绝体无法提升资质": "Extreme Physiques cannot raise aptitude",
		"已达资质升炼上限": "Aptitude refinement limit reached",
		"蛊虫升炼与拆解": "Upgrade and Dismantle Equipped Gu",
		"一转青铜": "Rank 1 Bronze",
		"二转赤铁": "Rank 2 Red Iron",
		"三转白银": "Rank 3 White Silver",
		"四转黄金": "Rank 4 Gold",
		"五转紫晶": "Rank 5 Purple Crystal",
		"二转赤铁升炼": "Refine to Rank 2 Red Iron",
		"三转白银升炼": "Refine to Rank 3 White Silver",
		"四转黄金升炼": "Refine to Rank 4 Gold",
		"五转紫晶升炼": "Refine to Rank 5 Purple Crystal",
		"已完成五转紫晶升炼": "Rank 5 Purple Crystal refinement complete",
		"此蛊无法继续升炼": "No further refinement available for this Gu",
		"【五转紫晶升炼】基础威能大幅提升，按五转蛊结算真元消耗。": "[Rank 5 Purple Crystal Refinement] Greatly increases base power and uses Rank 5 essence costs.",
		"本局五转升炼蛊虫 %d": "Gu refined to Rank 5 this run: %d",
		"拆蛊化材：%s": "Dismantle for %s",
		"拆蛊所得：%s": "Materials recovered: %s",
		"至少保留一只蛊虫": "Keep at least one equipped Gu",
		"商队采买 · 剩余 %d/2": "Caravan Purchases · %d/2 remaining",
		"商队购得：%s": "Bought from caravan: %s",
		"%s · 第 %d 波解锁": "%s · Unlocks on wave %d",
		"%s ×1 · %d 元石": "%s ×1 · %d primeval stones",
		"%s · %d 元石 · %s · 成功率 %.1f%%": "%s · %d primeval stones · %s · %.1f%% success",
		"炼蛊失败将提高炉火保底，并损伤下波开局真元。": "Failed refinement increases furnace pity and reduces starting essence next wave.",
		"%s：成功。": "%s: Succeeded.",
		"%s：失败。炉火保底提高，下波开局真元受损。": "%s: Failed. Furnace pity increased, and starting essence will be reduced next wave.",
		"炼蛊反噬：开局真元受损": "Refinement backlash: starting essence reduced",
		"自动碎石": "Auto-absorb stones",
		"返回商店": "Return to Shop",
		"冲壁破转": "Attempt Breakthrough",
		"破转成功。": "Breakthrough succeeded.",
		"破转失败，本次保底 +25%。": "Breakthrough failed. Success chance bonus +25%.",
		"修为 %.1f / %.0f · 当前金币 %d": "Progress %.1f / %.0f · Materials %d",
		"静坐吐纳 · 免费（%d/1）": "Meditate · Free (%d/1)",
		"元石冲壁 · %d 金（%d/2）": "Stone Push · %d materials (%d/2)",
		"元石稳壁 · %d 金（%d/2）": "Stabilize · %d materials (%d/2)",
		"破转成功率 %.1f%% · 保底 +%.0f%% · 稳壁 +%.0f%%": "Success %.1f%% · Failure bonus +%.0f%% · Stabilization +%.0f%%",
		"巅峰满修为可破转。失败后修为退至 60%，保底 +25%，十绝压力 +10；每次尝试消耗稳壁加成。": "Fill the progress bar at peak stage to attempt a breakthrough. Failure lowers progress to 60%, adds 25 points to success chance and adds 10 pressure for Extreme Physiques. Each attempt consumes stabilization.",
		"传承模式 · 保留旧档道痕及其倍率。": "Legacy mode · Dao marks and their multipliers carry over from this save.",
		"空窍压力 %.0f": "Aperture pressure %.0f",
		"无": "None",
		"资质 · %s": "Aptitude · %s",
		"%s · %s · %s真元": "%s · %s · %s Essence",
		"本转真元色阶：初阶%s → 中阶%s → 高阶%s → 巅峰%s": "Essence colors at this rank: Initial %s → Middle %s → Upper %s → Peak %s",
		"准大宗师": "Quasi-Great Grandmaster",
		"准无上大宗师": "Quasi-Supreme Grandmaster",
		"无上大宗师": "Supreme Grandmaster",
		"真元 %.0f / %.0f · 精纯度 ×%.2f": "Essence %.0f / %.0f · Purity ×%.2f",
		"破境悟道 · %s": "Breakthrough insights · %s",
		"主修流派 · %s": "Main path · %s",
		"当前转数熟练度上限 %.0f": "Proficiency cap at this rank %.0f",
		"省元 %.0f%% · 暴击 +%.0f%% · 杀招冷却缩减 %.0f%% · 互斥化解 %.0f%%": "Essence savings %.0f%% · Crit +%.0f%% · Killer move cooldown reduction %.0f%% · Conflict mitigation %.0f%%",
		"总道痕 %d": "Total Dao marks %d",
		"同道 +%.1f%% / 异道互斥 −%.1f%%": "Alignment +%.1f%% / Conflict −%.1f%%",
		"玩家 %d": "Player %d",
		"通关": "Victory",
		"本局结束": "Run ended",
		"结束波次 %d": "Final wave %d",
		"本局杀招": "Killer moves",
		"至尊仙胎体可同时修行八道；第3／6／9／12波结束后依次解锁春秋蝉、炼道推演、食道成长、万我。春秋蝉整局最多保命5次，每波最多1次，每次恢复50%生命并获得3秒无敌。万我解锁即为Ⅴ级，每秒召出一道分身，持续18秒，无数量上限。": "Sovereign Immortal Body cultivates eight paths. After waves 3/6/9/12 unlock Spring Autumn Cicada, Refinement, Food Path and Myriad Self. Spring Autumn Cicada prevents death up to five times per run and once per wave, restoring 50% health and granting 3 seconds of invulnerability. Myriad Self unlocks at rank V: one clone per second, lasting 18 seconds, with no count limit.",
		"古月方源": "Fang Yuan",
		"月光蛊": "Moonlight Gu",
		"月光蛊（原型）": "Moonlight Gu",
		"白豕蛊": "White Boar Gu",
		"白豕蛊（原型）": "White Boar Gu",
		"冰刃蛊": "Ice Blade Gu",
		"冰刃蛊（原型）": "Ice Blade Gu",
		"血月蛊": "Blood Moon Gu",
		"血月蛊（原型）": "Blood Moon Gu",
		"雷盾蛊": "Thunder Shield Gu",
		"雷盾蛊（原型）": "Thunder Shield Gu",
		"万我（杀招·原创装备化）": "Myriad Self (Weapon Adaptation)",
		"全力以赴蛊": "All-Out Effort Gu",
		"全力以赴蛊（原型）": "All-Out Effort Gu",
		"魂兽令": "Soul Beast Command",
		"魂兽令（原创战斗表现）": "Soul Beast Command",
		"至尊仙胎体可同时修行八道；第3／6／9／12波后依次解锁角色版万我、炼道推演、食道成长、春秋蝉。": "Sovereign Immortal Body grows across eight paths. After waves 3, 6, 9 and 12, unlock character Myriad Self, Refinement, Food Path and Spring Autumn Cicada.",
		"持有兽力蛊时，每次兽力攻击必定唤出兽力虚影。": "While holding a beast strength Gu, every beast strength attack creates a phantom.",
		"击杀可魅惑的普通敌人后，必定召出同种友军魂影；生命值为原怪的40%，持续8秒，数量无上限。": "Killing a charmable normal enemy always summons an allied soul of the same type. It has 40% of the original health, lasts 8 seconds and has no limit.",
		"发射血色月牙；命中后每0.25秒造成一次流血伤害，共4次。": "Fires a blood crescent. A hit causes four bleeding ticks, one every 0.25 seconds.",
		"周身冰刃旋转，每0.2秒对范围内敌人和树木造成元素伤害。": "Orbiting ice blades deal elemental damage to nearby enemies and trees every 0.2 seconds.",
		"约每0.25秒召出一道力道虚影；每只留场3秒、可重复攻击，最多同时存在12只。单次命中造成武器伤害的50%。": "Summons one strength phantom about every 0.25 seconds. Each lasts 3 seconds and can attack repeatedly; up to 12 may exist at once. Each hit deals 50% weapon damage.",
		"自动展开持续雷盾，按品质减伤25%／30%／35%／40%；受击时连锁反伤。": "Automatically raises a lasting lightning shield. Damage reduction by tier: 25%/30%/35%/40%. Taking a hit chains reflected damage.",
		"全道圆满 · 替代奖励": "All Dao paths complete",
		"诸道均已圆满，领取等量金币作为替代奖励。": "All paths are complete. Claim the same amount in gold.",
		"有效倍率：×%.2f（同道 +%d%% / 异道互斥 -%d%%）": "Effective ×%.2f (same path +%d%% / conflict -%d%%)",
		"下次突破 %d": "Next breakthrough %d",
		"近战伤害": "Melee Damage", "远程伤害": "Ranged Damage", "元素伤害": "Elemental Damage", "工程学": "Engineering",
		"炼道推演·选择强化": "Refinement: Choose an Upgrade", "食道成长·选择道痕": "Food Path: Choose Dao Marks",
		"击败精英或首领后，选择一道获得本局永久道痕。": "Choose one path to gain permanent Dao marks for this run.",
		"杀招推演": "Killer Move Insight", "攻域拓展": "Expanded Reach", "资源优化": "Resource Optimization", "蛊虫升炼": "Gu Refinement", "道痕补全": "Dao Mark Completion",
		"攻击速度 +8%": "Attack Speed +8%", "所有武器攻击范围 +10%": "All weapon ranges +10%", "商店商品价格 -10%": "Shop item prices -10%",
		"随机一件已装备武器基础伤害 +15%": "Random equipped weapon base damage +15%", "当前最高道痕 +10": "Highest current Dao path +10 marks"
	}
	for path in PATH_NAMES:
		messages[PATH_NAMES[path]] = path_name(path, true) + " Path"
	for group_id in PATH_CATALOG.GROUP_ORDER:
		messages[PATH_CATALOG.GROUP_NAMES[group_id]] = PATH_CATALOG.GROUP_NAMES_EN[group_id]
	for rank in CULTIVATION.ESSENCE_STAGE_NAMES:
		for stage in range(1, 5):
			messages[CULTIVATION.get_essence_color_name(rank, stage)] = CULTIVATION.get_essence_color_name(rank, stage, true)
	for source in messages:
		english.add_message(source, messages[source])
		chinese.add_message(source, source)
	TranslationServer.add_translation(english)
	TranslationServer.add_translation(chinese)
