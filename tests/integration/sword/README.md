# 剑道集成验证

正式资源位于 `mods-unpacked/Local-Starter/paths/sword/`。入口为
`register.gd` 的 `register_content(item_set)` 和 `create_runtime()`。
注册器只添加持久资源并连接各级升级；主入口负责哈希、解锁、缓存和池初始化。
`ProgressData.add_unlocked_by_default()` 会生成各资源哈希。

剑蛊四级使用稳定 ID `weapon_ri_sword_gu_1` 至 `weapon_ri_sword_gu_4`，
共同武器族 ID 为 `weapon_ri_sword_gu`。砺锋蛊和归鞘蛊分别为
`item_ri_sword_sharpener` 和 `item_ri_sword_scabbard`，均为蓝色且限一件。
两件辅助道具的名称和效果是游戏适配，不声明为原著配方。

每件武器单独蓄势；三轮完整归剑后下一轮自动产生 3/6/9/12 实体剑，
去程总基础伤害按普通一轮的 1.5 倍分配，整数余数逐剑分摊。
归途可再次伤害目标。暂停时飞剑与蓄势保持冻结，恢复后继续；移除辅助道具立即清除
蓄势并取消进行中的强化剑阵。敌人死亡信号清除对应命中和锁定状态，
避免对象池复用时继承上一只敌人的状态。

在工作区运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/sword/run.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/sword/run.ps1 -Lifecycle
```

脚本在 `tools/sword-integration-<随机标识>` 内建立临时诊断 zip 和独立
APPDATA/LOCALAPPDATA，使用已有测试种子，不写正式发布包或日常存档。
所有进程使用 Dummy 音频驱动，并由探针静音主音轨。若主入口已经注册剑道，
诊断包只注入探针；否则诊断包临时注入注册、哈希和运行节点。

2026-11-23 实测：

- controlled：`tools/sword-integration-241e037081154977bd96690b42b1f0d3/appdata/Brotato/sword-controlled.txt`，
  `RESULT failures=0`。覆盖两道具原生购买、限购及属性，独立剑、目标选择、
  品质数量、三轮蓄势、伤害预算、移除、暂停保留蓄势与恢复强化剑阵、
  死亡、敌人对象池复用。
- Lifecycle：`tools/sword-integration-bd6a2449344143e988d4a5f4d78c9149/appdata/Brotato/`，
  save 和 restore 两阶段均 `RESULT failures=0`。商店实际购买两把白剑并通过
  商店合成为蓝剑；新进程恢复蓝剑、场景、统计资源、下一级链接和两个道具。

边界：战斗测试是受控注入与手动驱动实体，不是完整自然对局或视觉验收；
道具移除通过原生 `RunData.remove_item` 测试，未证明商店存在物品出售入口。
日志在 ModLoader 初始化阶段另有一次 `Can't call non-static function 'duplicate'
in script`，以及进程退出资源警告；尚未定位，不能据此宣称完整集成无错误。
