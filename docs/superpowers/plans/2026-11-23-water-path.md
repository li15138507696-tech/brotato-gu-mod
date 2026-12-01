# Water Path Implementation Plan

**Goal:** Add three Water Path Gu used by Ge Yao in the Brotato mod.

**Architecture:** Add a `paths/water` registry using the existing item-set and battle runtime hooks. Reuse native targeting, damage, shop and saves; keep scene-local effects out of saved data.

**Scope:** [Chapter 22](https://lnmtl.com/chapter/daoist-gu-book-3-chapter-427) and [Chapter 23](https://cn.ttkan.co/novel/pagea/guzhenren-guzhenren_435.html). These Gu are equipment, not a canonical killer-move recipe. No new key binding, Water Path progression, or changes to other paths.

- [x] Register four qualities each for 螺旋水箭蛊 and 三爪水龙蛊, with distinct elemental projectile and close-range sweep. Use native weapon upgrade links and orbiting Gu sprites.
- [x] Register 水甲蛊 as one non-weapon item, with automatic temporary damage reduction and a visible blue shell; clear runtime state on battle exit and item removal.
- [x] Verify all nine resources enter the correct native pools, both upgrade chains resolve, equipment survives a fresh process, and both weapons and the armor activate in combat. Verify the clean ZIP has no probe.
