# 全流派战斗特效升级与验收报告（2026-11-27）

本轮采用 **Antigravity 大脑策划/代码审计/真机验收 + 本地 Codex CLI（`codex.exe exec`）分批编码** 工作流，对 `mods-unpacked/Local-Starter/` 下全流派战斗特效完成三批系统化重制，并在保持游戏数值、冷却、射程、商店入池、存档序列化及既有探测契约完全不变的前提下，通过 `Brotato.exe`（`D:\steam\steamapps\common\Brotato`）多套隔离集成测试与视觉采集验收。

## 一、交付物与完整性校验

- **洁净正式包**：
  - `dist/water-path-20261127-143110/clean/Local-Starter-0.1.0.zip`
  - 同步本地试玩包：`dist/local-play/Local-Starter-0.1.0.zip`
  - 逐文件核对：`421` 个文件与 `mods-unpacked/Local-Starter/` 完全一致（差异数 `0`），不含任何 `test`、`probe` 或 `diagnostic` 文件，总大小 `67,005,270` 字节。
- **分片安装包**（`dist/Local-Starter-install-parts/`，单片上限 `19,922,944` 字节）：
  - `Local-Starter.zip.part001`（`19,922,944` 字节，SHA-256：`6046370E8D4AE635D97637EF4E5A341F02A9DC1EED8BE8C0FDA4B5A04107FE59`）
  - `Local-Starter.zip.part002`（`19,922,944` 字节，SHA-256：`5AFA2E305F0993ADA3DD16C19BC56D4D2047790A2C1054AFEC5FE82276533A24`）
  - `Local-Starter.zip.part003`（`19,922,944` 字节，SHA-256：`DCA129B9969D7403BA05999DA1EB61564262949CEAC954E5B177B5C1207BED9A`）
  - `Local-Starter.zip.part004`（`7,236,438` 字节，SHA-256：`5A4E8C57F41AA9218F9D3677955A4592113438950A657D456D7F807AB558070A`）
- **合并校验命令与完整包 SHA-256**：
  ```cmd
  copy /b Local-Starter.zip.part001+Local-Starter.zip.part002+Local-Starter.zip.part003+Local-Starter.zip.part004 Local-Starter-0.1.0.zip
  ```
  合并后字节数（`67,005,270`）与 `clean` / `local-play` 完整包 SHA-256 完全一致：
  `FA8BC1B711E9BFD59F496351C386885E73650D99B5CDAF9B8DFA086D2E51C81A`
- **视觉验收图集**：`dist/all-paths-vfx-20261127-preview/`（含 `all-paths-combat-1.png`、`all-paths-combat-2.png`、`cicada-rebirth-fx.png`、`earth-dragon.png`、`earth-roots.png`、`water-armor.png`、`water-spiral-arrow.png`、`water-dragon.png` 及 `water-combat.gif`）。
- **隔离试玩入口**：`dist/water-path-20261127-143110/start-clean.cmd`。

## 二、全流派特效升级清单（Codex CLI 编码 + Brain 审计）

### Batch 1：血道、毒道、土道
- **血道（`scenes/blood_vfx.gd` [新增]、`scenes/blood_bleed.gd`、`scenes/blood_crescent.gd`）**：移除简陋 `"流血"` 文字标签，改为斜裂伤口刀痕、4 滴垂落血珠与跳动裂血爆发；血月斩轨迹叠加 7 点渐变血弧缎带与命中猩红刀芒血溅。
- **毒道（`paths/poison/poison.gd`）**：叠加层数缩放的翠绿/幽紫毒环、上升酸泡、呼吸毒囊光晕、0.24s 抛物线传毒弧（上限 8）与 0.28s 三层爆发冲击波（上限 8）。
- **土道（`paths/earth/strike.gd`、`paths/earth/field.gd`）**：
  - 土龙轰击：多层锯齿地脉裂隙、按宽高比自适应的土龙涌现贴图、前沿尘浪震波弧与 16 枚飞溅岩屑；
  - 白石甲护盾：6 枚环绕躯干的切面岩石盾牌配发光琥珀地纹（并由 Codex CLI 修复初版 `var ease` 与 Godot 3 内置函数重名的解析错误，重命名为 `charge_t`）；
  - 烂泥泽沼 & 地刺：低透有机多瓣泥沼、双螺旋流涡、6 颗翻腾泥泡；13 根错落 3D 明暗石锥配龟裂焦土底座、金色震波环与飞屑迸溅。

