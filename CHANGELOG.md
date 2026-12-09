# Changelog

## 1.4.2 (2026-12-08)
- Raid-readiness weight fixes from WoWSims Forever (`9d41fb0`) and GearQuest Forever 1.4.7:
- **No wand DPS at level 60:** Priests, Mages, and Warlocks no longer score wand DPS (`7`) at level 60 so raid wands with Spell Power, Crit, Hit, Intellect, and Mp5 aren't drowned out by high-DPS greens. Leveling scales below 60 keep `RangedDps = 7`.
- **Spell Penetration ("Spell Piercing"):** Now valued across casters and spell hybrids using WoWSims Forever (Shadow `2.49`, Elemental `1.81`, Enhancement `1.545`, Retribution `0.275`, Rogues `0.08–0.32` for poisons), with Balance, Mage, and Warlock using the caster-sim average (`2.15` per Spell Damage).
- **Armor Penetration:** Added WoWSims Forever Armor Penetration weights for Warriors (`0.09–0.21`), Rogues (`0.17–0.21`), Hunters (`0.12–0.15`), Enhancement (`0.195`), Retribution (`0.096`), Feral Cat (`0.122`), and Bear (`0.054`).
- **Level-60 weapon DPS:** Replaced GearQuest's leveling weapon-DPS values at level 60 with WoWSims Forever's raid values: BM/MM Hunter `RangedDps` `14` to `3.29`, Survival `MeleeDps` `10` to `2.79` and `RangedDps` `6` to `0.23`, Rogues `MeleeDps` `15` to `3.06–3.44`, Enhancement `MeleeDps` `18` to `7.22`, Feral Cat `MeleeDps` `4.9` to `3.20`, Bear `MeleeDps` `4.9` to `1.90`, Retribution `4.31` to `5.89`, Arms `7` to `7.60`, Protection Warrior `1.75` to `1.08`, Fury `3.41` to `3.47`.
- **Blend fixes & raid secondary stats:**
  - BM and Marksmanship Hunter `Ap` now matches `Rap` (`0.34`), and raid Intellect/Spirit/Mp5 follow WoWSims (`Int 0.81`, `Spi 0.21`, `Mp5 0.66`).
  - Bear and Feral Cat `FeralAp` now matches `Ap` (`0.1354` / `0.3614`).
  - Balance Druid level-60 weights now follow WoWSims's Arcane-heavy Starfire split (`ArcaneSpellDamage 0.62`, `NatureSpellDamage 0.38`, `Intellect 0.23`, `Mp5 0.08`, `Spirit 0.02`).
  - Enhancement (`SpellDamage 0.69`, `Fire/NatureSpellDamage 0.345`, `Intellect 1.105`, `Spirit 0.14`), Retribution (`SpellDamage 0.81`, `HolySpellDamage 0.66`, `Intellect 0.62`), Elemental (`FireSpellDamage 0.31`, `NatureSpellDamage 0.69`, `Intellect 0.19`, `Mp5 0.04`), and Shadow (`ShadowSpellDamage 1.0`, `Intellect 0.26`, `Mp5 0.01`) also adopt WoWSims's level-60 secondary stats while keeping GearQuest's mana/Int/Mp5 values for leveling below 60.

## 1.4.1 (2026-12-04)
- Weights updated from the newest WoWSims Forever simulator presets. Values below are per 1% at level 60, or per point for Agility.
- Enhancement Shaman: hit 13 to 19.3, expertise 17.5 to 25.1, crit 16.9 to 20.4, Agility 0.66 to 0.77, haste 14.1 to 12.6.
- Survival Hunter (melee): expertise 0.6 to 18.4, because the simulator now measures it. Crit 14 to 15.8, hit 12.4 to 11.6, haste 9.1 to 8.3, with small drops to Strength and attack power.
- Beast Mastery and Marksmanship Hunter: haste 7.5 to 7.1.
- Protection Warrior: expertise 18.4 to 16.1, haste 1.3 to 2.0, Agility 0.52 to 0.45.
- All other specs are unchanged. GearQuest Forever 1.4.6 has the same weights as 1.4.4.
- Expertise now ranks above crit for Survival and Enhancement. These are the simulator's measured values; Pawn has no expertise cap, so they do not drop once you have enough.
- Checked against Pawn 2.14.12.

## 1.4.0 (2026-11-30)
- Weights are now tuned for raiding. Combat stats (Strength, Agility, attack power, hit, crit, haste and expertise) come from the WoWSims Forever simulator's measured weights for Warriors, Rogues, Hunters, Ret, Enhancement, Elemental, Shadow, Balance, Feral and Bear. Everything else comes from GearQuest Forever 1.4.4.
- Sim presets used: Arms, Fury (dual wield), Protection Warrior (Balanced), Assassination, Combat (Sinister Strike), Subtlety, Beast Mastery and Marksmanship (Turret), Survival (Melee), Retribution (Unsealed Wrath), Enhancement, Elemental, Shadow, Balance, Feral Cat and Bear.
- Hit: where the sim measured hit below the 8% cap, it counts half, because Pawn can't tell when you're capped. Mage and Warlock spell hit follows the Forever caster sims (about 12 spell damage per 1%), not GearQuest 1.4.4's halved value.
- Expertise now comes from the sim where it has one. GearQuest's new expertise weights are not used: they are 3-10x below the sim's.
- Protection Warrior no longer takes GearQuest 1.4.4's crit (42) and hit (25) weights, about 10x the sim's. Hit equals crit for Protection Warriors.
- Shadow priests no longer value haste (the sim measures it as a small loss).
- Leveling weights (below 60) keep the Stamina, health and Hp5 x3 and armor, Intellect, Spirit, Mp5 and mana x2 boosts. GearQuest 1.4 dropped them.
- Updated for GearQuest Forever 1.4.4, which now stores crit, hit, haste, dodge and parry weights per 1%. Tested with Pawn 2.14.10.

