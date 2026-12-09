<#
.SYNOPSIS
    One-command release and local WoW Forever sync helper for Pawn Forever.
.EXAMPLES
    .\tools\release.ps1 -SyncOnly        # Copy Pawn_Forever/ into local WoW Forever AddOns
    .\tools\release.ps1 patch -DryRun    # Preview next patch release without committing
    .\tools\release.ps1 patch            # Bump, test, sync locally, commit, tag, push -> GitHub + CurseForge
    .\tools\release.ps1 1.5.0            # Release explicit version 1.5.0
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Target = "patch",
    [string]$Notes = "",
    [switch]$DryRun,
    [switch]$SyncOnly,
    [switch]$NoSync
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$AddonFolder = "Pawn_Forever"
$TocPath = Join-Path $RepoRoot "$AddonFolder\$AddonFolder.toc"
$ChangelogPath = Join-Path $RepoRoot "CHANGELOG.md"

function Find-Lua {
    foreach ($cand in @(
        "C:\Users\micha\AppData\Local\Programs\LuaJIT\bin\luajit.exe",
        (Get-Command luajit -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
        (Get-Command lua5.1 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
        (Get-Command lua -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
    )) {
        if ($cand -and (Test-Path $cand)) { return $cand }
    }
    throw "Could not find luajit or lua5.1 in PATH."
}

function Find-WowAddOns {
    foreach ($p in @(
        $env:ADDONS,
        $env:WOW_FOREVER_ADDONS,
        "D:\Games\World of Warcraft\_forever_\Interface\AddOns",
        "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns",
        "C:\Program Files\World of Warcraft\_forever_\Interface\AddOns"
    )) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

function Sync-Addon {
    $addons = Find-WowAddOns
    if (-not $addons) {
        Write-Warning "WoW Forever AddOns folder not found; skipping local sync."
        return
    }
    $dst = Join-Path $addons $AddonFolder
    if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
    Copy-Item -Path (Join-Path $RepoRoot $AddonFolder) -Destination $dst -Recurse
    Write-Host "Synced $AddonFolder -> $dst" -ForegroundColor Green
}

Push-Location $RepoRoot
try {
    if ($SyncOnly) {
        Sync-Addon
        exit 0
    }

    $lua = Find-Lua
    $addons = Find-WowAddOns

    $branch = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($branch -ne "main") { throw "Must release from 'main' (currently on '$branch')." }
    $dirty = git status --porcelain
    if ($dirty) { throw "Working tree is not clean. Commit or stash changes first." }

    git fetch --tags origin

    $tocText = Get-Content -Raw $TocPath
    if ($tocText -notmatch '(?m)^## Version:\s*(\d+)\.(\d+)\.(\d+)') {
        throw "Could not parse ## Version from $TocPath"
    }
    $maj = [int]$Matches[1]; $min = [int]$Matches[2]; $pat = [int]$Matches[3]

    switch ($Target.ToLower()) {
        "major" { $next = "$($maj + 1).0.0" }
        "minor" { $next = "$maj.$($min + 1).0" }
        "patch" { $next = "$maj.$min.$($pat + 1)" }
        default {
            $clean = $Target.TrimStart("v")
            if ($clean -notmatch '^\d+\.\d+\.\d+$') {
                throw "Target must be patch, minor, major, or X.Y.Z (got '$Target')."
            }
            $next = $clean
        }
    }

    $tag = "v$next"
    $existingTag = git tag -l $tag
    if ($existingTag) { throw "Tag $tag already exists. Pick a newer version." }

    $clText = Get-Content -Raw $ChangelogPath
    $unrelRegex = [regex]'(?ms)^##\s+Unreleased\s*\r?\n(.*?)(?=^##\s+|\z)'
    $unrelMatch = $unrelRegex.Match($clText)
    $unrelBody = if ($unrelMatch.Success) { $unrelMatch.Groups[1].Value.Trim() } else { "" }

    if ($Notes.Trim()) {
        $body = $Notes.Trim()
    } elseif ($unrelBody) {
        $body = $unrelBody
    } else {
        $prevTag = (git describe --tags --abbrev=0 2>$null)
        $range = if ($prevTag) { "$prevTag..HEAD" } else { "HEAD" }
        $commits = git log $range --no-merges --pretty="format:- %s"
        $body = if ($commits) { ($commits -join "`n") } else { "- Release $next." }
    }

    $today = (Get-Date).ToString("yyyy-MM-dd")
    Write-Host "Next release: $tag ($today)" -ForegroundColor Cyan
    Write-Host $body

    if ($DryRun) {
        Write-Host "`n[DryRun] No files modified, committed, or pushed." -ForegroundColor Yellow
        exit 0
    }

    $newToc = [regex]::Replace($tocText, '(?m)^## Version:\s*.*', "## Version: $next")
    [System.IO.File]::WriteAllText($TocPath, $newToc, (New-Object System.Text.UTF8Encoding($false)))

    if ($unrelMatch.Success) {
        $clText = $clText.Substring(0, $unrelMatch.Index) + $clText.Substring($unrelMatch.Index + $unrelMatch.Length)
    }
    $section = "## $next ($today)`n$body`n`n"
    $firstSec = [regex]::Match($clText, '(?m)^##\s+')
    if ($firstSec.Success) {
        $newCl = $clText.Substring(0, $firstSec.Index) + $section + $clText.Substring($firstSec.Index)
    } else {
        $newCl = $clText.TrimEnd() + "`n`n" + $section
    }
    [System.IO.File]::WriteAllText($ChangelogPath, $newCl, (New-Object System.Text.UTF8Encoding($false)))

    & $lua tools\check_packaging.lua $next
    if ($LASTEXITCODE -ne 0) { throw "check_packaging.lua failed" }

    if ($addons -and (Test-Path (Join-Path $addons "Pawn\PawnCore.lua"))) {
        $env:ADDONS = $addons
        & $lua tools\test_scales.lua
        if ($LASTEXITCODE -ne 0) { throw "test_scales.lua failed" }
        & $lua tools\test_parsing.lua
        if ($LASTEXITCODE -ne 0) { throw "test_parsing.lua failed" }
    } else {
        Write-Warning "Local Pawn addon not found; skipping test_scales.lua & test_parsing.lua."
    }

    if (-not $NoSync) { Sync-Addon }

    git add "$AddonFolder/$AddonFolder.toc" "CHANGELOG.md"
    git commit -m "Release $tag"
    git tag $tag
    git push origin main $tag

    Write-Host "`nPushed $tag! GitHub Actions is now building and publishing to GitHub Releases + CurseForge." -ForegroundColor Green
} finally {
    Pop-Location
}
