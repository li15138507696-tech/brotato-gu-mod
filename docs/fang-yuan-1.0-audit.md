# 古月方源 1.0 项目审计

2026-11-15 本机检查：Steam `Brotato.exe` 的 FileVersion 为 1.2.0.3；本地恢复工程仍标 1.2.0.2，内置 ModLoader 源码标 6.3.0。当前模组通过静态 `.tres` 和 `mod_main.gd` 手动注册，正式包已能从 Steam 启动。恢复工程仅供 API 对照，运行结果以 Steam 实测为准。

本机 Workshop 中有 ContentLoader 6.2.3 ZIP，其清单声明依赖 Brotils，并只声明兼容 Brotato 1.1.13.1 / ModLoader 6.2.0；未找到本机 Brotils 包。因此本轮保持已经过实测的手动注册方式，避免引入不可验证的依赖。社区参考：[ContentLoader](https://github.com/BrotatoMods/Brotato-ContentLoader) 和 [Assassin 的角色、道具、武器注册入口](https://github.com/BrotatoMods/JuneFurrs-Assassin/blob/main/root/mods-unpacked/JuneFurrs-Assassin/mod_main.gd)。

本地实际资源类为 `CharacterData extends ItemData`、`WeaponData extends ItemParentData`、`ItemData extends ItemParentData`。原版角色基础生命为 10，角色效果以 `Effect` 资源放入 `effects`；拾取范围的实际键为 `pickup_range`，不是 `stat_pickup_range`。`RunData.add_stat` 接受原版属性键；`PlayerRunData.effects` 会随对局存档序列化。原版 `Main` 在波结束时调用 `RunData.on_wave_end()`，敌人 `died` 信号含击杀来源，Boss 类暴露 `is_elite`。角色死亡与结算以玩家 `die` 路径为准，春秋蝉必须在致死前处理。

现有方源资源 ID `character_ri_fang_yuan_proto` 已进入真实存档，本轮保留以兼容旧存档；“ri_fang_yuan”作为设计 ID。玩家确认保留五种开局蛊虫；角色版万我和现有红色万我武器并存，角色版在第 3／6／9／12／15 波结束后自动升至 I～V。未定义的“蛊方改良”从第一版炼道选项移除。原项目其他角色和武器均不重置。