### Batch 2：剑道、魂道、力道
- **剑道（`paths/sword/sword_entity.gd`、`paths/sword/cast.gd`、`paths/sword/slash.gd`）**：飞剑增加 8 点冰青剑气拖尾（强化时转金青华光）、悬停八角剑阵脉冲与返程受击十字剑花；起剑/收剑增设 0.32s 旋转剑阵法环；近距剑斩重制为 0.18s 渐窄冰白金边月牙斩与 5 道剑气飞芒。
- **魂道（`scenes/soul_vfx.gd` [新增]、`mod_main.gd` 3 行极简钩子）**：魅惑转化瞬间绘制师徒幽紫碧玉魂链（0.38s）与升腾鬼火；被魅惑友军脚底常驻双鬼火碧紫灵环以明确敌我区分；100 道痕亡魂爆破呈现 0.42s 内爆吸聚-外扩 100px 幽绿魂焰瓣爆。
- **力道（`scenes/boar_phantom.gd`、`systems/killer_moves/giant_spirit.gd`、`scenes/giant_spirit_impact.gd`、`scenes/fang_yuan_myriad_phantom.gd`）**：白豕虚影突进新增 3 重琥珀虚影与獠牙冲击锥，停驻残留期绘制随跳动扩散的裂地力印（并在 Batch 3 顺带补全 `shoot()` 对象池视觉字段清理）；巨灵杀招补充铜金背光轮、上升战意气柱、足底重压震波与 7 脉裂地重击波纹；万我幻身新增 6 点碧青尾迹、双绕身灵珠及 55px 青金震荡针芒环。

### Batch 3：冰道、雷道、炎道、月道、水道、春秋蝉
- **冰道（`scenes/ice_storm.gd`、`scenes/ice_freeze.gd`、`systems/killer_moves/ice_blade_storm.gd`）**：霜风涡流地板阵、六芒雪晶与立体双切面冰匕首；冰封目标附加 7 柱冰晶囚笼与寒雾粒子，100 冰道痕碎裂炸出 85px 半径晶屑新星；冰刃风暴杀招强化多层极风星环与受击寒晶飞溅。
- **雷道（`scenes/thunder_arc.gd`、`scenes/thunder_dome.gd`、`scenes/thunder_burst_flash.gd`、`scenes/thunder_burst_projectile.gd`、`scenes/thunder_shield_weapon.gd`、`paths/lightning/visual.gd`）**：统一升级三层分叉等离子电弧；雷盾天罗增绘 49 点高频脉动电网与 8 向电弧刺；爆雷闪光补齐 147px 规模 8 分叉落地雷脉与电离余烬；爆雷弹体增设电弧尾迹；雷桩强化阴阳两极护场与闪络火花。
- **炎道（`scenes/fire_snake_attack.gd`、`scenes/fire_serpent_visual.gd`、`scenes/fire_sea_floor.gd`、`systems/killer_moves/fire_sea_twin_dragons.gd`）**：火蛇增添赤红/金焰双层脊柱辉光、角冠火舌与 0.19s 命中灼痕爆发；火海地板升级流动熔岩网格、脉动热浪与边缘舔舐火舌；火海双龙强化金赤双龙尾焰与交错龙爪火波。
- **月道（`scenes/moon_blade_projectile.gd` [新增]、`scenes/moon_blade_projectile.tscn`）**：保留原月刃贴图与血月独立场景，为飞行月刃增添 7 点靛青银白弧月尾迹、星芒碎粉与 0.18s 命中月弧闪光（支持对象池复用重置）。
- **水道（`paths/water/projectile.gd`、`paths/water/impact.gd`）**：在完整保留既定三爪水龙（`dragon_cast.gd`）、螺旋水箭（`arrow_visual.gd`）、水甲（`armor_visual.gd`）与怒涛回澜（`tide_cast.gd`）的基础上，为水涌蛊弹体补齐双色波涌尾迹与浪沫粒，为水花溅射升级 0.30s 方向性水环与泡沫喷溅（满足 `< 0.40s` 过期探测）。
- **春秋蝉（`systems/cicada_rebirth_fx.gd`）**：在保留 1.2s 全屏时光倒流反色着色器及暂停恢复逻辑的基础上，叠加三层逆转青铜沙漏法阵、五道逆流光阴长河轨迹、46 粒向心回卷时光沙尘及主角上方翡翠金丝春秋蝉翅振展图腾。

