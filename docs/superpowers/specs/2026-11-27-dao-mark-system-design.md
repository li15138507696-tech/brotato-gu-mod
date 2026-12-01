# 古月方源全流派道痕系统设计文档（2026-11-27）

## 1. 设计目标与已确认决策
- **角色范围**：仅对古月方源（`STATE.is_fang_yuan(player_index)`）生效；原版角色及其他测试环境保持完全隔离与零干扰。
- **全流派纳管（11 道）**：
  - 原 8 道：`strength`（力道）、`sword`（剑道）、`flame`（炎道）、`ice`（冰道）、`lightning`（雷道）、`poison`（毒道）、`soul`（魂道）、`formation`（阵道）。
  - 本轮新增纳入：`water`（水道）、`earth`（土道）、`blood`（血道）。
  - **元素汇总 pool (`ELEMENT_PATHS`)**：经核对各 `.tres` 武器配置，水系全武器、土龙、血月均以 `stat_elemental_damage` 1.0 成长，因此 `flame / ice / lightning / poison / soul / water / earth / blood` 共 8 道统一先求和再以 `floor(sum * 0.2)` 同步至 `stat_elemental_damage`；`strength -> stat_melee_damage`、`sword -> stat_ranged_damage`、`formation -> stat_engineering`。
- **节奏前移（波末持蛊共鸣）**：第 1 波结束起，每当进入商店完成新波次时，按当前携带的同道武器与蛊虫数量统计权重，自动为最多前 2 条持蛊流派各沉淀 `+1`（权重 1~2）或 `+2`（权重 `>= 3`）点道痕。
- **同道增幅与异道互斥（专精极强、双修友好）**：
  - 同道增幅：`+0.6% / 点`（100 点满道痕即 `+60%` 独立流派伤害乘区）。
  - 异道宽容阈值：`OTHER_PATH_ALLOWANCE = 30`（每条异道前 `30` 点完全不触发互斥，方便搭配水甲、磐石甲、雷翼等跨流派辅助或触发“初窥”突破）。
  - 异道柔和衰减：所有非当前攻击流派超出 30 点的溢出部分合计 `other_excess = sum(max(0, marks[p] - 30))`，按 `-0.2% / 溢出点` 扣除专精乘区，保底系数 `0.65`：
    $$\text{multiplier} = \max\bigl(0.65,\; 1.0 + 0.006 \cdot M_{\text{target}} - 0.002 \cdot \sum_{p \neq \text{target}} \max(0, M_p - 30)\bigr)$$
  - 杀招反双算边界：正式杀招库继续由 [parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd) 独立结算 `dao_mark_bonus`，仅接入同款溢出冲突减益（`-0.002 * other_excess`，下限 `0.65`），保证单修或辅修不高于 30 点时数值 100% 兼容既有杀招探针。

## 2. 既有防坑红线
1. **存档键哈希恢复**：继续经 [fang_yuan_state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_state.gd) 的 `_saved_value` + `_restore_saved_state` 兼容 string key 与 `Keys.generate_hash()` 整型 key；旧存档缺失 `water/earth/blood` 键时无条件补 `0` 与 `[]`。
2. **属性差额增量同步**：`applied_stats` 记录实际写入 `RunData.add_stat` 的值，永不因反复调用或读档重复累加。
3. **只读预览隔离**：`get_status_snapshot()` 严禁改写 `RunData.effects`。
4. **运行时缩放不污染静态模板**：通过扩展 `"res://weapons/weapon.gd"` 在 `init_stats()` 修改实例 `current_stats.damage`（并同步 `_hitbox.damage`），绝不直接改写 `WeaponData.stats` 资源（避免存档膨胀或退出不恢复）。若武器带有 `"ri_giant_spirit"` 临时标记，中波刷新时跳过重算，交给巨灵杀招退出时统一 `init_stats(false)` 复位。
5. **不双重乘算**：`scenes/gu_combat.gd` 维持纯伤发接口，凡已由 `weapon.current_stats.damage` 派生的召唤/技能伤害不再二次乘算；仅非武器派生伤害（`earth/field.gd` 地刺、`water/tide_cast.gd` 怒涛回澜、`lightning/cast.gd` 雷桩、`mod_main.gd` 魂爆、`thunder_shield_weapon.gd` 反射高伤等）显式调用 `FANG_STATE.scale_damage(...)`。

