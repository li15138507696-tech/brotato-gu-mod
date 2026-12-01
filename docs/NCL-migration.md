# NCL 资源迁移历史记录（已停用）

日期：2026-11-14

用户随后决定改回原版手动注册。当前实现以 `mods-unpacked/Local-Starter/mod_main.gd` 和原版 `WeaponData` 为准；以下是此前尝试的历史记录，不再描述现行加载方式。

## 当前实现

- `manifest.json` 依赖 `Yoko-NewContentLoader`。
- 根目录 `NewContentData.tres` 使用 NCL 的 `NewContent.gd`，聚合方源和月刃四阶资源。
- 方源、角色外观、贴图、四阶武器和四份武器属性分别存为 `.tres`；原始 PNG 由小型 `ImageTexture` 脚本加载，月刃场景继续沿用既有的独立场景和弹体。
- `weapon_data_ncl_compat.gd` 为本体 `WeaponData` 提供 NCL 读取的 `add_to_chars_as_starting` 兼容接口。方源资源仍显式列出一阶月刃作为起始武器，避免起始配置只依赖运行时补入。
- 方源 `required_item_set` 留空，使用本体的默认角色解锁流程；元石、金币和其他经济代码均未改动。

## 兼容性边界

NCL 手册规定由清单依赖发现根目录 `NewContentData.tres`，再把聚合的 Resource 注册到 Brotato 服务。本机回收的游戏源码是 Brotato 1.2.0.2，内置 `WeaponData` 没有 `add_to_chars_as_starting`；因此资源提供了兼容接口，而不是在 `.tres` 里假定本体字段存在。

本机游戏是 1.2.0.3。NCL GitHub 当前可见的清单快照列出 Brotato 1.2.0.2 和 Mod Loader 6.3.0；同一分支的 raw 清单响应则列出不同的兼容游戏版本，公开元数据有缓存/版本差异。当前本机 Workshop 目录没有 NCL 包，因此实际下载包中的 manifest 才能作为本次兼容性判断依据。此前动态注册版本的启动记录不能替代本次验证。

截至 2026-11-14，本机 `D:\steam\steamapps\workshop\content\1942280\3657905142` 不存在，订阅清单也没有这个条目；公开 Workshop 页面当前显示该项目已被移除并标记为与 Brotato 不兼容。没有改动 Steam 订阅状态。要继续依赖 NCL，需要用户提供已有 ZIP，或在项目恢复可下载后提供本地安装包。

## 商店武器池待核对

静态对照本机恢复的 1.2.0.2 源码时发现一处版本相关风险：NCL 的 `NewContent.add_resources()` 把新武器追加到 `ItemService.weapons`，而这份本体源码的商店 tier pool 由 `base_game_item_set` 和启用的 `update_data.item_set` 单独构建；`ItemService.weapons` 本身也是从这些 ItemSet 重建的缓存。NCL 当前公开的 `item_service.gd` 扩展只维护武器 ID 查询表，没有覆盖本体的 `init_unlocked_pool()`。

因此，资源被 NCL 发现不等于月刃一定进入商店。由于本机游戏是 1.2.0.3、可查的恢复源码是 1.2.0.2，且当前没有本机 NCL 包，本次先记录为待运行核对，不依据旧版本源码直接改写本体 ItemSet，避免在 1.2.0.3 已有不同接入路径时重复加入武器。

## 验证方式

订阅/安装 NCL 后运行 `./start-local-test.ps1`，或使用 `-NclPackagePath` 指向 NCL ZIP。重点观察 Mod Loader 日志中的 NCL 发现、资源加载报告、方源角色选择项、起始月刃和四阶商店/合成链。`-BuildOnly` 只生成本模组 ZIP，不会加载 NCL 或解析资源。

## 参考

- [NCL 使用与开发手册](https://github.com/CYoJkoY/Yoko-NewContentLoader/blob/main/docs/USAGE.md)
- [NCL 源码仓库](https://github.com/CYoJkoY/Yoko-NewContentLoader)
- [NCL ItemService 扩展](https://github.com/CYoJkoY/Yoko-NewContentLoader/blob/main/extensions/item_service.gd)
- [NCL 创意工坊页面](https://steamcommunity.com/sharedfiles/filedetails/?id=3657905142)
