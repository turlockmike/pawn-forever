-- Builds Pawn_Forever/Weights.lua.
-- Usage (from the repo root): luajit tools/generate_weights.lua "<path to GearQuestForever/_generated/ScoringWeights.generated.lua>"
--
-- Sources, per stat:
--   * GearQuest Forever (by Henrik8210) per-spec tables: every stat, and the only source for healers, Mage, Warlock and
--     Forever's extra specs. Since GearQuest 1.4.x its crit/hit/haste/dodge/parry weights are already per 1%, which is
--     how Pawn reads them on Forever, so they are used as they are.
--   * WoWSims Forever sim presets (tools/sim_weights.lua): Strength, Agility, attack power, hit, crit, haste, expertise,
--     armor penetration, spell penetration, spell/school damage, raid mana/Int/Spirit, and level-60 weapon DPS for the
--     specs the sim covers. They are rescaled into GearQuest's units through the spec's main stat (Strength or Agility,
--     spell damage for casters, Stamina for tanks): value = sim[stat] / sim[main] * GQ[main].
--     Tanks keep GearQuest's survival stats (Stamina, armor, defense, dodge, parry, block); only threat stats come from the sim.
--     Leveling (< 60) keeps GearQuest's Int/Spirit/Mp5 (with x2 multipliers) and wand/weapon DPS weights.
--
-- Each spec gets two sets of values: "leveling" (used below level 60) and "max" (level 60).
-- CONTRIBUTING.md "Updating Weights" has the checklist for regenerating; tools/compare_weights.lua checks the output.

local src = assert(arg[1], "pass the path to GearQuestForever's ScoringWeights.generated.lua")
local GQ = {}
assert(loadfile(src))(nil, GQ)
local SIM = dofile("tools/sim_weights.lua")

