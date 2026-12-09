-- Offline test for Pawn_Forever/Scales.lua, Weights.lua, and Commands.lua against Pawn's real ScaleTemplates.lua.
--
--   luajit tools/test_scales.lua
-- Set ADDONS to your Interface/AddOns folder if Pawn isn't in the default Forever install.

local function findAddOns()
  local env = os.getenv("ADDONS"); if env then return env end
  for _, p in ipairs({ "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns", "D:/Games/World of Warcraft/_forever_/Interface/AddOns" }) do
    local f = io.open(p .. "/Pawn/PawnCore.lua", "rb"); if f then f:close(); return p end
  end
  return "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns"
end
local P = findAddOns() .. "/"

GetBuildInfo = function() return "1.60.1", "70790", "", 16001 end
WOW_PROJECT_ID = 99; WOW_PROJECT_CLASSIC = 2; WOW_PROJECT_MAINLINE = 1
strlen = string.len; strsub = string.sub; strlower = string.lower; strupper = string.upper; strmatch = string.match
gmatch = string.gmatch; tremove = table.remove; floor = math.floor; gsub = string.gsub; strfind = string.find
tinsert = table.insert; format = string.format; unpack = unpack or table.unpack
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
GetLocale = function() return "enUS" end
PawnIgnoreStatValue = -1000000

dofile(P .. "Pawn/PawnCore.lua")
assert(PawnCore.IsForever, "PawnCore does not think this is Forever")
dofile(P .. "Pawn/Localization.Core.lua")
dofile(P .. "Pawn/Localization.lua")
dofile(P .. "Pawn/ScaleTemplates.lua")