## 3. 各流派 25 / 50 / 75 / 100 四阶质变规则
- **力道 `strength`**：`25` 白豕击退 +1；`50` 白豕虚影概率 +15%（持全力蛊则追加短程震波或更稳触发）；`75` 白豕残留力印跳数 3→4；`100` 白豕有 35% 概率并发双虚影冲锋。
- **剑道 `sword`**：`25` 飞剑/月光蛊攻距与弹速 +15%；`50` 月光蛊穿透 +1 暴击 +6%，飞剑返程命中沿途出微剑光；`75` 剑蛊每发额外 +1 飞剑且组合蓄力要求 3→2；`100` 飞剑首击必爆额外剑气斩（`slash.gd` + 45% 小范围溅射）。
- **炎道 `flame`**：`25` 燃烧附加伤害 +25% 且持续延至 5 跳；`50` 火蛇碰撞半径 42→56px 与射程 +20%；`75` 火蛇每 2 次射击齐射双叉炎蛇（±14°）；`100` 火蛇命中燃烧敌人引发 70px 焚天爆燃（50% 伤害）。
- **冰道 `ice`**（保留既有）：`25` 命中减速 20%/1s；`50` 冰刃 +1；`75` 12% 概率冰冻 1s；`100` 冰冻死亡 85px 碎冰爆。
- **雷道 `lightning`**（保留既有+补炸雷）：`25` 雷盾攻速 +10%、炸雷爆半径 +10%；`50` 雷盾连锁 +1；`75` 雷盾连锁暴击 +10%、炸雷暴击 +8%；`100` 雷盾 20% 概率再发一轮连锁、炸雷爆心 25% 概率引雷击链。
- **毒道 `poison`**：`25` 毒蛊跳伤基数 20%→25%（蔓延 10%→14%）；`50` 蔓延半径 100→135px、最大跳数 2→3；`75` 中毒目标附带 15% 缓慢减速，3 层爆裂附带 80px 毒雾溅射；`100` 叠层上限 3→4，且带毒敌人死亡立刻向最多 2 名邻敌散播毒囊。
- **魂道 `soul`**（保留既有）：`25` 魂兽 +10% 伤；`50` 持续 +20%；`75` 攻速 +15%；`100` 死亡 100px 魂爆。
- **水道 `water`**：`25` 水系缓慢由 20% 提升至 30%；`50` 水涌溅射目标数 3→5、螺旋水箭穿透 +1；`75` 三爪水龙范围与水甲冷却优化（水甲 9s→7.5s）；`100` 水甲激活期间每 0.85s 自动发射水涌弹，怒涛回澜冷却 12s→9.5s。
- **土道 `earth`**：`25` 磐石石甲持续 3.5s→4.5s、护甲 +10→+14；`50` 泥泞泥沼持续 3s→4s、作用半径 110→140px；`75` 土龙冲击波宽 55→68px 与射程 +15%，地刺组合冷却 16s→12s；`100` 石甲每次结束散去时在身周爆发一圈 125px 磐石碎刺震击。
- **血道 `blood`**：`25` 血月流血由 4 跳增至 5 跳且跳伤 0.5→0.65；`50` 血月穿透 +1、流血触发时微幅回复/窃取概率 +4%；`75` 带流血或死于流血的敌人爆炸（75px 猩红血爆造成 60% 伤害）；`100` 血月每 3 发射出双弦血月。
- **阵道 `formation`**：保留 `stat_engineering` 转化与界面完整展示，预留未来阵道武器突破槽位。