## 三、实测验证与视觉验收记录

| 检查项 | 执行命令 / 产物目录 | 实测结果 |
| --- | --- | --- |
| 水道双阶段集成与截图采集 | `tests/integration/shared/run.ps1 -Suite water-path` 及 `-Capture`（`dist/water-path-20261127-142947`、`143110`） | 两套均两阶段 `RESULT failures=0`；`godot*.log` 全净，截图目检正常，Pillow 合成 `water-combat.gif`（130 帧采样） |
| 土道双阶段集成与截图采集 | `tests/integration/shared/run.ps1 -Suite earth-path`（`dist/earth-path-20261127-143154`） | 两阶段均 `RESULT failures=0`（19 项）；`godot*.log` 全净；实拍 `earth-dragon.png` 与 `earth-roots.png` 目检通过 |
| 雷毒剑三道联合集成 | `tests/integration/shared/run.ps1 -Suite three-paths`（`dist/three-paths-20261127-143258`） | 两阶段均 `RESULT failures=0`；`godot*.log` 全净 |
| 水道细项减速/怒涛回澜测试 | `tests/integration/water/run.ps1` | 全量 `RESULT failures=0`（54+ 项断言，含 `impact_expires`、`tide_*` 与对象池减速保持） |
| 洁净正式包启动冒烟（共享脚本） | `tests/integration/shared/smoke-clean.ps1 -Bundle dist/water-path-20261127-143110` | `PASS clean startup`（`M1/M2/Five Gu registration ready`，`godot.log` 无 `SCRIPT ERROR`/`Parse Error`/`Failed loading`） |
| 洁净包旧水烟脚本（说明） | `tests/integration/water/smoke-clean.ps1 -PackageDirectory dist/water-path-20261127-143110` | 因该旧脚本硬编码仅等待 15 秒即强杀进程，ModLoader 在第 15 秒时尚未打印 `registration ready`；同一 `clean` 包已由 `shared/smoke-clean.ps1` 实证完整通过 |
| 全流派补充实机冒烟与截图 | `%TEMP%/all-vfx-smoke-*`（临时外挂探针加载全套武器资源、冰刃风暴、火海双龙、巨灵、万我、魂魄、雷闪、雷桩及春秋蝉） | `RESULT failures=0`（24/24 项，含 3 杀招与春秋蝉退出清理及暂停恢复）；`godot*.log` 全净；`all-paths-combat-1.png`、`all-paths-combat-2.png`、`cicada-rebirth-fx.png` 目检效果饱满清晰 |

## 四、尚未覆盖与提醒范围

- 真人在非静音及实际游玩节奏下的 1~20 波完整长线刷图帧率体感（同屏多杀招极端密集波次的 GPU/绘制压力）待真机手玩体验确认；
- 既有工程根目录空文件夹 `brotato-vfx-godot-otymza3n` 属本轮之前遗留目录，本轮未作删改；Mod Loader 启动日志既有 `Can't call non-static function 'duplicate' in script` 与 `smoke-clean.ps1` 强制停进程属上游既有行为；
- 随本轮更新包，分片安装文件已由原先 3 片变更为 **4 片（`part001`~`part004`）**，分发时需提示接手方按 4 片合并。