local CLASS_FILES = {
  [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE",
  [5] = "PRIEST", [7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID",
}
RAID_CLASS_COLORS = {}
for _, f in pairs(CLASS_FILES) do RAID_CLASS_COLORS[f] = { colorStr = "ffff7c0a" } end

PawnCommon = { Scales = {} }
PawnPlayerFullName = "Testchar-Forever"
local visible = {}
local providers = {}
local levelUpHandler
local clearedCache, resetTooltips = 0, 0
local currentClass, currentLevel = "ROGUE", 40

UnitClass = function() return currentClass, currentClass end
UnitLevel = function() return currentLevel end
UnitName = function() return "Testchar" end
CreateFrame = function()
  return {
    RegisterEvent = function() end,
    SetScript = function(_, ev, fn) if ev == "OnEvent" then levelUpHandler = fn end end,
  }
end
C_Timer = { After = function(_, fn) fn() end }
SlashCmdList = {}

function PawnAddPluginScaleProvider(name, _, fn) providers[name] = fn end
function PawnGetProviderScaleName(provider, internal) return '"' .. provider .. '":' .. internal end
function PawnGetClassInfo(classID) return CLASS_FILES[classID], CLASS_FILES[classID] end
function PawnGetSpecializationInfoForClassID(classID, specID)
  local s = PawnLocal.Specs[classID][specID]
  return specID, s.Name, "", s.Icon, s.Role
end
function PawnAddPluginScale(provider, internal, label, color, values)
  local name = PawnGetProviderScaleName(provider, internal)
  PawnCommon.Scales[name] = { Provider = provider, LocalizedName = label, Color = color, Values = values }
end
function PawnIsScaleVisible(name) return visible[name] == true end
function PawnSetScaleVisible(name, v) visible[name] = v and true or false end
function PawnDeleteScale(name) PawnCommon.Scales[name] = nil; visible[name] = nil end
function PawnRecalculateScaleTotal() end
function PawnClearCache() clearedCache = clearedCache + 1 end
function PawnResetTooltips() resetTooltips = resetTooltips + 1 end

local PF = {}
assert(loadfile("Pawn_Forever/Weights.lua"))("Pawn_Forever", PF)
assert(loadfile("Pawn_Forever/Scales.lua"))("Pawn_Forever", PF)
assert(loadfile("Pawn_Forever/Commands.lua"))("Pawn_Forever", PF)

assert(providers["PawnForever"], "provider PawnForever was not registered")

-- Seed stock Rogue scales as visible before first run.
for i = 1, 3 do
  local stock = PawnGetProviderScaleName("Classic", "ROGUE" .. i)
  PawnCommon.Scales[stock] = { Provider = "Classic", Values = {} }
  visible[stock] = true
end

providers["PawnForever"]()

-- 1. All 33 specs loaded in leveling band.
local count = 0
for _, spec in ipairs(PF.Weights) do
  local scale = PawnCommon.Scales[PF.ScaleName(spec)]
  assert(scale, "missing scale " .. spec.label)
  assert(scale.ClassID == spec.classID, "wrong ClassID on " .. spec.label)
  count = count + 1
end
assert(count == 33, "expected 33 scales, got " .. count)
assert(PF.CurrentBand == "leveling", "expected leveling band at level 40")

-- 2. Pawn 2.14.4+: Rogues can use 1H Axes on Forever, while Shamans still cannot dual-wield off-hands.
local combat = PawnCommon.Scales[PawnGetProviderScaleName("PawnForever", "ROGUE2")]
assert(combat.Values.IsAxe == nil, "Rogue Combat should allow 1H Axes on Pawn 2.14.4+")
assert(combat.Values.Is2HAxe == PawnIgnoreStatValue, "Rogue Combat should still disallow 2H Axes")
local enh = PawnCommon.Scales[PawnGetProviderScaleName("PawnForever", "SHAMAN2")]
assert(enh.Values.IsOffHand == PawnIgnoreStatValue, "Shaman should disallow IsOffHand on Forever")
local function near(a, b) return a and math.abs(a - b) < 0.01 end
local enhSim = dofile("tools/sim_weights.lua").SHAMAN.enhancement
assert(near(enh.Values.Agility / enh.Values.Strength, enhSim.agi / enhSim.str), "Enhancement Agility/Strength should follow the sim")
assert(enh.Values.Intellect == 1.5, "Enhancement leveling Intellect should be 1.5 (GearQuest 0.75 x 2 leveling)")

-- 3. Sim-blended weights (tools/sim_weights.lua), rescaled into GearQuest's units through the main stat.
local function scale(id) return PawnCommon.Scales[PawnGetProviderScaleName("PawnForever", id)].Values end
local bear = scale("DRUID3")
-- Bear anchors on Stamina: crit = 0.32687 EP/rating x 14 rating per 1% / 1.01955 sim Stamina x 0.72 GearQuest Stamina.
assert(near(bear.CritRating, 3.2317), "Bear CritRating should come from the sim (3.23)")
assert(near(bear.ExpertiseRating, 1.49088 * 10 / 1.01955 * 0.72), "Bear expertise should come from the sim")
assert(bear.DodgeRating == 8.4, "Bear dodge stays GearQuest's (the sim's dodge is a 0 placeholder)")
assert(bear.Stamina == 2.16, "Bear leveling Stamina should be 2.16 (0.72 x 3)")
local arms = scale("WARRIOR1")
-- Arms hit was measured below the cap: half of 5.03 x 10 / 2.2 = 11.43 Strength per 1%.
assert(near(arms.HitRating, 11.4318), "Arms hit should be half the sim's below-cap value")
assert(arms.HitRating < 1.5 * arms.CritRating, "below-cap hit must not dwarf crit")
local protWarrior = scale("WARRIOR3")
assert(protWarrior.HitRating == protWarrior.CritRating, "Prot Warrior hit (measured past the cap) should equal crit")
assert(protWarrior.CritRating < 10, "Prot Warrior crit must not take GearQuest 1.4.4's 42")
assert(not scale("PRIEST3").HasteRating, "Shadow haste (a loss in the sim) should be dropped, not negative")
local fire = scale("MAGE2")
assert(fire.HitRating > 10 and fire.HitRating < 13, "Mage spell hit should follow the Forever caster sims (~12)")
assert(fire.RangedDps == 7, "Mage leveling wand DPS should remain 7 below level 60")
assert(scale("WARLOCK1").RangedDps == 7, "Warlock leveling wand DPS should remain 7 below level 60")
assert(scale("PRIEST2").RangedDps == 7, "Priest leveling wand DPS should remain 7 below level 60")
assert(scale("ROGUE2").ExpertiseRating > 10, "Combat expertise should come from the sim, not GearQuest's 1.6")

-- 4. FirstRunVisibility swapped stock Rogue scales to Pawn Forever scales.
for i = 1, 3 do
  assert(visible[PawnGetProviderScaleName("PawnForever", "ROGUE" .. i)], "Rogue PF scale " .. i .. " should be visible")
  assert(not visible[PawnGetProviderScaleName("Classic", "ROGUE" .. i)], "Rogue stock scale " .. i .. " should be hidden")
end
assert(Pawn_ForeverDB and Pawn_ForeverDB.setupDone[PawnPlayerFullName], "Pawn_ForeverDB.setupDone should be set")

-- 5. Seamless migration from PawnForever -> Pawn_Forever: fresh Pawn_ForeverDB with existing visible PF scales
-- must NOT re-swap a user's customized visibility (e.g., if they turned stock back on alongside one PF scale).
Pawn_ForeverDB = nil
visible[PawnGetProviderScaleName("Classic", "ROGUE1")] = true
visible[PawnGetProviderScaleName("PawnForever", "ROGUE2")] = false
providers["PawnForever"]()
assert(visible[PawnGetProviderScaleName("Classic", "ROGUE1")], "upgrade migration must not hide user-enabled stock scale")
assert(not visible[PawnGetProviderScaleName("PawnForever", "ROGUE2")], "upgrade migration must not re-enable user-hidden PF scale")

-- 6. Leveling -> level 60 transition refreshes scales and clears Pawn cache.
currentLevel = 60
levelUpHandler(nil, "PLAYER_LEVEL_UP", 60)
assert(PF.CurrentBand == "max", "expected max band at level 60")
assert(PawnCommon.Scales[PawnGetProviderScaleName("PawnForever", "SHAMAN2")].Values.Intellect == 1.105, "Enhancement max Intellect should follow the sim (1.105)")
assert(PawnCommon.Scales[PawnGetProviderScaleName("PawnForever", "DRUID3")].Values.Stamina == 0.72, "Bear max Stamina should be 0.72")
assert(clearedCache == 1 and resetTooltips == 1, "level 60 transition should clear cache and reset tooltips")

-- 6b. Level-60 raid rules: no wand DPS, SpellPenetration, ArmorPenetration, weapon DPS, FeralAp=Ap, Balance school split.
assert(scale("MAGE2").RangedDps == nil, "Mage max RangedDps (wand DPS) should be dropped at level 60")
assert(scale("WARLOCK1").RangedDps == nil, "Warlock max RangedDps (wand DPS) should be dropped at level 60")
assert(scale("PRIEST2").RangedDps == nil, "Priest max RangedDps (wand DPS) should be dropped at level 60")
assert(near(scale("PRIEST3").SpellPenetration, 2.49), "Shadow SpellPenetration should be 2.49")
assert(near(scale("SHAMAN1").SpellPenetration, 1.81), "Elemental SpellPenetration should be 1.81")
assert(near(scale("DRUID1").SpellPenetration, 2.15), "Balance SpellPenetration should average caster sims (2.15)")
assert(near(scale("MAGE2").SpellPenetration, 2.15), "Mage SpellPenetration should average caster sims (2.15)")
assert(near(scale("WARLOCK1").SpellPenetration, 2.15), "Warlock SpellPenetration should average caster sims (2.15)")
assert(near(scale("SHAMAN2").SpellPenetration, 1.545), "Enhancement SpellPenetration should be 1.545")
assert(scale("PALADIN_shockadin").SpellPenetration == nil, "Shockadin (Holy) should have no SpellPenetration")
assert(scale("PRIEST2").SpellPenetration == nil, "Healers should have no SpellPenetration")
assert(scale("WARRIOR1").ArmorPenetration > 0 and scale("ROGUE2").ArmorPenetration > 0 and scale("HUNTER1").ArmorPenetration > 0, "Physical specs should value ArmorPenetration")
assert(scale("HUNTER1").Ap == 0.34 and scale("HUNTER1").Rap == 0.34, "BM Hunter Ap should equal Rap (0.34)")
assert(scale("HUNTER1").RangedDps == 3.29 and scale("HUNTER2").RangedDps == 3.29, "BM/MM Hunter max RangedDps should be 3.29")
assert(scale("DRUID3").FeralAp == scale("DRUID3").Ap and near(scale("DRUID3").MeleeDps, 1.8957), "Bear FeralAp should equal Ap and MeleeDps should follow sim")
assert(scale("DRUID2").FeralAp == scale("DRUID2").Ap and near(scale("DRUID2").MeleeDps, 3.2011), "Cat FeralAp should equal Ap and MeleeDps should follow sim")
local bal = scale("DRUID1")
assert(bal.ArcaneSpellDamage == 0.62 and bal.NatureSpellDamage == 0.38 and bal.Intellect == 0.23 and bal.Mp5 == 0.08, "Balance max secondary stats should follow sim")

-- 7. Slash commands: /pff stock & /pff forever.
assert(SLASH_PAWN_FOREVER1 == "/pff" and SLASH_PAWN_FOREVER2 == "/pawn_forever", "slash commands should be /pff and /pawn_forever")
SlashCmdList.PAWN_FOREVER("stock")
assert(visible[PawnGetProviderScaleName("Classic", "ROGUE1")], "/pff stock should show stock scale")
assert(not visible[PawnGetProviderScaleName("PawnForever", "ROGUE1")], "/pff stock should hide PF scale")
SlashCmdList.PAWN_FOREVER("forever")
assert(visible[PawnGetProviderScaleName("PawnForever", "ROGUE1")], "/pff forever should show PF scale")
assert(not visible[PawnGetProviderScaleName("Classic", "ROGUE1")], "/pff forever should hide stock scale")

print("all scale & command checks passed (" .. count .. " specs)")