## 1.3.1 (2026-11-21)
- Fixed CurseForge release upload workflow (`--form-string` for JSON metadata so semicolons in release notes never break uploads) and added automated packaging validation (`tools/check_packaging.lua`).
- Includes all 1.3.0 changes (folder rename to `Pawn_Forever`, new icon, Pawn 2.14.8 reconciliation, expanded Forever stat parsing, and GearQuest Forever 1.3.1 weights) for CurseForge users.

## 1.3.0 (2026-11-21)
- **Renamed installation folder to `Pawn_Forever`** (and saved variables to `Pawn_ForeverDB`) to eliminate the CurseForge folder collision with Direcktive's unrelated standalone addon ("PawnForever - Alternative to Pawn"). Existing Pawn users keep their scale visibility settings automatically; if installing manually, delete the old `PawnForever` folder.
- Updated the project logo and added an AddOn list icon (`Icon.tga`) with `Equipment` category metadata so Pawn Forever nests cleanly under Pawn without the default `?` icon.
- Reconciled with **Pawn 2.14.8** (Pawn 2.14.3+ natively reads Forever's combined Haste and non-English bonus armor, and Pawn 2.14.4+ allows 1H Axes for Rogues on Forever, which Pawn Forever inherits automatically).
- Now read (English clients):
  - Forever split-crit items (`Equip: Improves your chance to get a Critical Strike with Melee and Ranged attacks by #%.` such as Blackhand's Breadth, and `... with Spells by #%.` such as Eye of the Beast), enabled only for classes that use that crit type.
  - Zone-bonus Spell Penetration (`Equip: Your spells pierce # Magical Resistances. Gain an additional ...`, e.g. Rune of Perfection) — base value counts.
  - Base Attack Power on doubled-vs-type items (`Equip: +# Attack Power, doubled against Mechanical units.` / `Undead targets.`, e.g. Counterattack Lodestone).
  - Base Spell Damage & Healing on conditional-bonus items (`Equip: Increases spell damage and healing by up to #. Grants an additional ...`, e.g. Royal Seal of Eldre'Thalas).
  - Elemental damage added to melee/weapon attacks (`Equip: Adds # Fire/Frost/Arcane/Lightning damage to your melee attacks.` / `weapon attack.`, e.g. Blazefury Medallion, Storm Gauntlets, Fiery Plate Gauntlets), valued at 0.33 Melee DPS per point.
  - Permanent party-aura `Equip:` stats (Medallion of Faith Hp5 and all four Atiesh party auras).
  - Plain `+# Armor Penetration`.
- Weights regenerated from GearQuest Forever 1.3.1 (Enhancement Shaman Agility 1 → 0.6, Intellect 0.7 → 0.75; Bear Druid Crit 3.5 → 8.12, Hit 4 → 8.8, Expertise 6 → 13.2, Stamina 1 → 0.72).

## 1.2.0 (2026-11-15)
- Expertise (`Equip: Reduces chance to be Dodged or Parried by 1.0%.`) now has a value: the spec's hit value for melee damage specs, 1.5x hit for tanks, 5% of hit for hunters, none for casters and healers. GearQuest has no expertise weight, so this one is set by Pawn Forever.
- Now read: `+24 Block Value` and `+36 Ranged Attack Power` (the plain wording without "Equip:"), and all-resistance lines with a zone bonus (base value, English clients).
- `Equip: +2 Weapon Damage.` on armor now counts as weapon DPS (a third of a DPS per point) instead of nothing.
- Hunters: `Equip: Improves your chance to hit with ranged weapons by 1.0%.` counts as hit (English clients).
- Weights regenerated from the current GearQuest Forever data (Bear weapon DPS 2.52 -> 4.9).

## 1.1.0 (2026-11-12)
- Updated for Pawn 2.14.2, which is now the minimum version.
- Removed the hover-lag workaround: Pawn 2.14.2 fixes the lag itself.
- Zone-bonus lines on any Equip: stat now count their base value, e.g. `Equip: +14 Attack Power. This effect is tripled in Forest and Grassland areas.` counts 14 Attack Power (English clients).
- Every spec now uses GearQuest Forever's weights (1.1.5). Balance and Resto druid were hand-tuned before and now follow GearQuest too. Enhancement shaman changed, and Feral Cat and Bear now value weapon DPS.
- Pawn is now marked as a required dependency on CurseForge, so the CurseForge app installs it automatically.

## 1.0.2 (2026-11-08)
- Scales are named `<spec> Forever` (Balance Forever, Resto Forever, Combat Forever, ...) so they're easy to tell apart from Pawn's stock scales on tooltips.

## 1.0.1 (2026-11-08)
- First CurseForge release (project 1792442). Releases now upload to CurseForge automatically.

## 1.0.0 (2026-11-08)
- Reads Forever's mana per 5, healing-only and zone-bonus tooltip lines, built from the game's localized strings.
- Bundles the hover-lag cache fix (formerly the separate PawnCacheFix add-on).
- "Pawn Forever" scales for every spec, with leveling and level 60 values.
- Replaces the two custom druid scales from the first local version.
