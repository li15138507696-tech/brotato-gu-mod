# Beast Strength Growth Implementation Plan

**Goal:** Make every Gu that directly grants beast strength gain +1 melee damage at configurable kill thresholds, with per equipment progress preserved across waves.

**Architecture:** Resource subclasses serialize remaining kill progress. Weapon scenes report their own kills; a mod node observes enemy deaths for future strength items. Brotato remains the authority for permanent stats.

**Tech Stack:** Godot 3.6 GDScript, Brotato `WeaponData`, `ItemData`, `RunData`, ModLoader ZIP.

## Constraints

- White Boar Gu tiers use 20／18／16／12 kills.
- White Boar swing, phantom impact, and residue kills count for their own weapon.
- A strength item counts all player kills while owned, per copy.
- Existing earned stats and saves must remain readable.

## Tasks

1. Add weapon and item data subclasses with `growth_kill_progress` and serializing `record_beast_strength_kill(player_index)`. Verify duplicate and save round trips in an isolated profile.
2. Move White Boar Gu from the native wave-local effect to the resource counter. Keep native hit attribution, update four resources, and migrate old saved effects without regranting stats.
3. Observe enemy spawn and death signals in the mod node. Route player-attributed kills to owned strength item resources only.
4. Build a staged ZIP and boot it with a workspace-local profile. Check four tiers, migration, repeat load, and script errors. Deploy after the running Steam game exits, then request gameplay confirmation.
