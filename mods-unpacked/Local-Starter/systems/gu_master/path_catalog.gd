extends Reference

const PATHS = [
	"strength", "sword", "flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "formation",
	"heaven", "time", "space", "luck", "rule", "human", "metal", "wood", "wind", "light", "dark", "qi", "sound",
	"star", "cloud", "dream", "bone", "blade", "shadow", "phantom", "moon", "transformation", "enslavement",
	"refinement", "wisdom", "food", "theft"
]
const ELEMENT_PATHS = ["flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "star", "light", "moon"]
const GROUP_ORDER = ["combat_weapons", "supreme_laws", "nature_mystic", "craft_command"]
const PATH_GROUPS = {
	"combat_weapons": ["strength", "sword", "flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "blade", "bone"],
	"supreme_laws": ["formation", "heaven", "time", "space", "luck", "rule", "human"],
	"nature_mystic": ["metal", "wood", "wind", "light", "dark", "qi", "sound", "star", "cloud", "moon", "shadow", "phantom", "dream"],
	"craft_command": ["transformation", "enslavement", "refinement", "wisdom", "food", "theft"]
}
const GROUP_NAMES = {
	"combat_weapons": "兵伐攻杀", "supreme_laws": "天地法则", "nature_mystic": "五行幽微", "craft_command": "御道百艺"
}
const GROUP_NAMES_EN = {
	"combat_weapons": "Martial Paths", "supreme_laws": "Heavenly Laws", "nature_mystic": "Nature and Mysteries", "craft_command": "Craft and Command"
}
const ALL_STAT_KEYS = [
	"stat_max_hp", "stat_armor", "stat_crit_chance", "stat_luck", "stat_attack_speed", "stat_elemental_damage",
	"stat_hp_regeneration", "stat_lifesteal", "stat_melee_damage", "stat_percent_damage", "stat_dodge", "stat_engineering",
	"stat_range", "stat_ranged_damage", "stat_speed", "stat_harvesting", "xp_gain", "consumable_heal", "pickup_range",
	"structure_attack_speed", "items_price"
]
const ALL_EFFECT_KEYS = ["bonus_crit_damage", "free_rerolls"]

const BREAKTHROUGH_EFFECTS = {
	"flame": {
		25: ["火海双蛟杀可升至Ⅱ级：伤害系数 +25%。火道灼烧每跳伤害 +25%，由4跳增至5跳。", "Fire Sea Twin Dragons may reach II (damage coefficient +25%). Flame burning deals 25% more damage per tick and ticks five times instead of four."],
		50: ["火海双蛟杀可升至Ⅲ级：范围 +25%。火蛇蛊射程 +20%，命中半径由42增至56。", "Fire Sea Twin Dragons may reach III (radius +25%). Fire Snake travels 20% farther and its hit radius increases from 42 to 56."],
		75: ["火海双蛟杀可升至Ⅳ级：持续时间 +25%。火蛇蛊每两次施放分出两条火蛇，各造成75%伤害。", "Fire Sea Twin Dragons may reach IV (duration +25%). Every second Fire Snake cast adds two branches that each deal 75% damage."],
		100: ["火蛇蛊命中引发火焰爆发，对75范围内最多4个额外敌人造成50%伤害。", "Fire Snake hits trigger a nova that deals 50% damage to up to four other enemies within 75 px."]
	},
	"strength": {
		25: ["白豕蛊击退 +1", "White Boar knockback +1"],
		50: ["白豕蛊兽影触发率 +15个百分点；装备全力以赴蛊时，兽影射程和速度 +15%。万我虚影伤害 +15%。", "White Boar phantom chance +15 percentage points. With All-Out Effort equipped, phantom range and speed +15%. Myriad Self phantom damage +15%."],
		75: ["白豕蛊兽影残影多造成1次伤害；万我虚影攻击速度 +15%。", "White Boar phantom residue deals one extra damage tick. Myriad Self phantoms attack 15% faster."],
		100: ["白豕蛊召出兽影时有35%概率追加一只；万我虚影命中引发冲击波。", "White Boar has a 35% chance to spawn an extra phantom when it spawns one. Myriad Self phantom hits trigger a shockwave."]
	},
	"sword": {
		25: ["剑蛊攻击范围和飞剑速度 +15%。", "Sword Gu range and flying sword speed +15%."],
		50: ["剑蛊回程命中显示剑斩。", "Returning Sword Gu hits show a slash."],
		75: ["剑蛊多放出一把基础飞剑，剑道组合从3次蓄力降至2次。", "Sword Gu launches one extra base flying sword and primes its combo in two charges instead of three."],
		100: ["每把飞剑首次命中对65范围内最多3个额外敌人造成45%伤害。", "Each flying sword's first hit splashes 45% damage to up to three other enemies within 65 px."]
	},
	"ice": {
		25: ["冰刃命中减速20%，持续1秒", "Ice Blade slows by 20% for 1 second"],
		50: ["冰刃数量 +1", "Ice Blade count +1"],
		75: ["冰刃命中有12%概率冰冻1秒", "Ice Blade has 12% chance to freeze for 1 second"],
		100: ["冰冻敌人死亡产生冰晶爆炸", "Frozen enemies burst into ice on death"]
	},
	"lightning": {
		25: ["雷盾攻击速度 +10%；炸雷蛊爆炸范围 +15%。", "Thunder Shield attack speed +10%. Thunder Burst explosion radius +15%."],
		50: ["雷盾连锁目标 +1", "Thunder Shield chain targets +1"],
		75: ["雷盾连锁暴击率 +10个百分点；炸雷蛊暴击率 +8个百分点，命中仍存活的敌人追加20%电击伤害。", "Thunder Shield chain crit chance +10 percentage points. Thunder Burst gains +8 percentage points of crit chance and deals an extra 20% shock damage to targets that survive the hit."],
		100: ["雷盾有20%概率追加一轮连锁；炸雷蛊爆炸有30%概率电击220范围内最多2个敌人。", "Thunder Shield has a 20% chance to repeat its chain. Thunder Burst explosions have a 30% chance to zap up to two enemies within 220 px."]
	},
	"poison": {
		25: ["毒伤每跳的基础系数提高至初染25%、传染14%。", "Base poison damage per tick rises to 25% of weapon damage on initial targets and 14% on infected neighbors."],
		50: ["毒传染范围提高至135，最多传递3次。", "Poison spreads within 135 px and can travel up to three hops."],
		75: ["毒伤使敌人减速15%，持续1秒；三层起的毒爆对80范围内最多4个额外敌人溅射45%伤害。", "Poison ticks slow by 15% for one second. Bursts at three or more stacks splash 45% damage to up to four other enemies within 80 px."],
		100: ["中毒层数上限提高至4层；中毒敌人死亡时最多传染2个附近敌人。", "Poison stacks up to four times. Infected enemies can spread poison to up to two nearby enemies on death."]
	},
	"soul": {
		25: ["魂兽伤害 +10%", "Soul ally damage +10%"],
		50: ["魂兽持续时间 +20%", "Soul ally duration +20%"],
		75: ["魂兽攻击速度 +15%", "Soul ally attack speed +15%"],
		100: ["魂兽死亡产生魂爆", "Soul allies explode on death"]
	},
	"water": {
		25: ["水道命中施加的减速由20%提高至30%。", "Water hits that apply slow now slow by 30%, up from 20%."],
		50: ["水涌蛊溅射上限由3提高至5，半径由100提高至130；螺旋水箭蛊穿透 +1。", "Water Surge splashes up to five targets within 130 px. Spiral Water Arrow piercing +1."],
		75: ["三爪水龙蛊横扫范围 +15%，角度判定拓宽；水甲冷却降至7.5秒。", "Three-Clawed Water Dragon sweeps 15% farther with a wider hit angle. Water Armor cooldown drops to 7.5 seconds."],
		100: ["怒涛回澜冷却降至9.5秒；水甲生效时每0.85秒向340范围内最近敌人发射水涌。", "Tide cooldown drops to 9.5 seconds. While active, Water Armor fires a surge at the nearest enemy within 340 px every 0.85 seconds."]
	},
	"earth": {
		25: ["磐石蛊提供14点护甲，持续4.5秒。", "Stone Armor grants 14 armor for 4.5 seconds."],
		50: ["泥泞蛊持续4秒，泥沼半径扩大至140。", "Mud lasts 4 seconds and covers a 140 px radius."],
		75: ["土龙蛊射程 +15%，命中半宽扩大至68；首次命中震击65范围内最多3个额外敌人，造成40%伤害。大地根冷却降至12秒。", "Earth Dragon gains 15% range and a 68 px hit half-width. Its first hit deals a 40% tremor to up to three other enemies within 65 px. Earth Roots cooldown drops to 12 seconds."],
		100: ["战斗中磐石蛊自然到期触发碎石地震，伤害并击退125范围内敌人。", "When Stone Armor expires in combat, Stone Shatter Quake damages and knocks back enemies within 125 px."]
	},
	"blood": {
		25: ["血月蛊流血由4跳增至5跳，每跳伤害系数由35%提高至65%。", "Blood Moon bleed ticks five times instead of four. Each tick deals 65% of the hit damage, up from 35%."],
		50: ["血月蛊弹体宽度 +25%，穿透 +1，暴击率 +5个百分点；流血伤害可触发吸血。", "Blood Moon gains 25% crescent width, one pierce, and +5 percentage points of crit chance. Bleed can trigger life steal."],
		75: ["流血敌人死亡时血爆，对75范围内最多4个敌人造成125%单跳流血伤害。", "Bleeding enemies burst on death, dealing 125% of one bleed tick to up to four enemies within 75 px."],
		100: ["血月蛊每第三次射击追加一发血月。", "Every third Blood Moon shot launches a second crescent."]
	},
	"formation": {
		25: ["阵眼初立：攻击速度 +12，身周显现旋转阵纹。", "Formation Core: Gain +12 attack speed and a rotating array sigil."],
		50: ["多蛊成阵：每种已修或装备流派提供 3% 临时全伤（上限 18%），每 2.5 秒震退 130 范围内的敌人。", "Linked Array: Each cultivated or equipped path grants 3% temporary damage (up to 18%). Knock back enemies within 130 px every 2.5 seconds."],
		75: ["四象困敌阵：每 4 秒在最近敌人处布下持续 2 秒、半径 160 的阵法，每 0.5 秒造成工程学加成伤害和 25% 减速。至少 3 道时，互斥化解 +10%。", "Four Symbols Array: Every 4 seconds, place a 160 px array at the nearest enemy for 2 seconds. Every 0.5 seconds it deals Engineering-scaled damage and slows by 25%. At 3 or more distinct paths, gain 10% conflict mitigation."],
		100: ["万象混元大阵：阵法每 0.75 秒雷击阵内最多 4 敌，伤害受工程学加成。至少 4 道时，互斥化解升至 18%。", "Myriad Array: Every 0.75 seconds, array lightning strikes up to four enemies inside, scaling with Engineering. At 4 or more distinct paths, conflict mitigation rises to 18%."]
	},
	"heaven": {
		25: ["天意垂青：每波前 6 秒，全伤 +10%，移速 +8%。", "Heaven's Favor: Gain +10% damage and +8% speed for the first 6 seconds of each wave."],
		50: ["损余补缺：护甲 +2、闪避 +4%，全局异道互斥化解 +10%。", "Heaven's Balance: Gain +2 armor, +4% dodge and 10% global conflict mitigation."],
		75: ["凡雷劫罚：每 6.5 秒以天雷劈击视野内当前生命最高的敌人，造成基于自身最大生命的真实伤害。", "Mortal Tribulation: Every 6.5 seconds, strike the visible enemy with the most current HP for true damage based on your max HP."],
		100: ["天道平衡：互斥化解升至 22%。每波进店为道痕最低的未满已修流派补 2 痕，所有已修流派熟练度 +3。", "Heavenly Equilibrium: Conflict mitigation rises to 22%. On entering each new shop, give 2 marks to the lowest nonzero uncapped path and +3 proficiency to each cultivated path."]
	},
	"time": {
		25: ["光阴促流：攻击速度 +8%；每 8 秒获得持续 2 秒的攻速和移速各 +15%。", "Quickened Time: Gain +8% attack speed. Every 8 seconds, gain +15% attack speed and speed for 2 seconds."],
		50: ["延光惜时：流派运行冷却流速 +12%，枯竭恢复计时流速 +20%。", "Stretched Time: Path cooldowns run 12% faster and essence depletion recovery runs 20% faster."],
		75: ["寸阴耗寿：每 5 秒扩散半径 210 的时间环，敌人减速 25% 持续 3 秒，并每秒承受基于最大生命的真实伤害。", "Stolen Lifespan: Every 5 seconds, a 210 px ring slows enemies by 25% for 3 seconds and deals max-HP-based true damage each second."],
		100: ["光阴骤急：加速间隔缩至 5.5 秒，触发时被动冷却减少 1 秒。每波生命首次跌破 30% 时全场时滞 2.2 秒。", "Time Surge: Acceleration triggers every 5.5 seconds and reduces passive cooldowns by 1 second. The first time HP falls below 30% each wave, slow all enemies for 2.2 seconds."]
	},
	"space": {
		25: ["疆域延展：攻击范围 +18，拾取范围 +25。", "Expanded Domain: Gain +18 range and +25 pickup range."],
		50: ["远距空间裂隙：主武器命中 220 范围外的敌人时，追加实伤 18% 的无视护甲伤害。", "Distant Rift: Primary weapon hits beyond 220 px deal an extra 18% of effective hit damage, ignoring armor."],
		75: ["定仙游闪步：闪避或每隔 10 秒震退 150 范围内的敌人，并在 1.2 秒内获得移速 +15%、闪避 +10%。", "Void Step: On dodge or every 10 seconds, knock back enemies within 150 px and gain +15% speed and +10% dodge for 1.2 seconds."],
		100: ["宇界折跃：主攻击命中有 25% 概率折射到目标 135 范围内最近的另一敌人，造成实伤 50% 的伤害，受长线道痕加成。", "Spatial Fold: Primary hits have a 25% chance to arc to the nearest other enemy within 135 px of the target, dealing 50% of effective hit damage with long-term mark scaling."]
	},
	"luck": {
		25: ["察运化吉：每 15 点幸运提供 2% 临时暴击率，上限 12%。", "Fortune Reading: Gain 2% temporary crit chance per 15 luck, up to 12%."],
		50: ["连运聚财：击杀有 12% 概率额外掉落 1 元石，每波上限为 20 加当前波数。", "Fortune's Bounty: Kills have a 12% chance to grant 1 material, capped at 20 plus the wave number per wave."],
		75: ["鸿运金光：暴击有 25% 概率造成幸运加成的金光伤害，金光有 15% 概率恢复 1 生命。触发间隔至少 0.8 秒。", "Golden Fortune: Critical hits have a 25% chance to burst for Luck-scaled damage, with a 15% chance to heal 1 HP. Triggers at most once per 0.8 seconds."],
		100: ["鸿运齐天：入场和每隔 5 秒有 30% 概率凝聚鸿运护盾。每波首次挡下攻击时获得 12 元石。", "Fortune Rivaling Heaven: On entry and every 5 seconds, roll a 30% chance to gain Fortune protection. Its first block each wave grants 12 materials."]
	},
	"rule": {
		25: ["一二定律：每第 5 次非派生命中追加实伤 35% 的真实伤害，受长线道痕加成。", "Rule of Five: Every fifth primary hit adds true damage equal to 35% of effective hit damage, with long-term mark scaling."],
		50: ["强权压制：非派生攻击生命高于 75% 的敌人时，追加实伤 20% 的真实伤害。", "Suppression: Primary hits against enemies above 75% HP add true damage equal to 20% of effective hit damage."],
		75: ["规避大忌：非致死直击超过最大生命 45% 时，回补超出部分（冷却 8 秒）。战中的负向临时属性减半。", "Limit of Harm: Heal the portion of a nonlethal direct hit exceeding 45% of max HP, on an 8-second cooldown. Negative temporary stats are halved during combat."],
		100: ["律令重演：每累计 10 次主攻击暴击或非派生武器命中，重演实伤 80% 的无视护甲斩击。", "Edict Replayed: Every 10 primary crits or direct weapon hits replay an armor-ignoring strike for 80% of effective hit damage."]
	},
	"human": {
		25: ["众志成城：生命低于 60% 时，全伤 +15%、攻速 +12%。", "United Will: Below 60% HP, gain +15% damage and +12% attack speed."],
		50: ["人道底蕴：每波战后首次进店，获得 12 元石和永久最大生命 +1。", "Human Legacy: On entering the shop after each wave, gain 12 materials and +1 permanent max HP."],
		75: ["百折不挠：受到实伤后 2 秒内吸血 +8%，并向 120 范围内敌人爆发基于自身最大生命的冲击。", "Unyielding: After taking damage, gain +8% life steal for 2 seconds and blast enemies within 120 px for damage based on max HP."],
		100: ["人道大兴：生命低于 35% 时，暴击率 +18%、闪避 +12%，每 0.5 秒恢复 1 生命。", "Human Flourishing: Below 35% HP, gain +18% crit chance, +12% dodge and heal 1 HP every 0.5 seconds."]
	},
	"metal": {
		25: ["锋金反震：受到未闪避的近战或碰撞伤害时，向攻击者反弹受护甲加成的伤害。", "Metal Rebound: Return Armor-scaled damage to the attacker after an undodged melee or contact hit."],
		50: ["破甲重创：护甲 +2，命中精英和首领追加实伤 18% 的无视护甲伤害。", "Armor Break: Gain +2 armor. Hits on elites and bosses add armor-ignoring damage equal to 18% of effective hit damage."],
		75: ["站定铸甲：停步超过 0.8 秒后，护甲 +6、暴击率 +6%，反震可溅射 100 范围内最多 3 敌。", "Forged Stand: After standing still for 0.8 seconds, gain +6 armor and +6% crit chance. Rebounds splash up to three enemies within 100 px."],
		100: ["百炼精金：战中护甲 +4，非致死受击后回补最多 3 生命；主武器命中追加实伤 25% 的无视护甲伤害。", "Tempered Gold: Gain +4 armor in combat and recover up to 3 HP after a nonlethal hit. Primary weapon hits add armor-ignoring damage equal to 25% of effective hit damage."]
	},
	"wood": {
		25: ["青木润生：水果治疗 +2，生命再生 +2。", "Verdant Growth: Gain +2 consumable healing and +2 HP regeneration."],
		50: ["藤蔓木灵波：每 5 秒扩散半径 150 的木灵波，造成生命再生加成伤害，并减速 20% 持续 1.5 秒。", "Verdant Wave: Every 5 seconds, a 150 px pulse deals HP Regeneration-scaled damage and slows enemies by 20% for 1.5 seconds."],
		75: ["草木皆兵：拾取治疗水果或触发原版回血时，本波全伤 +2%（上限 24%）。满血时吃水果有 20% 概率永久最大生命 +1，每波最多 3 次。", "Verdant Host: Healing fruit and native healing add 2% damage for the wave, up to 24%. Picking up fruit while already at full HP has a 20% chance to grant +1 permanent max HP, up to three times per wave."],
		100: ["青帝长春：每秒恢复 1 生命。非致死一击损失超过当前生命 30% 时，回补该次伤害的 35%，并获得 2 秒护甲 +6（冷却 6 秒）。", "Everlasting Spring: Heal 1 HP per second. Nonlethal hits exceeding 30% of current HP refund 35% of damage taken and grant +6 armor for 2 seconds, on a 6-second cooldown."]
	},
	"wind": {
		25: ["乘风灵动：闪避 +5%、移速 +6%；持续移动超过 0.4 秒时，攻速 +10%。", "Wind Rider: Gain +5% dodge and +6% speed. Moving for more than 0.4 seconds grants +10% attack speed."],
		50: ["旋风御敌：闪避时以半径 145 的烈风击退敌人并造成移速加成伤害。", "Defensive Cyclone: Dodging knocks back enemies within 145 px and deals Speed-scaled damage."],
		75: ["风势助威：战中每 10 点移速提供全伤 +4%，上限 28%。", "Gathering Gale: Gain +4% damage per 10 speed in combat, up to 28%."],
		100: ["八面天风：移动时每 1.1 秒向最近敌人发出风刃，穿透并伤害至多 4 敌，伤害受移速加成。", "Eight Winds: While moving, fire a Speed-scaled wind blade at the nearest enemy every 1.1 seconds. It pierces up to four enemies."]
	},
	"light": {
		25: ["圣光晕染：每 5 秒绽放半径 170 的光晕，减速 20% 持续 1.5 秒。", "Sacred Halo: Every 5 seconds, emit a 170 px halo that slows enemies by 20% for 1.5 seconds."],
		50: ["净光炽伤：非派生攻击命中减速或燃烧的敌人时，追加实伤 15% 的光伤。", "Cleansing Light: Primary hits on slowed or burning enemies add light damage equal to 15% of effective hit damage."],
		75: ["致盲炫辉：光晕半径升至 240，爆发造成元素加成伤害和持续 0.6 秒的 80% 减速。", "Blinding Radiance: Halo radius rises to 240 px. The burst deals Elemental-scaled damage and slows by 80% for 0.6 seconds."],
		100: ["大光明普照：暴击率 +8%，光晕冷却降至 3.5 秒，每次恢复 1 生命，每波最多恢复 10 点。", "Great Illumination: Gain +8% crit chance. Halo cooldown falls to 3.5 seconds and each burst heals 1 HP, up to 10 per wave."]
	},
	"dark": {
		25: ["暗影斩杀：暴击率 +5%。非派生攻击命中生命低于 40% 的敌人时，追加实伤 22% 的真实伤害。", "Shadow Execute: Gain +5% crit chance. Primary hits on enemies below 40% HP deal extra true damage equal to 22% of effective hit damage."],
		50: ["幽暗暴戾：暴击伤害倍率 +0.25。", "Dark Ferocity: Gain +0.25 to the critical damage multiplier."],
		75: ["影蚀爆裂：每击杀 6 敌蓄印，下次非派生命中引爆目标已损生命 12% 的真实伤害。", "Shadow Erosion: After six kills, the next primary hit detonates the mark for true damage equal to 12% of the target's missing HP, subject to damage limits."],
		100: ["永夜蛰伏：每波前 6 秒和每次闪避后 2 秒，暴击率 +40%、闪避 +15%。", "Eternal Night: Gain +40% crit chance and +15% dodge for the first 6 seconds of each wave and for 2 seconds after dodging."]
	},
	"qi": {
		25: ["气墙斥力：每 4 秒释放半径 140 的气墙，击退敌人并造成护甲加成伤害。", "Repelling Qi Wall: Every 4 seconds, knock back enemies within 140 px and deal Armor-scaled damage."],
		50: ["护体玄气壁：气壁就绪时护甲 +12。未闪避的受击会震退 140 范围内敌人，气壁随后冷却 5 秒。", "Protective Qi Wall: Gain +12 armor while the wall is ready. An undodged hit repels enemies within 140 px and starts a 5-second cooldown."],
		75: ["气涌加速：气波每命中或击退一敌，获得持续 3 秒的攻速 +2%，可叠至 +20%。", "Qi Acceleration: Each enemy struck or repelled by a qi wave grants +2% attack speed for 3 seconds, up to +20%."],
		100: ["浩然一气：气波半径增至 215，同时清除范围内的敌方弹幕。", "Boundless Qi: Qi waves expand to 215 px and clear enemy projectiles within the radius."]
	},
	"sound": {
		25: ["青金音波：攻速 +8%。每累计 8 次非派生命中，向最近敌人发出元素加成音波。", "Golden Soundwave: Gain +8% attack speed. Every eight primary hits emit an Elemental-scaled wave toward the nearest enemy."],
		50: ["余音绕梁：音波可穿透最多 3 敌，并减速 65% 持续 0.35 秒。", "Lingering Echo: Waves pierce up to three enemies and slow them by 65% for 0.35 seconds."],
		75: ["战歌共鸣：释放音波后 3 秒内，全伤 +12%、移速 +8%。", "Battle Hymn: After a soundwave, gain +12% damage and +8% speed for 3 seconds."],
		100: ["天地神韵：每第 3 次音波化作半径 285 的大音潮，最多伤害 12 敌，伤害受元素加成。", "Heavenly Chorus: Every third wave becomes a 285 px crescendo dealing Elemental-scaled damage to up to 12 enemies."]
	},
	"star": {
		25: ["天外星芒：每 3.5 秒劈击 380 范围内的随机敌人，造成元素加成伤害。", "Falling Starlight: Every 3.5 seconds, strike a random enemy within 380 px for Elemental-scaled damage."],
		50: ["星标引爆：星芒标记敌人 4 秒，非派生命中被标记的敌人时追加星屑伤害。", "Star Mark: Starlight marks enemies for 4 seconds. Primary hits on marked enemies add a burst of stardust damage."],
		75: ["三星连珠：星芒可同时打击 3 个目标。击杀带星标敌人返还 1 秒星芒冷却。", "Three-Star Alignment: Starlight strikes three distinct targets. Killing a marked enemy refunds 1 second of starlight cooldown."],
		100: ["周天星陨：每 9 秒在最密集的敌群中心降下半径 165 的星柱，造成元素加成范围伤害。", "Starfall: Every 9 seconds, summon a 165 px star pillar at the densest enemy cluster for Elemental-scaled area damage."]
	},
	"cloud": {
		25: ["踏云留雾：闪避 +6%。移动时每 3 秒留下持续 3.5 秒、半径 115 的云迹，减速踏入的敌人 22%。", "Cloud Trail: Gain +6% dodge. While moving, leave a 115 px trail every 3 seconds that lasts 3.5 seconds and slows enemies by 22%."],
		50: ["云气化伤：战中护甲 +4，非致死受击回复该次掉血的 8%。闪避恢复 1 生命，冷却 3 秒。", "Cloud Cushion: Gain +4 armor in combat and heal 8% of damage from nonlethal hits. Dodging heals 1 HP on a 3-second cooldown."],
		75: ["青云直上：连续 3 秒未受实伤时，移速 +15%、全伤 +12%。", "Cloud Ascent: After 3 seconds without taking damage, gain +15% speed and +12% damage."],
		100: ["九重云障：单次受伤超过生命 25% 时释放 185 范围云障，清除敌方弹幕并减速 45% 持续 2.5 秒（冷却 8 秒）。", "Cloud Barrier: A hit exceeding 25% HP releases a 185 px barrier that clears enemy projectiles and slows by 45% for 2.5 seconds, on an 8-second cooldown."]
	},
	"dream": {
		25: ["浅梦迷离：每 4 秒使附近 2 个随机敌人入梦，减速 50% 持续 1.5 秒。", "Shallow Dream: Every 4 seconds, dreambind two nearby random enemies, slowing them by 50% for 1.5 seconds."],
		50: ["梦境解石：每波战后进店时，随机为一条未满流派增加 1 痕。梦道达到 100 痕时增加 2 痕。", "Dream Insight: On each new shop visit, grant 1 mark to a random uncapped path, or 2 at 100 Dream marks."],
		75: ["梦刺真实：非派生攻击命中入梦敌人时，追加实伤 18% 的无视护甲伤害。", "Dream Pierce: Primary hits on dreambound enemies add armor-ignoring damage equal to 18% of effective hit damage."],
		100: ["红尘大梦：每 9 秒展开半径 260 的梦域，清除敌方弹幕并让普通敌人停滞 1.3 秒、精英和首领停滞 0.65 秒。梦域消散时造成真实伤害。", "Mortal Dream: Every 9 seconds, open a 260 px dream field that clears enemy projectiles, freezes normal enemies for 1.3 seconds and elites and bosses for 0.65 seconds, and bursts for true damage on collapse."]
	},
	"bone": {
		25: ["白骨盾：每击杀 15 名敌人凝聚 1 层骨盾，可抵挡一次受击，最多持有 2 层。", "Bone Shield: Every 15 kills grants a shield that blocks one hit. Hold up to two shields."],
		50: ["骨刺反击：骨盾挡下攻击时向四周发射 6 根穿刺骨刺，伤害受护甲加成。", "Bone Counter: When a bone shield blocks a hit, fire six piercing spikes that scale with Armor."],
		75: ["白骨枪林：每 5 秒向前后发射穿刺骨枪，伤害受近战伤害加成。", "Bone Spear Volley: Every 5 seconds, fire piercing spears forward and backward, scaling with melee damage."],
		100: ["万骨魔躯：骨盾上限增至 4；持有骨盾时，暴击率 +10%、吸血 +3%。", "Myriad Bone Body: Hold up to four bone shields. While any remain, gain +10% crit chance and +3% life steal."]
	},
	"blade": {
		25: ["蓄刀聚势：非派生武器命中或击杀叠加刀势，至多 10 层。每层近战伤害 +1、攻速 +2%，3.5 秒未叠则衰减。", "Blade Momentum: Primary weapon hits and kills grant up to 10 stacks, each worth +1 melee damage and +2% attack speed. Stacks decay after 3.5 seconds without a gain."],
		50: ["劈甲裂伤：非派生暴击追加实伤 25% 的无视护甲伤害。命中精英或首领施加 1.5 秒破甲易伤，后续非派生攻击追加 12% 裂伤。", "Armor Cleave: Primary crits add armor-ignoring damage equal to 25% of effective hit damage. Hits on elites or bosses expose them for 1.5 seconds, adding 12% damage to follow-up primary hits."],
		75: ["血刃断虹：每第 6 次非派生命中发出 165 范围刀芒，伤害前方扇形内至多 6 敌，受近战伤害加成。", "Crimson Cleave: Every sixth primary hit sends a cleave up to 165 px forward, damaging up to six enemies in a cone with melee scaling."],
		100: ["刀意凌霄：刀势上限升至 18。满层时，下次暴击或刀芒击杀刷新刀芒计数，并引发 130 范围的等伤害刀气爆。", "Skyward Blade: Momentum caps at 18. At full stacks, the next crit or cleave kill resets the cleave counter and triggers an equal-damage burst within 130 px."]
	},
	"shadow": {
		25: ["影随形：每 4.5 秒在身后留下持续 2.5 秒的黑影，刺伤靠近的敌人并减速 20%。", "Following Shadow: Every 4.5 seconds, leave a shadow behind for 2.5 seconds that stabs and slows nearby enemies by 20%."],
		50: ["背刺潜袭：非派生攻击命中背对玩家、减速或停滞的敌人时，追加实伤 20% 的真实伤害。", "Backstab: Primary hits against enemies facing away, slowed, or in stasis add true damage equal to 20% of effective hit damage."],
		75: ["无双影袭：闪避或在黑影附近击杀时，召唤掠影袭击最近敌人，伤害受全伤加成。", "Shadow Rush: Dodging or killing near a shadow sends a shade after the nearest enemy for damage that scales with Damage %."],
		100: ["分影代劫：每波开场获得黑影替身。其耗尽后每隔 18 秒或首次跌破 50% 生命时可补充，每波最多凝聚 2 次。替身挡击后震退并伤害 150 范围内的敌人。", "Shadow Substitute: Begin each wave with a substitute. When spent, it can reform after 18 seconds or on first falling below 50% HP, up to two formations per wave. A block damages and knocks back enemies within 150 px."]
	},
	"phantom": {
		25: ["由实化虚：每 8 秒虚化 2 秒，期间闪避 +15%、移速 +12%。", "Phasing: Every 8 seconds, phase for 2 seconds and gain +15% dodge and +12% speed."],
		50: ["透甲虚击：虚化期间及结束后 2 秒内，非派生命中追加实伤 20% 的无视护甲伤害。", "Phase Strike: While phased and for 2 seconds afterward, primary hits add armor-ignoring damage equal to 20% of effective hit damage."],
		75: ["穿身散灵：虚化时擦过敌人会震伤 85 范围内的敌人，伤害受最大生命加成，对同一敌人间隔至少 0.8 秒。", "Phase Shock: Passing close to an enemy while phased deals max-HP-scaled damage within 85 px, at most once per enemy every 0.8 seconds."],
		100: ["虚实莫测：退出虚化或生命低于 40% 时，有 40% 概率获得 1 层相位虚护，冷却 12 秒。", "Phase Guard: On leaving phase or when below 40% HP, roll a 40% chance for one layer of protection, on a 12-second cooldown."]
	},
	"moon": {
		25: ["月相初轮：每 4 秒轮换月相，新月移速 +10%，弦月暴击率 +8%，满月全伤 +15%。月光蛊的月刃飞行速度 +15%。", "Lunar Cycle: Rotate phases every 4 seconds. New moon grants +10% speed, quarter moon +8% crit chance, and full moon +15% damage. Moonlight Gu projectiles fly 15% faster."],
		50: ["月华清辉：进入满月时释放半径 220 的月环，击退敌人并造成元素加成伤害。月光蛊穿透 +2（武器和弹体各 +1），暴击率 +6 个百分点。", "Full Moon Halo: Entering full moon releases a 220 px ring that knocks back enemies and deals Elemental-scaled damage. Moonlight Gu gains two pierces (one from the weapon and one from the projectile) and +6 percentage points of crit chance."],
		75: ["月影重刃：弦月和满月期间，每 4 次非派生攻击向最近敌人射出穿透月刃，伤害受元素和远程伤害加成。", "Crescent Strike: During quarter and full moon, every four primary attacks launch a piercing crescent at the nearest enemy, scaling with elemental and ranged damage."],
		100: ["古月同辉：装备任意阶月光蛊时，满月额外齐射 4 道弯月刃，每 10 点月道痕额外强化齐射。月光蛊的月刃命中时对 65 范围内敌人溅射 35% 伤害。", "Ancient Moonlight: With any tier of Moonlight Gu equipped, full moon fires four extra crescents. Each 10 Moon marks strengthens the volley. Moonlight Gu projectile hits splash 35% damage within 65 px."]
	},
	"transformation": {
		25: ["化形强身：每条达到 10 痕的流派提供最大生命 +1、移速 +1%；其他流派计算互斥时可抵扣至多 35 点变化道痕。", "Body Shaping: Each path with at least 10 marks grants +1 max HP and +1% speed. Up to 35 Transformation marks are ignored when calculating other paths' conflict."],
		50: ["诸道兼通：每两条达到 10 痕的流派提供近战、远程和元素伤害各 +1，模拟抵扣上限升至 70。", "Many Forms: Every two paths with at least 10 marks grant +1 melee, ranged and elemental damage. The simulation cap rises to 70 marks."],
		75: ["蛮荒三变：每 6 秒轮换熊罴护甲 +8、猎豹攻速 +15%、神隼闪避 +10% 三态，抵扣上限升至 120。", "Three Wild Forms: Every 6 seconds, cycle bear (+8 armor), leopard (+15% attack speed) and falcon (+10% dodge). The simulation cap rises to 120 marks."],
		100: ["万化归身：三态同时生效，近战、远程和元素伤害最低补到三者最高值的 45%。抵扣上限为 200，每超出 100 痕 4 点再加 1。变化道本身豁免非变化主修或最高参照道痕的 30%。", "Unity of Forms: All three forms stay active. Raise melee, ranged and elemental damage to at least 45% of the highest of the three. The cap is 200 plus 1 per four marks above 100. Transformation ignores 30% of the non-Transformation main path's marks, or the highest other path's marks if no such main path is set."]
	},
	"enslavement": {
		25: ["御兽训奴：构造物攻速 +15%。进场召唤 1 具青铜战奴，每 0.7 秒冲撞最近敌人，伤害受工程学加成。", "Bronze Thrall: Gain +15% structure attack speed. Summon a thrall on entry that rams the nearest enemy every 0.7 seconds for Engineering-scaled damage."],
		50: ["百战护主：战奴、攻击炮台或魂兽在场时，护甲 +5，非致死受击回补掉血的 12%。", "Guardian Host: While a thrall, attacking turret or soul ally is active, gain +5 armor and recover 12% of damage from nonlethal hits."],
		75: ["千军御敌：战奴增至 3 具，战奴、攻击炮台或魂兽命中有 10% 概率恢复 1 生命，间隔至少 1 秒。", "Army of Thralls: Field three thralls. Hits by thralls, attacking turrets or soul allies have a 10% chance to heal 1 HP, at most once per second."],
		100: ["百兽统领：每个活跃战奴、攻击炮台或魂兽提供全伤 +3%（上限 30%）。每 10 秒战奴狂暴 3 秒，冲撞冷却减半。", "Master of Beasts: Each active thrall, attacking turret or soul ally grants +3% damage, up to 30%. Every 10 seconds, thralls rage for 3 seconds and ram twice as often."]
	},
	"refinement": {
		25: ["百炼精研：商品折价增加 6 个百分点，计入总折价上限；每波新进商店获得 1 次免费刷新。", "Refinement Study: Gain 6 more percentage points of item discount within the cap and one free reroll on each new shop visit."],
		50: ["炼蛊回馈：合成或升炼武器返还 15 元石，战中返还在下次进店领取。刻痕、归流和参悟的元石费用打 8 折。", "Refinement Rebate: Weapon combinations and refinement upgrades refund 15 materials. In-combat refunds arrive at the shop. Engraving, convergence and insight cost 20% fewer materials."],
		75: ["拆解增盈：拆解多给 1 份同档核心材料；炼蛊熟练度达到宗师时，成功率 +5 个百分点、下限提高至 30%。", "Salvage Mastery: Dismantling yields one extra core material of the same tier. At grandmaster Refinement proficiency, gain 5 percentage points of success chance and a 30% minimum."],
		100: ["天元宝鼎：总折价上限升至 40%。每波进店获得余额 8% 的利息，最多 45 元石。刻痕、归流和参悟的元石费用打 6.5 折。", "Heavenly Crucible: The item discount cap rises to 40%. On each new shop visit, earn 8% interest on held materials, capped at 45. Engraving, convergence and insight cost 35% fewer materials."]
	},
	"wisdom": {
		25: ["念如星河：经验获取 +15%，暴击伤害倍率 +0.15。", "River of Thought: Gain +15% XP and +0.15 to the critical damage multiplier."],
		50: ["灵犀升级震：升级时释放半径 200 的星念震波，伤害随波数增长，并获得 8 元石。", "Level-Up Insight: Leveling releases a 200 px shockwave that scales with wave number and grants 8 materials."],
		75: ["百念齐思：模组被动、阵法和杀招冷却流速 +15%，与宙道相加。暴击使周期特性计时减少 0.4 秒，触发间隔至少 0.25 秒。", "Parallel Thoughts: Mod passives, formations and killer moves cool down 15% faster, stacking additively with Time. Crits shave 0.4 seconds off periodic trait timers, at most once per 0.25 seconds."],
		100: ["算无遗策：每波前 3 次杀招最终伤害乘以 1.25。每 4 秒标记一名精英或最高血量敌人，非派生命中追加实伤 25% 的真实伤害，标记持续 4 秒。", "Perfect Calculation: The first three killer moves each wave deal 1.25 times final damage. Every 4 seconds, expose an elite or the highest-HP enemy for 4 seconds. Primary hits on it add 25% of effective hit damage as true damage."]
	},
	"food": {
		25: ["甘露饮酿：水果治疗 +2。战中拾取治疗水果有 25% 概率获得 2 元石，携带酒虫的自然回元速率 +15%。", "Sweet Dew: Gain +2 fruit healing. Healing fruit picked up in combat has a 25% chance to grant 2 materials. Equipped Liquor Worms boost natural essence recovery by an additional 15%."],
		50: ["以食养窍：击败精英多获 1 凡材，击败首领多获 1 灵材。成功炼制或升阶酒虫时获得 3 食道痕。", "Nourished Aperture: Elites drop one extra mortal material and bosses one extra spirit material. Crafting or upgrading a Liquor Worm grants 3 Food marks."],
		75: ["杀伐酿痕：每击杀 40 敌，在波末为主修或已修流派酿出 2 痕，每波至多 4 痕。", "Brewed Marks: Every 40 kills brews 2 marks for the main or an already cultivated path at wave end, up to 4 marks per wave."],
		100: ["饕餮吞天：战中拾取水果前已满血时，永久最大生命 +1，每波上限 5。过波真元自然沉淀乘以 1.10。", "Heavenly Appetite: Picking up fruit while already at full HP in combat grants +1 permanent max HP, up to five per wave. Wave-end natural essence settlement is multiplied by 1.10."]
	},
	"theft": {
		25: ["探囊取物：非派生暴击击杀或命中精英时，有 12% 概率窃得 1 元石，每波上限为 20 加两倍波数。", "Light Fingers: Primary critical kills or hits on elites have a 12% chance to steal 1 material, capped at 20 plus twice the wave number per wave."],
		50: ["顺手牵羊：收获 +8，每波新进商店获得 1 次免费刷新。", "Opportunist: Gain +8 harvesting and one free reroll on each new shop visit."],
		75: ["盗力窃速：每 4 秒窃取 280 范围内最近敌人的精力，使其减速 20% 持续 2 秒，并使自身本波全伤 +4%（最多 +24%）。", "Stolen Vigor: Every 4 seconds, slow the nearest enemy within 280 px by 20% for 2 seconds and gain +4% damage for the wave, up to +24%."],
		100: ["偷天换日：商品折价再加 8 个百分点，计入总上限。击杀精英或首领额外获 18 或 45 元石，每波首次额外为主修或偷道窃得 2 或 4 痕。", "Steal the Heavens: Gain 8 more percentage points of item discount within the cap. Elite and boss kills grant 18 and 45 extra materials respectively. The first such kill each wave steals 2 or 4 marks for the main or Theft path."]
	}
}
