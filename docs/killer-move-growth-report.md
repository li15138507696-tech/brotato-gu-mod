# 杀招成长显示交付（2026-11-17）

## 已实现

- 左侧杀招卡片可点击，战斗自动暂停；中文详情显示当前等级、单次面板伤害、伤害半径、持续时间、冷却、命中间隔、下一阶道痕门槛及所差点数。
- 升到IV级显示满级；特殊强化提前升阶按当前等级找下一门槛。下一阶特殊效果由配方明确说明，例如IV级减速提高到30%。
- 必需组件逐项显示已持有或缺少；辅助道具同样可能是必需组件，缺少时明确显示封印。
- 关闭按钮或Esc恢复之前的暂停状态，重复点击不创建第二窗口，切换场景自动清理。
- 道痕突破及特殊升阶发一次升级提示，继续读取同等级不重新提示。
- 面板与发动共用 `parameters.gd` 参数计算。单次面板伤害不冒充敌人护甲后的实际伤害；已经生成的风暴保留生成时参数。

## 验证结果

最终成长UI检查 **27项通过，0失败**，证据 `tools/growth-final-appdata/Brotato/growth-trace.txt`。覆盖只读、下一阶24/25、共享公式、面板与效果参数一致、升级提示去重、III级450范围、IV级5秒持续时间、真实战斗点击、暂停冻结冷却、关闭/Esc、缺组件封印、窗口仍打开时切换场景和重新读取不重复提示。

共用公式抽取后的原有风暴战斗回归 **52项通过，0失败**，证据 `tools/growth-ice-regression-appdata/Brotato/ice-trace.txt`。包含0.15秒命中、330距离树木受击、8秒冷却、辅助道具迁移、真实自动发动及场景清理。

截图 `tools/growth-final-appdata/Brotato/growth-details.png` 已检查：中文标题、参数、满级、组件和返回按钮完整可见。

已验收平衡不变：狂风+60射程、旋踵+16%攻速，风暴基础范围360、持续4秒、冷却8秒、命中间隔0.15秒。没有新增收费升级、真元或武器槽占用。

尚未完成自然20波/Boss、多人及其他Mod组合的完整验证；本轮UI仍待用户体验。引擎原有退出资源清理提示没有宣称已解决。

正式包 `dist/staged-killer-growth/Local-Starter-0.1.0.zip` 已安装至 `dist/local-play`，SHA-256 `2FEFD888A4F41715F0CD627B6C65F6D715115101BE9BEA198D6A4A6F2E5A975A`。

体验包 `dist/ice-playtest-growth/Local-Starter-0.1.0.zip`，SHA-256 `B6C5F110E54418125BBE93A9DB42838B27F240E86DDAEF6AB2728A4001A1E126`。两个包均无诊断脚本。继续使用 `tools/ice-storm-visible-appdata` 及 `start-ice-storm-test.cmd`；旧包与试玩数据备份在 `dist/backups/killer-growth-20261117`。
