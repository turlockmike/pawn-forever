# Contributing to Pawn Forever

## Local Testing in WoW Forever
- Copy `Pawn_Forever/` into `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Pawn_Forever\`.
- **`/reload` reloads everything** (Lua files, `.toc` metadata, and textures/icons like `Icon.tga`) — no need to restart the WoW client after copying updated files.
- To run Lua snippets inside the running client without typing in chat, install `tools/WowBridge` into `Interface\AddOns\WowBridge` and use `tools/wowrun.ps1`.
- Check BugSack after `/reload` and verify `/pff patterns` and `/pff diag`.

## Automated Checks & Offline Tests
Run from the repo root:
- `luajit tools/check_packaging.lua` — standalone check (also run automatically in CI before releasing). Validates `.toc` folder/version/SavedVariables invariants, compiles every Lua file, verifies `Icon.tga` is a valid power-of-two 24/32-bit TGA, checks `CHANGELOG.md` matches the `.toc` version, and ensures `.github/workflows/release.yml` uses `--form-string` (not `-F`) for CurseForge JSON metadata.
- `luajit tools/test_parsing.lua` — verifies tooltip parsing against Pawn alone vs. Pawn + Pawn Forever, including class-gated patterns (needs Pawn installed or `ADDONS` set).
- `luajit tools/test_scales.lua` — verifies scale registration, class templates (Rogue 1H axes, Shaman off-hands), level-60 switching, upgrade migration, and `/pff` commands.
- `luajit tools/check_regexes.lua` (add `--stock` for Pawn alone) — audits patterns across GearQuest Forever's full tooltip dataset.

## Key Invariants
- **Folder vs. Pawn provider name:** The addon folder and saved variables are `Pawn_Forever` / `Pawn_ForeverDB` (distinct from Direcktive's unrelated `PawnForever` addon), while `PROVIDER = "PawnForever"` in `Pawn_Forever/Scales.lua` stays unchanged so existing users keep their Pawn scale visibility inside `PawnCommon.Scales`.
- **Self-disabling patterns:** Every pattern added in `Pawn_Forever/Parsing.lua` must check `not PawnUnderstands(sample)` so it turns off automatically when Pawn adds support upstream.
- **Icon format:** `Pawn_Forever/Icon.tga` must be a power-of-two (`64x64`) 24/32-bit TGA referenced by `## IconTexture:` in `Pawn_Forever/Pawn_Forever.toc` so WoW doesn't display the default red `?`.
- **Changelog format:** Keep `CHANGELOG.md` in reverse-chronological order (newest `## x.y.z (YYYY-MM-DD)` section at the top). CurseForge's Changelog tab only displays the latest file's changelog, so `release.yml` sends the entire versioned `CHANGELOG.md` to CurseForge (stripping `# Changelog`) and only the latest section to GitHub Releases.

## Updating Weights
`Pawn_Forever/Weights.lua` is generated; never edit it by hand. `tools/generate_weights.lua` builds it from two sources:

- **GearQuest Forever** (`<AddOns>/GearQuestForever/_generated/ScoringWeights.generated.lua`): the base for every spec, and the only source for healers, Mage, Warlock, Prot Paladin, Shockadin, Enhancement Tank and Battle Mage.
- **WoWSims Forever** ([github.com/wowsims/forever](https://github.com/wowsims/forever), MIT): measured weights for Strength, Agility, attack power, hit, crit, haste and expertise, copied by hand into `tools/sim_weights.lua` with the commit they came from.

The generator's header comment explains the blending rules: rescaling through the main stat, below-cap hit counting half, Mage/Warlock spell hit, Prot Warrior hit, expertise and the leveling multipliers. `tools/test_scales.lua` asserts each rule.

### When GearQuest Forever or the WoWSims sim updates
1. Regenerate: `luajit tools/generate_weights.lua "<AddOns>/GearQuestForever/_generated/ScoringWeights.generated.lua"`.
2. Compare before trusting it: `git show HEAD:Pawn_Forever/Weights.lua > old.lua`, then `luajit tools/compare_weights.lua old.lua | column -t -s $'	'`. Every value is divided by the spec's main stat, so GearQuest, the sim, Pawn's own HawsJon scale, the old release and the new output line up.
3. If many specs move by the same factor (×14 crit, ×10 hit, ×12 dodge, ×15 parry), the source changed **units**, not balance. That happened in GearQuest 1.4: its weights became per 1%. Read the header of `ScoringWeights.generated.lua` and fix the conversion; don't ship the numbers.
4. Check GearQuest's `GQ.ScoringLeveling`. Since 1.4 it is all 1s ("do not raise these"). Pawn Forever keeps its own leveling multipliers in the generator (`LEVELING`) on purpose, so leave them alone.
5. To pull a newer sim: in the wowsims/forever clone, read each spec's `ui/specs/<class>/<spec>/presets.ts` (feral and bear are in `ui/specs/druid/feral_ep.ts`). Copy the per-rating EP values into `tools/sim_weights.lua` and update the commit in its header. Read the comment above each preset: if it says the gear sat at the hit cap and hit was measured *below* it, set `capped = "below"`; if hit was measured *past* the cap, set `capped = "past"`. Also check the ratings per 1% in `sim/core/base_stats_auto_gen.go` against `SIM_PER_PERCENT`.
6. Sanity limits that held at 1.4.1. Investigate before releasing if one breaks:
   - Melee hit at or below about 1.5× crit (Pawn has no hit cap, so a larger hit value keeps recommending hit after a raider has capped).
   - No negative weights (the sim measured Shadow haste as a small loss; the generator drops it).
   - Tank crit and hit within a few points per 1% of Stamina. GearQuest 1.4.4's Prot Warrior had crit 42 and hit 25, about 10× the sim, and the generator overrides both.
   - Expertise has no cap rule yet. Ret (23 vs crit 16), Enhancement (25 vs 20), Survival (18 vs 16), Prot Warrior and Bear value it above crit; these are the sim's measured values. Revisit if expertise items become common.
7. Run `test_scales.lua`, `test_parsing.lua` and `check_packaging.lua`. Change a `test_scales.lua` assertion only when the rule it checks has changed on purpose, never just to match new output.
8. In the CHANGELOG, list which sim preset each spec uses and every value that moved a lot.

## Reconciling Upstream Pawn Updates
1. Review Pawn's `Readme.md` changelog and inspect `TooltipParsing.lua`, `Localization*.lua`, `ScaleTemplates.lua`, and `Pawn.lua` (especially incompatibility checks and public APIs).
2. Run `test_parsing.lua`, `test_scales.lua`, and `check_regexes.lua` (`--stock` and with Pawn Forever) to see which gaps Pawn closed and whether new Forever tooltip lines appeared.
3. Update `Pawn_Forever/Parsing.lua` and add regression cases to `tools/test_parsing.lua`.

## Releasing (Zero-Touch)
Either option bumps `Pawn_Forever.toc`, promotes `## Unreleased` in `CHANGELOG.md` (or generates notes from commits since the last tag), runs all checks/tests, commits + tags `main`, pre-validates CurseForge `metadata.json` with `jq`, packages `Pawn_Forever-vx.y.z.zip`, creates the GitHub release (with this version's notes), and uploads to CurseForge with the full versioned `CHANGELOG.md` using `curl --form-string`:

1. **One-click in GitHub Actions UI:** Go to **Actions → Release → Run workflow**, choose `patch` / `minor` / `major` (or an explicit version), and click **Run workflow**.
2. **One command locally:** Run `.\tools\release.ps1 patch` (or `minor`, `major`, `1.5.0`; add `-DryRun` to preview or `-SyncOnly` to copy `Pawn_Forever/` into your local WoW Forever `AddOns` folder). Runs `check_packaging.lua`, `test_scales.lua`, and `test_parsing.lua` automatically before pushing.
3. **Manual tag push** still works: bump `Pawn_Forever.toc` + `CHANGELOG.md`, commit, then `git tag vx.y.z && git push origin main vx.y.z`.
4. Never delete or rewrite a pushed release tag if a workflow step fails — fix the workflow and bump a patch version instead.
5. CurseForge's upload API does not update the project avatar — if `media/logo.png` changed, upload it manually under CurseForge project settings.
