-- Side-by-side check of the level-60 weights, every value divided by the spec's main stat so sources with different
-- scales line up. Rows per spec: GearQuest's raw table, the WoWSims preset (tools/sim_weights.lua), Pawn's own
-- Forever scale by HawsJon, the current Pawn_Forever/Weights.lua and, optionally, an older Weights.lua.
--
-- Usage (from the repo root):
--   luajit tools/compare_weights.lua                      -- current weights vs the sources
--   git show v1.4.0:Pawn_Forever/Weights.lua > old.lua
--   luajit tools/compare_weights.lua old.lua              -- adds the old release as a row
-- Set ADDONS to your Interface/AddOns folder if it isn't the default Forever install (needs Pawn and GearQuestForever).
-- Pipe through `column -t -s $'\t'` to align the columns.

local function findAddOns()
  local env = os.getenv("ADDONS"); if env then return env end
  for _, p in ipairs({ "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns", "D:/Games/World of Warcraft/_forever_/Interface/AddOns" }) do
    local f = io.open(p .. "/Pawn/PawnCore.lua", "rb"); if f then f:close(); return p end
  end
  return "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns"
end
local ADDONS = findAddOns()
local OLD = arg[1]

-- Load Pawn's HawsJon scales with just enough of Pawn stubbed out.
PawnCore = { IsForever = true }
PawnLocal = setmetatable({}, { __index = function() return {} end })
PawnClassicScaleProviderOptions = {}
PawnIgnoreStatValue = -1000000
SECONDARYHANDSLOT = "OffHand"
UnitClass = function() return "Mage", "MAGE", 8 end
PawnGetClassInfo = function() return "Class" end
local HJ = {}
function PawnAddPluginScaleFromTemplate(_, classID, specID, values)
  if specID then HJ[classID .. ":" .. specID] = values end
  return {}
end
function PawnAddPluginScaleProvider(_, _, addScales) addScales() end
setmetatable(_G, { __index = function(_, k) if type(k) == "string" and k:match("^Pawn") then return function() end end end })
assert(loadfile(ADDONS .. "/Pawn/ClassicHawsJon.lua"))()
setmetatable(_G, nil)

local GQ = {}; assert(loadfile(ADDONS .. "/GearQuestForever/_generated/ScoringWeights.generated.lua"))(nil, GQ)
local SIM = dofile("tools/sim_weights.lua")
local function loadWeights(path) local t = {}; assert(loadfile(path))(nil, t); return t.Weights end
local CUR = loadWeights("Pawn_Forever/Weights.lua")
local OLDW = OLD and loadWeights(OLD)

-- class, Pawn class ID, spec key, Pawn spec ID, main stat
local SPECS = {
  { "WARRIOR", 1, "arms", 1, "Strength" }, { "WARRIOR", 1, "fury", 2, "Strength" }, { "WARRIOR", 1, "protection", 3, "Stamina" },
  { "PALADIN", 2, "holy", 1, "Healing" }, { "PALADIN", 2, "protection", 2, "Stamina" }, { "PALADIN", 2, "retribution", 3, "Strength" },
  { "HUNTER", 3, "beast_mastery", 1, "Agility" }, { "HUNTER", 3, "marksmanship", 2, "Agility" }, { "HUNTER", 3, "survival", 3, "Agility" },
  { "ROGUE", 4, "assassination", 1, "Agility" }, { "ROGUE", 4, "combat", 2, "Agility" }, { "ROGUE", 4, "subtlety", 3, "Agility" },
  { "PRIEST", 5, "discipline", 1, "Healing" }, { "PRIEST", 5, "holy", 2, "Healing" }, { "PRIEST", 5, "shadow", 3, "SpellDamage" },
  { "SHAMAN", 7, "elemental", 1, "SpellDamage" }, { "SHAMAN", 7, "enhancement", 2, "Strength" }, { "SHAMAN", 7, "restoration", 3, "Healing" },
  { "MAGE", 8, "arcane", 1, "SpellDamage" }, { "MAGE", 8, "fire", 2, "SpellDamage" }, { "MAGE", 8, "frost", 3, "SpellDamage" },
  { "WARLOCK", 9, "affliction", 1, "SpellDamage" }, { "WARLOCK", 9, "demonology", 2, "SpellDamage" }, { "WARLOCK", 9, "destruction", 3, "SpellDamage" },
  { "DRUID", 11, "balance", 1, "SpellDamage" }, { "DRUID", 11, "feral", 2, "Agility" }, { "DRUID", 11, "bear", 3, "Stamina" }, { "DRUID", 11, "restoration", 4, "Healing" },
}
local KEYMAP = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", ap = "Ap", rap = "Rap",
  crit = "CritRating", hit = "HitRating", haste = "HasteRating", expertise = "ExpertiseRating",
  armorPen = "ArmorPenetration", spellPen = "SpellPenetration", dodge = "DodgeRating",
  parry = "ParryRating", mp5 = "Mp5", sp = "SpellDamage", heal = "Healing", defense = "DefenseRating", armor = "Armor" }
