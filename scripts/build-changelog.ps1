[CmdletBinding()]
param(
    [string]$ChangelogPath = "CHANGELOG.md",

    [string]$OutputPath = "Data/Changelog.lua",

    # Number of released versions included in the in-game changelog window.
    [int]$MaxVersions = 8
)

# Generates Data/Changelog.lua from CHANGELOG.md (Keep a Changelog format) for the
# in-game changelog window. [Unreleased] is skipped. Markdown is converted to WoW
# escape codes: **bold** -> white, `code` -> gold.
# Bullets that end with <!-- dev --> are project-only (scripts, build, repo) and are
# left out of the window, and so is a version with only such bullets; the HTML comment stays hidden on CurseForge too.

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Resolve-ProjectPath {
    param([string]$Path)

    if ([System.IO.Path]::IsPathRooted($Path)) {
        return $Path
    }

    return Join-Path (Get-Location).Path $Path
}

function Convert-MarkdownText {
    param([string]$Text)

    # A literal "|" starts an escape sequence in WoW font strings.
    $text = [regex]::Replace($Text, '<!--.*?-->', '')
    $text = $text.Replace("|", "||")
    $text = [regex]::Replace($text, '\*\*(.+?)\*\*', '|cffffffff$1|r')
    $text = [regex]::Replace($text, '`([^`]+)`', '|cffffd100$1|r')
    $text = [regex]::Replace($text, '\[([^\]]+)\]\([^)]+\)', '$1')
    return $text.Trim()
}

function Format-LuaString {
    param([string]$Text)

    $level = 1
    while ($Text.Contains("]" + ("=" * $level) + "]")) {
        $level++
    }
    $eq = "=" * $level
    return "[$eq[$Text]$eq]"
}

$resolvedChangelog = Resolve-ProjectPath -Path $ChangelogPath
$resolvedOutput = Resolve-ProjectPath -Path $OutputPath

if (-not (Test-Path -LiteralPath $resolvedChangelog -PathType Leaf)) {
    throw "File not found: $resolvedChangelog"
}

$lines = [System.IO.File]::ReadAllLines($resolvedChangelog, [System.Text.Encoding]::UTF8)

$versions = New-Object System.Collections.Generic.List[object]
$current = $null
$section = $null
$lastItems = $null

foreach ($line in $lines) {
    $versionMatch = [regex]::Match($line, '^## \[(?<version>[^\]]+)\](?:\s*-\s*(?<date>\S+))?')
    if ($versionMatch.Success) {
        $section = $null
        $lastItems = $null
        if ($versionMatch.Groups["version"].Value -eq "Unreleased") {
            $current = $null
            continue
        }
        $current = [pscustomobject]@{
            Version  = $versionMatch.Groups["version"].Value
            Date     = $versionMatch.Groups["date"].Value
            Sections = New-Object System.Collections.Generic.List[object]
        }
        $versions.Add($current)
        continue
    }

    if ($null -eq $current) {
        continue
    }

    $sectionMatch = [regex]::Match($line, '^###\s+(?<title>.+?)\s*$')
    if ($sectionMatch.Success) {
        $section = [pscustomobject]@{
            Title = $sectionMatch.Groups["title"].Value
            Items = New-Object System.Collections.Generic.List[string]
        }
        $current.Sections.Add($section)
        $lastItems = $section.Items
        continue
    }

    $itemMatch = [regex]::Match($line, '^\s*[-*]\s+(?<text>.+?)\s*$')
    if ($itemMatch.Success -and $null -ne $section) {
        $text = $itemMatch.Groups["text"].Value
        if ($text -match '<!--\s*dev\s*-->') {
            # Project-only entry: skip it and any continuation lines.
            $lastItems = $null
            continue
        }
        $section.Items.Add($text)
        $lastItems = $section.Items
        continue
    }

    # Indented continuation of the previous bullet.
    if ($null -ne $lastItems -and $lastItems.Count -gt 0 -and $line -match '^\s+\S') {
        $lastItems[$lastItems.Count - 1] = $lastItems[$lastItems.Count - 1] + " " + $line.Trim()
    }
}

if ($versions.Count -eq 0) {
    throw "No released versions found in $ChangelogPath."
}

# Versions with only project entries have nothing to show in the game.
$versions = @($versions | Where-Object { @($_.Sections | Where-Object { $_.Items.Count -gt 0 }).Count -gt 0 } | Select-Object -First $MaxVersions)

$out = New-Object System.Collections.Generic.List[string]
$out.Add("-- Generado por scripts/build-changelog.ps1 desde CHANGELOG.md. No editar a mano.")
$out.Add("local _, TED = ...")
$out.Add("")
$out.Add("TED.Changelog = {")
foreach ($version in $versions) {
    $out.Add("  {")
    $out.Add("    version = `"$($version.Version)`",")
    $out.Add("    date = `"$($version.Date)`",")
    $out.Add("    sections = {")
    foreach ($sec in $version.Sections) {
        if ($sec.Items.Count -eq 0) {
            continue
        }
        $out.Add("      {")
        $out.Add("        title = $(Format-LuaString -Text $sec.Title),")
        $out.Add("        items = {")
        foreach ($item in $sec.Items) {
            $out.Add("          $(Format-LuaString -Text (Convert-MarkdownText -Text $item)),")
        }
        $out.Add("        },")
        $out.Add("      },")
    }
    $out.Add("    },")
    $out.Add("  },")
}
$out.Add("}")

$dir = Split-Path -Parent $resolvedOutput
if (-not (Test-Path -LiteralPath $dir)) {
    New-Item -ItemType Directory -Path $dir | Out-Null
}

[System.IO.File]::WriteAllText($resolvedOutput, (($out -join "`r`n") + "`r`n"), [System.Text.UTF8Encoding]::new($false))
Write-Host "Changelog data: $OutputPath ($($versions.Count) versions)"
