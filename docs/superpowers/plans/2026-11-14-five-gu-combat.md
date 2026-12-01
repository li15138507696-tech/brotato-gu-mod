# Five Gu Combat Implementation Plan

**Goal:** Add Ice Blade, Blood Moon, Thunder Shield and Myriad Self as playable Brotato weapons, plus Soul Beast Command as a legendary kill conversion item.

**Architecture:** Use native `WeaponData` and `WeaponStats` resources for tiers, targeting and scaling. Each weapon has a Gu body orbit scene and an independent attack scene or script. Damage is applied through the native projectile or `take_damage` path with player attribution.

**Tech Stack:** Godot 3.6 GDScript, Brotato ModLoader, native `WeaponData`, `RangedWeaponStats`, `RunData`, `Enemy.take_damage`.

## Tasks

1. Save ten transparent insect and attack sprites under `mods-unpacked/Local-Starter/assets`; expose PNGs via runtime image textures.
2. Create four tier resources for Ice Blade, Blood Moon and Thunder Shield, one red weapon for Myriad Self, and one red item for Soul Beast Command. Register all in `mod_main.gd` and add the three common weapons to Fang Yuan's start choices.
3. Implement Ice Blade orbiting damage including trees, Blood Moon projectile and bleed, persistent Thunder Shield reduction and retaliation, Myriad Self temporary phantoms, and Soul Beast Command kill conversion using native charm behavior.
4. Build a staged ZIP. Boot isolated profiles and inspect logs, resource registration, tier pools and save/continue. After the current game exits, install and ask the player to verify visuals and attacks.
