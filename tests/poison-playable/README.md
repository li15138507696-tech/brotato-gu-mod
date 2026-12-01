# 播毒、传毒、收毒：隔离试玩

双击 `start-visible.cmd`，战斗中 F7 向 300 游戏单位内最近的合格敌人播毒，F8 收割当前施放中已成熟的感染。再次按 F7 会开始新的一次感染，F8 作用于最近一次成功播毒；旧感染会在到期后清理。可见试玩使用隔离存档及诊断包，并请求 Dummy 音频驱动、静音主总线。

测试参数：每个载体感染 0.7 秒后，至多向 100 单位内最近的一个未访问敌人传染；最多传两跳、不重复刷新。感染 1.5 秒成熟，8 秒过期。收割只排队按感染跳数依次触发当时成熟的载体，每个仅一次、间隔 0.18 秒；未成熟者保留，未感染者不受影响。初始破裂固定伤害 12，传染载体各 6；调用原生伤害接口并使用施放者 player_index。排除魅惑敌人、树和非敌人；无正式数值或配方。

复现：

```
powershell -ExecutionPolicy Bypass -File tests/poison-playable/run.ps1 -Mode controlled
powershell -ExecutionPolicy Bypass -File tests/poison-playable/run.ps1 -Mode natural -Label final
```

受控试验使用人工布置目标；自然试验使用正常刷怪，不生成或传送目标，自动等待附近自然敌人聚集后触发 F7/F8。两种自动试验为了观察效果，**仅在隔离运行中**移除原有武器、暂停原有杀招管理器并清除已存在的火海/冰刃特效。可见试玩不执行这些隔离步骤。自然最终试验记录了两次传染和三次分别为 12、6、6 的原生伤害；这只是一次短时正例，并不证明所有敌人、长时间运行或多人场景。

`dist/poison-playable/controlled/` 与 `dist/poison-playable/natural-final/` 各包含真实游戏帧编码的 GIF、静帧和事件追踪；采帧约 50ms，负载下 GIF 速度不保证精确。拥挤目标可能遮挡毒囊。游戏会写入隔离的存档副本，未使用日常存档。自动测试请求 Dummy 驱动并确认 MASTER_MUTED，Steam 初始化失败后以无 Steam 模式继续。