-- Leveling multipliers below level 60 (GearQuest's own multipliers up to 1.3.x; GearQuest 1.4 set them all to 1).
-- Stamina, health and Hp5 keep you alive while questing; Int, Spirit, Mp5 and mana cut downtime; armor matters more
-- against level-appropriate mobs than in raids.
local LEVELING = { sta = 3, health = 3, hp5 = 3, armor = 2, int = 2, spi = 2, mp5 = 2, mana = 2 }

-- Rating per 1% in the WoWSims Forever sim (sim/core/base_stats_auto_gen.go).
local SIM_PER_PERCENT = { hit = 10, crit = 14, haste = 10, expertise = 10 }
-- Hit the sim measured below the 8% cap is worth that much only until the cap, and Pawn has no cap. Raiders reach the
-- cap early, so those specs get half the below-cap value (never less than GearQuest's own hit weight).
local BELOW_CAP_HIT_SHARE = 0.5
local SIM_COMBAT_STATS = {
  "str", "agi", "ap", "rap", "hit", "crit", "haste", "expertise", "armorPen", "spellPen",
  "sp", "spFire", "spFrost", "spArcane", "spShadow", "spNature", "spHoly",
}
local SIM_RAID_STATS = { "int", "spi", "mp5" }
local NO_WAND_DPS_AT_MAX = { PRIEST = true, MAGE = true, WARLOCK = true }

local function simMainStat(sim)
  if sim.sta then return "sta"
  elseif sim.sp and (sim.str or 0) == 0 and (sim.agi or 0) == 0 then return "sp"
  elseif (sim.str or 0) >= (sim.agi or 0) then return "str"
  else return "agi"
  end
end

-- Mage and Warlock have no Forever sim preset. GearQuest 1.4 halved their spell hit, while every Forever caster preset
-- (Shadow, Elemental, Balance) puts 1% spell hit at about 12 spell damage, so they take the average of those presets.
-- Caster Spell Penetration (Forever EV-0142) averages the caster sims that measured it (Shadow 2.49, Elemental 1.81 -> 2.15),
-- applied to Mage, Warlock, and Balance (whose preset predates EV-0142). Shockadin (Holy) and healers get none.
local SPELL_HIT_FROM_SIM_CASTERS = { MAGE = true, WARLOCK = true }
local SPELL_PEN_FROM_SIM_CASTERS = { MAGE = true, WARLOCK = true }

local function SimCasterHitPerSp()
  local total, n = 0, 0
  for _, specs in pairs(SIM) do
    for _, sim in pairs(specs) do
      if simMainStat(sim) == "sp" then total, n = total + sim.hit * SIM_PER_PERCENT.hit / sim.sp, n + 1 end
    end
  end
  return total / n
end

local function SimCasterSpellPenPerSp()
  local total, n = 0, 0
  for _, specs in pairs(SIM) do
    for _, sim in pairs(specs) do
      if simMainStat(sim) == "sp" and sim.spellPen then
        total, n = total + sim.spellPen / sim.sp, n + 1
      end
    end
  end
  return total / n
end

local function applySimStats(out, sim, stats, main, scale)
  for _, stat in ipairs(stats) do
    if sim[stat] and stat ~= main then
      out[stat] = sim[stat] * (SIM_PER_PERCENT[stat] or 1) * scale
    end
  end
end

local function SimOverlay(cls, key, weights, leveling)
  local sim = SIM[cls] and SIM[cls][key]
  if not sim then
    local out = {}
    for k, v in pairs(weights) do out[k] = v end
    out.expertise = nil -- GearQuest's own expertise weight is not used (see EXPERTISE_PER_HIT)
    if SPELL_HIT_FROM_SIM_CASTERS[cls] then
      out.hit = SimCasterHitPerSp() * assert(weights.sp, cls .. "." .. key .. ": no spell damage weight")
    end
    if SPELL_PEN_FROM_SIM_CASTERS[cls] then
      out.spellPen = SimCasterSpellPenPerSp() * assert(weights.sp, cls .. "." .. key .. ": no spell damage weight")
    end
    return out, nil, nil
  end
  local main = simMainStat(sim)
  local gqMain = assert(weights[main], cls .. "." .. key .. ": GearQuest has no " .. main .. " weight to anchor the sim")
  local scale = gqMain / sim[main]
  local out = {}
  for k, v in pairs(weights) do out[k] = v end
  applySimStats(out, sim, SIM_COMBAT_STATS, main, scale)
  if not leveling then
    applySimStats(out, sim, SIM_RAID_STATS, main, scale)
  end
  if weights.feralAp and sim.ap then out.feralAp = out.ap end
  if not sim.expertise then out.expertise = nil end
  if cls == "DRUID" and key == "balance" and not sim.spellPen then
    out.spellPen = SimCasterSpellPenPerSp() * out.sp
  end
  if out.haste and out.haste < 0 then out.haste = 0 end -- Shadow: the sim measured haste as a small loss
  if sim.capped == "below" then
    out.hit = math.max(weights.hit or 0, out.hit * BELOW_CAP_HIT_SHARE)
  elseif sim.capped == "past" then
    -- Measured past the cap, so the sim has no below-cap value. Below the cap hit is threat like crit.
    out.hit = out.crit
  end
  return out, sim, scale
end

local MAP = {
  str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit",
  ap = "Ap", rap = "Rap", feralAp = "FeralAp", expertise = "ExpertiseRating",
  armorPen = "ArmorPenetration", spellPen = "SpellPenetration",
  crit = "CritRating", hit = "HitRating", haste = "HasteRating",
  defense = "DefenseRating", dodge = "DodgeRating", parry = "ParryRating",
  blockRating = "BlockRating", blockValue = "BlockValue",
  armor = "Armor", health = "Health", hp5 = "Hp5", mana = "Mana", mp5 = "Mp5",
  sp = "SpellDamage", heal = "Healing",
  spFire = "FireSpellDamage", spFrost = "FrostSpellDamage", spArcane = "ArcaneSpellDamage",
  spShadow = "ShadowSpellDamage", spNature = "NatureSpellDamage", spHoly = "HolySpellDamage",
  -- sp_from_heal: GearQuest's model for the damage part of "healing X and damage Y" lines.
  -- Pawn already reads that part as SpellDamage, so it is not mapped separately.
}
-- Expertise ("Equip: Reduces chance to be Dodged or Parried by 1.0%."; Pawn reads it as ExpertiseRating, per 1%).
-- Specs with a sim preset take the sim's expertise. For the rest, GearQuest's expertise weights (new in 1.4) are 3-10x
-- below the sim's wherever both exist, so they are replaced by a multiple of the spec's hit weight per 1%:
--   1    melee damage: 1% fewer dodges is worth the same as 1% fewer misses (no parries from behind).
--   1.5  tanks: from the front it removes parries as well as dodges.
--   0.05 hunters: only their melee swings can be dodged or parried.
-- Casters and healers get none (their hit weight is spell hit).
-- Cross-check: fitted over the 144 item level 98 set pieces, 1% expertise costs about the same item budget
-- as 1% crit (10.1 vs 10.8 Strength-equivalents) and more than 1% hit (6.5).
local EXPERTISE_PER_HIT = {
  WARRIOR = { arms = 1, fury = 1, protection = 1.5 },
  PALADIN = { retribution = 1, protection = 1.5 },
  ROGUE = { assassination = 1, combat = 1, subtlety = 1 },
  DRUID = { feral = 1, bear = 1.5 },
  SHAMAN = { enhancement = 1, enhancement_tank = 1.5 },
  HUNTER = { beast_mastery = 0.05, marksmanship = 0.05, survival = 0.05 },
}
local RESISTS = { "FireResist", "FrostResist", "ArcaneResist", "ShadowResist", "NatureResist" }

-- class file, Pawn class ID, { GearQuest spec key, Pawn spec ID or nil for an extra Forever spec, English label }
local CLASSES = {
  { "WARRIOR", 1, { { "arms", 1 }, { "fury", 2 }, { "protection", 3 } } },
  { "PALADIN", 2, { { "holy", 1 }, { "protection", 2 }, { "retribution", 3 }, { "shockadin", nil, "Shockadin" } } },
  { "HUNTER", 3, { { "beast_mastery", 1 }, { "marksmanship", 2 }, { "survival", 3 } } },
  { "ROGUE", 4, { { "assassination", 1 }, { "combat", 2 }, { "subtlety", 3 } } },
  { "PRIEST", 5, { { "discipline", 1 }, { "holy", 2 }, { "shadow", 3 } } },
  { "SHAMAN", 7, { { "elemental", 1 }, { "enhancement", 2 }, { "restoration", 3 }, { "enhancement_tank", nil, "Enhancement Tank" } } },
  { "MAGE", 8, { { "arcane", 1 }, { "fire", 2 }, { "frost", 3 },
      { "battlemage_arcane", nil, "Battle Mage (Arcane)" }, { "battlemage_fire", nil, "Battle Mage (Fire)" }, { "battlemage_frost", nil, "Battle Mage (Frost)" } } },
  { "WARLOCK", 9, { { "affliction", 1 }, { "demonology", 2 }, { "destruction", 3 } } },
  { "DRUID", 11, { { "balance", 1 }, { "feral", 2 }, { "bear", 3 }, { "restoration", 4 } } },
}

-- Scale names shown in Pawn: "<label> Forever". Pawn's own spec names are retail ones (Outlaw, Guardian), so not used.
local LABELS = {
  beast_mastery = "Beast Mastery", restoration = "Resto", bear = "Bear", feral = "Feral Cat",
  battlemage_arcane = "Battle Mage Arcane", battlemage_fire = "Battle Mage Fire", battlemage_frost = "Battle Mage Frost",
  enhancement_tank = "Enhancement Tank",
}
local function Label(key)
  return LABELS[key] or (key:gsub("_", " "):gsub("^%l", string.upper))
end

local function round(x) return math.floor(x * 10000 + 0.5) / 10000 end

local function convert(cls, row, weights, sim, scale, leveling)
  local out = {}
  for key, raw in pairs(weights) do
    local mult = leveling and LEVELING[key] or 1
    local v = raw * mult
    if key == "resist" then
      for _, r in ipairs(RESISTS) do out[r] = round(v) end
      out.AllResist = round(v * 5)
    elseif MAP[key] then
      out[MAP[key]] = round(v)
    end
  end
  if row.dpsWeight then out.MeleeDps = row.dpsWeight end
  if row.dpsWeightRanged then out.RangedDps = row.dpsWeightRanged end
  if not leveling then
    if NO_WAND_DPS_AT_MAX[cls] then out.RangedDps = nil end
    if sim and sim.mhDps then
      local dps = sim.ohDps and (sim.mhDps + sim.ohDps) / 2 or sim.mhDps
      out.MeleeDps = round(dps * scale)
    end
    if sim and sim.rangedDps then out.RangedDps = round(sim.rangedDps * scale) end
  end
  return out
end

local function serialize(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do if t[k] ~= 0 then parts[#parts + 1] = k .. " = " .. t[k] end end
  return "{ " .. table.concat(parts, ", ") .. " }"
end

local lines = {
  "-- GENERATED by tools/generate_weights.lua; edit that file, not this one.",
  "-- Pawn units: CritRating / HitRating / HasteRating / ExpertiseRating / DodgeRating / ParryRating / BlockRating are per 1%.",
  "local _, PF = ...",
  "PF.Weights = {",
}
for _, c in ipairs(CLASSES) do
  local cls, classID, specs = c[1], c[2], c[3]
  for _, s in ipairs(specs) do
    local key, specID = s[1], s[2]
    local row = assert(GQ.ScoringWeights[cls][key], cls .. "." .. key .. " missing from GearQuest data")
    local levWeights, sim, scale = SimOverlay(cls, key, row.weights, true)
    local maxWeights = SimOverlay(cls, key, row.weights, false)
    local lev = convert(cls, row, levWeights, sim, scale, true)
    local max = convert(cls, row, maxWeights, sim, scale, false)
    local perHit = (EXPERTISE_PER_HIT[cls] or {})[key]
    if perHit and not (sim and sim.expertise) then
      for _, set in ipairs({ lev, max }) do
        if set.HitRating then set.ExpertiseRating = round(set.HitRating * perHit) end
      end
    end
    lines[#lines + 1] = ("  { class = %q, classID = %d, key = %q, specID = %s, label = %s,"):format(
      cls, classID, key, specID and tostring(specID) or "nil", ("%q"):format(Label(key) .. " Forever"))
    lines[#lines + 1] = "    leveling = " .. serialize(lev) .. ","
    lines[#lines + 1] = "    max = " .. serialize(max) .. " },"
  end
end
lines[#lines + 1] = "}"
local f = assert(io.open("Pawn_Forever/Weights.lua", "wb"))
f:write(table.concat(lines, "\n") .. "\n")
f:close()
print("wrote Pawn_Forever/Weights.lua")