local SIM_PER_PERCENT = { hit = 10, crit = 14, haste = 10, expertise = 10 }
local COLS = { "Strength", "Agility", "Stamina", "Intellect", "Spirit", "Ap", "Mp5", "CritRating", "HitRating", "HasteRating",
  "ExpertiseRating", "ArmorPenetration", "SpellPenetration", "DodgeRating", "ParryRating", "DefenseRating", "Armor", "MeleeDps", "RangedDps" }
local SHORT = { Healing = "Heal", SpellDamage = "SP", Strength = "Str", Agility = "Agi", Stamina = "Sta", Intellect = "Int",
  Spirit = "Spi", Ap = "AP", Mp5 = "Mp5", CritRating = "Crit%", HitRating = "Hit%", HasteRating = "Haste%",
  ExpertiseRating = "Exp%", ArmorPenetration = "ArP", SpellPenetration = "SPen", DodgeRating = "Dodge%", ParryRating = "Parry%",
  DefenseRating = "Def", Armor = "Armor", MeleeDps = "DPS", RangedDps = "RDPS" }

local function fromGQ(row)
  local o = { MeleeDps = row.dpsWeight, RangedDps = row.dpsWeightRanged }
  for k, v in pairs(row.weights) do if KEYMAP[k] then o[KEYMAP[k]] = v end end
  return o
end
local function fromSim(sim)
  local o = {}
  for k, v in pairs(sim) do if KEYMAP[k] and type(v) == "number" then o[KEYMAP[k]] = v * (SIM_PER_PERCENT[k] or 1) end end
  if sim.mhDps then o.MeleeDps = sim.ohDps and (sim.mhDps + sim.ohDps) / 2 or sim.mhDps end
  if sim.rangedDps then o.RangedDps = sim.rangedDps end
  return o
end
local function fromHawsJon(v)
  local o = {}
  for k, x in pairs(v) do o[k] = x end
  -- Forever items have one crit/hit/haste line; Pawn's caster scales weigh it as the spell version.
  for _, p in ipairs({ { "CritRating", "SpellCritRating" }, { "HitRating", "SpellHitRating" }, { "HasteRating", "SpellHasteRating" } }) do
    o[p[1]] = math.max(o[p[1]] or 0, o[p[2]] or 0)
  end
  return o
end
local function maxOf(list, cls, key)
  if not list then return nil end
  for _, s in ipairs(list) do if s.class == cls and s.key == key then return s.max end end
end
local function fmt(x)
  if not x or x == 0 then return "-" end
  if math.abs(x) >= 10 then return ("%.0f"):format(x) elseif math.abs(x) >= 1 then return ("%.1f"):format(x) end
  return ("%.2f"):format(x)
end

local header = { "spec", "source" }
for _, c in ipairs(COLS) do header[#header + 1] = SHORT[c] end
print(table.concat(header, "\t"))
for _, s in ipairs(SPECS) do
  local cls, classID, key, specID, main = s[1], s[2], s[3], s[4], s[5]
  local sim = SIM[cls] and SIM[cls][key]
  local rows = {
    { "GearQuest", fromGQ(GQ.ScoringWeights[cls][key]) },
    { "WoWSims", sim and fromSim(sim) },
    { "HawsJon", HJ[classID .. ":" .. specID] and fromHawsJon(HJ[classID .. ":" .. specID]) },
    { "old", maxOf(OLDW, cls, key) },
    { "CURRENT", maxOf(CUR, cls, key) },
  }
  for _, r in ipairs(rows) do
    if r[2] then
      local m = r[2][main]
      if not m or m == 0 then m = 1 end
      local line = { ("%s %s (%s=1)"):format(cls, key, SHORT[main]), r[1] }
      for _, c in ipairs(COLS) do line[#line + 1] = fmt((r[2][c] or 0) / m) end
      print(table.concat(line, "\t"))
    end
  end
end
