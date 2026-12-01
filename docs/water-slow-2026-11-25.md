# 水道减速调查，2026-11-25

目标方案是水道成功伤害使敌人减速 20%，持续 2 秒，重复命中刷新，且不破坏其他来源的减速。目前尚未实现或交付该效果。

## 原生机制

`Unit.add_decaying_speed` 将减速累加到共用的 `decaying_bonus_speed`，并通过共用的 `_slow_hold_remaining` 保持负速度。保持期结束后原生机制逐渐恢复速度。冰刃风暴也使用这一接口。该接口没有暴露各来源独立的减速和持续时间，因此直接重复调用会叠加；直接清零或扣回整个共享槽也可能影响其他来源。`Unit.respawn` 没有显式重置这两个字段，复用和死亡时的处理需要专门验证。

水涌主目标和溅射、螺旋水箭、三爪水龙分别有独立伤害入口；应只在实际伤害大于零且目标仍符合条件时处理，并过滤树木、魅惑目标和失效对象。水甲不是攻击。

## 隔离测试证据

命令：`powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/water/run.ps1`。运行器使用隔离 APPDATA、Dummy 音频；测试探针将主音量静音。

日志：`C:\Users\ADMIN\AppData\Local\Temp\water-integration-c396dbf75cc04e7ab1d3372b60655de9\appdata\Brotato\water-integration.txt`。真实敌人的 `get_move_speed()` 在两次连续施加原生 20% 减速前后分别为 281、225、169，验证了原生调用会叠加。日志写出 `RESULT failures=0`，但游戏进程未能在 60 秒内退出，运行器强制结束并报告超时，因此不能将整条命令记为通过。

尚未验证独立水减速、重复刷新、过期、其他状态交互、暂停、对象池、各武器实际命中或视觉表现；也没有构建新交付包或录制 GIF。

## 继续调查：独立速度层与退出清理

`Unit.get_move_speed()` 将 `current_stats.speed`、`bonus_speed` 和 `decaying_bonus_speed` 相加；`Enemy.get_move_speed()` 再应用全局敌人时间系数。`bonus_speed` 也不适合直接登记可回收的水道贡献：冲锋行为会直接赋值，随后归零；部分敌人也直接覆盖它。水道效果若在覆盖后仍把自己的旧贡献加回，会产生额外加速。

水道 `register_content` 在主模组 `_ready` 中调用，晚于模组加载器处理启动时脚本扩展。隔离探针在同一 `_ready` 阶段检查到基础敌人场景已缓存；随后在战斗场景安装独立的 `Enemy.get_move_speed()` 扩展，已加载的基础敌人场景仍持有原脚本。故不能保证较晚安装的扩展覆盖所有敌人。要继续验证此路线，需要调查在 `mod_main.gd` 的 `_init` 中提前注册扩展并测试敌人子类；该文件不在本次授权的生产代码范围中，提前注册也不代表兼容性已证明。

测试运行器已在退出前先释放战斗场景。再次运行同一命令后，进程正常退出，退出码 0，日志 `RESULT failures=0`；其中实际速度为 260、208、156，并确认 `_ready` 时基础敌人场景已缓存、迟装扩展未改变已加载敌人场景。证据目录：`C:\Users\ADMIN\AppData\Local\Temp\water-integration-aecedb812fd94cbea4dd9d3935d3c533`。这些是原生机制和加载时序的测试，不是水道减速功能验收。

## 提前注册实验

经授权试验了启动时扩展。原版幼年霸王龙自行覆盖 `get_move_speed()`，不会调用父实现，因此需要单独处理。

标准 `ModLoaderMod.install_script_extension` 扩展 Unit 时，隔离游戏启动出现多个 GDScript 字节码类型和继承解析错误；扩展 Enemy 时，`ItemService` 因 Unit 与 Boss 的类型关系报错而无法加载。直接调用加载器的 `apply_extension` 避开自动重载，仍触发 Enemy 与 Boss 类型关系解析错误。对应证据目录分别为 `C:\Users\ADMIN\AppData\Local\Temp\water-integration-293f825c8fc34afc9b7851aa1a7f171b`、`C:\Users\ADMIN\AppData\Local\Temp\water-integration-0f66e3d3ee1049cd96d19323fee637c8`、`C:\Users\ADMIN\AppData\Local\Temp\water-integration-51e94d2287004b69bf1efeacd862ad70`，详细报错见各自 `appdata/Brotato/logs/godot.log`。所有启动试验均使用隔离存档、Dummy 音频和主音量静音。

试验中的生产挂钩和状态实现已移除，避免保留破坏启动的代码；以下记录为后续采用原版减速接口后的实现和验证。

## 最终方案：原版减速

用户随后明确接受原版叠加与衰减。水涌主命中与实际溅射伤害、螺旋水箭命中和水龙横扫造成正伤害后，对仍有效的敌人调用原版 `add_decaying_speed`：数值为当前基础速度的 20%（整数取整），保持参数为 2 秒。原版会叠加、按自身阈值削弱或限制额外减速，保持结束后逐渐衰减；速度并非一定在 2 秒整恢复，其他原生减速共享这一机制。没有更改基础速度属性或替换敌人脚本。

原版对象池测试发现，死亡后原生减速槽可能被复用的敌人继承。当前水道实现完全沿用此原版行为：死亡或魅惑时不会清空共享槽，其他来源的原生减速也不会被水道清除。魅惑之后的友军和复用的敌人因此可能暂时保留原生减速，随后遵循原版保持与衰减规则。水甲不参与攻击或减速。

运行 `powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/water/run.ps1`：隔离存档、Dummy 音频和主音量静音；日志记录三种攻击的实际伤害及移速变化、溅射、零伤害、重复叠加、冰减速交互、暂停、自然衰减、实际魅惑行为、对象池复用和英文文本。最新通过证据：`C:\Users\ADMIN\AppData\Local\Temp\water-integration-4d0a6f6e4ddd402a9004d0442bd1902f`。测试日志还包含加载器 `duplicate`、测试对象池及退出资源清理提示，不能把日志称为完全无错误。

中文和英文装备说明说明了保持后衰减及可叠加；原有水涌命中水花沿用，未新增持续减速视觉。没有生成或伪造实机 GIF。

前一测试包的干净包启动检查在隔离、主音量为零及 Dummy 音频条件下观察到模组注册，15 秒后按测试设计主动停止进程；证据：`C:\Users\ADMIN\AppData\Local\Temp\water-clean-c0d826589a414a399f6974e692d5e7c8`。

最新交付目录：`D:\daima\steam\dist\water-slow-20261125-203342-709`。干净 ZIP 的 SHA-256 为 `BBDE22D024021AAE7707414294A36089EDBEF4FCF16876893B38B17522A4323A`，已读取全部 387 项，确认没有测试探针或旧清理脚本。隔离静音启动检查观察到模组注册后按设计主动停止，证据：`C:\Users\ADMIN\AppData\Local\Temp\water-clean-43bfe32d40f34e5c8a8ef82b3528ee9e`。旧包保留作历史记录，不包含本次修正。
