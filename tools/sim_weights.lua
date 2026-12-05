-- Combat-stat weights from the WoWSims WoW Forever simulator (MIT), https://github.com/wowsims/forever
-- at commit 0f5a06a (2026-12-05), copied from ui/specs/<class>/<spec>/presets.ts and ui/specs/druid/feral_ep.ts.
-- Values are the sim's EP per point: hit, crit, haste and expertise per point of RATING
-- (the sim uses 10 hit, 14 crit, 10 haste, 10 expertise rating per 1%, sim/core/base_stats_auto_gen.go).
-- tools/generate_weights.lua converts them to per 1% and rescales them into GearQuest's units.
--
-- capped = "below": the sim's gear sat at the 8% hit cap and hit was measured below it (its value until the cap).
-- capped = "past":  hit was measured past the cap (near zero), so it is not used.
-- Specs not listed (healers, Mage, Warlock, Shockadin, Enhancement Tank, Battle Mage) have no usable sim preset.

return {
  WARRIOR = {
    arms = { preset = "warrior/dps PreBiSArmsEpWeights", capped = "below",
      str = 2.2, agi = 1.76, ap = 1, hit = 5.03, crit = 2.32, haste = 1.29, expertise = 1.57 },
    fury = { preset = "warrior/dps PreBiSFuryEpWeights (dual wield)",
      str = 2.2, agi = 1.7, ap = 1, hit = 1.69, crit = 2.26, haste = 1.76, expertise = 2.35 },
    protection = { preset = "warrior/protection PreBiSBalancedEpWeights", capped = "past",
      sta = 1.15, str = 0.63, agi = 0.58, ap = 0.27, hit = 0.04, crit = 0.43, haste = 0.26, expertise = 2.06 },
  },
  PALADIN = {
    retribution = { preset = "paladin/retribution UnsealedWrathEpWeights", capped = "below",
      str = 2.4, agi = 1.91, ap = 1, hit = 7.76, crit = 2.74, haste = 3.53, expertise = 5.45 },
  },
  HUNTER = {
    beast_mastery = { preset = "hunter/dps TurretEpWeights", capped = "below",
      agi = 1, rap = 0.34, hit = 1.32, crit = 0.87, haste = 0.71 },
    marksmanship = { preset = "hunter/dps TurretEpWeights", capped = "below",
      agi = 1, rap = 0.34, hit = 1.32, crit = 0.87, haste = 0.71 },
    survival = { preset = "hunter/dps MeleeEpWeights", capped = "below",
      agi = 1, str = 0.38, ap = 0.34, rap = 0.14, hit = 2.32, crit = 1.13, haste = 0.83, expertise = 1.84 },
  },
  ROGUE = {
    assassination = { preset = "rogue/dps EP_PRESET_ASSASSINATION",
      agi = 2.06, str = 1.1, ap = 1, hit = 2.8, crit = 2.02, haste = 1.93, expertise = 2.77 },
    combat = { preset = "rogue/dps EP_PRESET_COMBAT_SINISTER",
      agi = 1.96, str = 1.1, ap = 1, hit = 2.42, crit = 1.7, haste = 1.72, expertise = 2.55 },
    subtlety = { preset = "rogue/dps EP_PRESET_SUBTLETY",
      agi = 1.93, str = 1.1, ap = 1, hit = 2.12, crit = 1.63, haste = 1.43, expertise = 2.42 },
  },
  PRIEST = {
    shadow = { preset = "priest/dps ShadowEpWeights",
      sp = 1, hit = 1.2, crit = 0.99, haste = -0.09 },
  },
  SHAMAN = {
    elemental = { preset = "shaman/elemental DefaultEpWeights (hit below the 17% spell cap)",
      sp = 1, hit = 1.18, crit = 0.61, haste = 1.23 },
    enhancement = { preset = "shaman/enhancement PreBiSEpWeights", capped = "below",
      str = 2.2, agi = 1.54, ap = 1, hit = 7.7, crit = 2.91, haste = 2.52, expertise = 5.02 },
  },
  DRUID = {
    balance = { preset = "druid/balance DefaultEpWeights",
      sp = 1, hit = 1.15, crit = 0.72, haste = 1 },
    feral = { preset = "druid/feral_ep CatEp",
      str = 0.59774, agi = 0.67740, ap = 0.24484, hit = 0.57507, crit = 0.53029, haste = 0.20705, expertise = 0.54984 },
    bear = { preset = "druid/feral_ep BearEp",
      sta = 1.01955, str = 0.42181, agi = 0.34215, ap = 0.19175, hit = 0.76596, crit = 0.32687, haste = 0.28299, expertise = 1.49088 },
  },
}
