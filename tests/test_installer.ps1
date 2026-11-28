<#
.SYNOPSIS
    Checks the logic of install.ps1 without touching TeamSpeak.

.DESCRIPTION
    Loads the functions of install.ps1 (the installer itself is not run) and verifies
    argument handling, profile selection and the editing of TeamSpeak's settings JSON.
    Works in Windows PowerShell 5.1 and in PowerShell 7:

        powershell -ExecutionPolicy Bypass -File tests\test_installer.ps1
        pwsh tests/test_installer.ps1
#>

$ErrorActionPreference = "Stop"
$installer = Join-Path (Split-Path $PSScriptRoot -Parent) "install.ps1"

# --- "irm ... | iex" -----------------------------------------------------------------------
# The documented one-liner pipes the script text into Invoke-Expression, where no parameter is
# bound. Run it that way first: with APPDATA cleared the installer stops at its Windows check,
# which proves that the param block and the script body were accepted.
$savedAppDataForIex = $env:APPDATA
$iexResult = "no error"
try {
    $env:APPDATA = ""
    & { Invoke-Expression (Get-Content -Raw $installer) }
} catch {
    $iexResult = $_.Exception.Message
} finally {
    $env:APPDATA = $savedAppDataForIex
}
$ast = [System.Management.Automation.Language.Parser]::ParseFile($installer, [ref]$null, [ref]$null)
foreach ($definition in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)) {
    . ([scriptblock]::Create($definition.Extent.Text))
}

# The script-level values the functions rely on.
$ExtId = "dev.custom.discord"
$Palettes = @("Dark", "Black")
$Themes = [ordered]@{
    "Dark"         = @{ Name = "Discord Dark";            File = "discord.css" }
    "DarkBanners"  = @{ Name = "Discord Dark + Banners";  File = "discord-banners.css" }
    "Black"        = @{ Name = "Discord Black";           File = "discord-black.css" }
    "BlackBanners" = @{ Name = "Discord Black + Banners"; File = "discord-black-banners.css" }
}
function Write-Color { param($Text, $Color, [switch]$NoNewline) $script:log += $Text }

$script:passed = 0
$script:failed = 0
function Check {
    param([string]$Name, $Actual, $Expected)
    if ("$Actual" -ceq "$Expected") {
        $script:passed++
    } else {
        $script:failed++
        Write-Host "FAIL  $Name`n      got : $Actual`n      want: $Expected" -ForegroundColor Red
    }
}

# --- Which action do the arguments ask for? ------------------------------------------------
function Get-ActionFor {
    param([int]$P = 0, [string]$T = "", [bool]$F = $false, [bool]$U = $false, [bool]$B = $false)
    $script:log = ""
    $Preset = $P; $Theme = $T; $FilesOnly = $F; $Uninstall = $U; $Banners = $B
    try {
        $result = Get-RequestedAction
        return "$($result.Action)/$($result.ThemeKey)"
    } catch {
        return "THROW: $($_.Exception.Message)"
    }
}
Check "the script runs through Invoke-Expression" ($iexResult -like "This installer supports Windows only*") "True"

$conflict = "THROW: Use only one of -Theme, -FilesOnly and -Uninstall."
Check "no arguments open the menu"       (Get-ActionFor)                    "Menu/"
Check "-Theme Dark"                      (Get-ActionFor -T Dark)            "Install/Dark"
Check "-Theme Black"                     (Get-ActionFor -T Black)           "Install/Black"
Check "-Theme is case-insensitive"       (Get-ActionFor -T black)           "Install/Black"
Check "-Theme Dark -Banners"             (Get-ActionFor -T Dark -B $true)   "Install/DarkBanners"
Check "-Theme Black -Banners"            (Get-ActionFor -T Black -B $true)  "Install/BlackBanners"
Check "-Banners needs -Theme"            (Get-ActionFor -B $true)           "THROW: -Banners goes together with -Theme, for example: -Theme Black -Banners."
Check "unknown -Theme is rejected"       (Get-ActionFor -T Neon)            "THROW: Unknown theme 'Neon'. Use -Theme Dark or -Theme Black (add -Banners for channel pictures)."
Check "-FilesOnly"                       (Get-ActionFor -F $true)           "FilesOnly/"
Check "-Uninstall"                       (Get-ActionFor -U $true)           "Uninstall/"
foreach ($number in 1, 3, 5) {
    Check "v2.0 -Preset $number installs Discord Dark" (Get-ActionFor -P $number) "Install/Dark"
}
foreach ($number in 2, 4, 6) {
    Check "v2.0 -Preset $number installs Discord Dark + Banners" (Get-ActionFor -P $number) "Install/DarkBanners"
}
Check "v2.0 -Preset 7 copies files only" (Get-ActionFor -P 7)               "FilesOnly/"
Check "v2.0 -Preset 8 uninstalls"        (Get-ActionFor -P 8)               "Uninstall/"
Check "-Uninstall wins over -Preset"     (Get-ActionFor -P 4 -U $true)      "Uninstall/"
Check "-Theme wins over -Preset"         (Get-ActionFor -P 8 -T Black)      "Install/Black"
Check "-Theme with -Uninstall"           (Get-ActionFor -T Dark -U $true)   $conflict
Check "-FilesOnly with -Uninstall"       (Get-ActionFor -F $true -U $true)  $conflict
$null = Get-ActionFor -P 4
Check "old layout presets are explained" ($script:log -match "-Preset 4: the Rail and Wide layouts") "True"
$null = Get-ActionFor -P 2
Check "-Preset 2 needs no explanation"   $script:log ""
$null = Get-ActionFor -P 1
Check "-Preset 1 needs no explanation"   $script:log ""

# --- Plain characters instead of \u00XX escapes ---------------------------------------------
$backslash = [string][char]92
function Get-Escape { param([string]$Hex) return $backslash + "u00" + $Hex }
$lt = Get-Escape "3c"; $gt = Get-Escape "3e"; $amp = Get-Escape "26"; $apos = Get-Escape "27"
Check "escapes become characters"    (ConvertTo-PlainJsonEscapes ('{"a":"x ' + $lt + ' y ' + $gt + ' z ' + $amp + ' it' + $apos + 's"}')) '{"a":"x < y > z & it''s"}'
Check "upper-case hex digits"        (ConvertTo-PlainJsonEscapes ('{"a":"' + (Get-Escape "3C") + (Get-Escape "3E") + '"}')) '{"a":"<>"}'
$literal = '{"a":"lit ' + $backslash + $lt + ' here"}'
Check "escaped backslash is kept"    (ConvertTo-PlainJsonEscapes $literal) $literal
Check "two backslashes, then escape" (ConvertTo-PlainJsonEscapes ('{"a":"' + $backslash + $backslash + $amp + '"}')) ('{"a":"' + $backslash + $backslash + '&"}')
$odd = '{"a":"' + $backslash + $backslash + $backslash + $amp + '"}'
Check "three backslashes are kept"   (ConvertTo-PlainJsonEscapes $odd) $odd
$other = '{"a":"' + $backslash + 'u0416 ' + $backslash + 'u0022 ' + $backslash + 'n"}'
Check "other escapes are kept"       (ConvertTo-PlainJsonEscapes $other) $other

# --- Editing general_settings -----------------------------------------------------------------
# install.ps1 has two implementations: System.Text.Json (PowerShell 7) and ConvertFrom-Json
# (Windows PowerShell 5.1). Run the second one everywhere by disabling the type check.
$legacy = (Get-Command Get-UpdatedSettingsJson).Definition.Replace('"System.Text.Json.Nodes.JsonNode" -as [type]', '$false')
Set-Item function:Get-UpdatedSettingsJsonLegacy ([scriptblock]::Create($legacy))

$black = "dev.custom.discord//Discord Black"
foreach ($implementation in "Get-UpdatedSettingsJson", "Get-UpdatedSettingsJsonLegacy") {
    $json = & $implementation -StyleId $black -Json '{"appearance":{"user_style":"dev.custom.discord//Discord Rail + Banners","show_servertree_channel_banners":true,"zoom":1.25},"workflow":{"keepActiveItemsInList":true,"x":[1,2]},"other":{"name":"Tom & Jerry"}}'
    Check "$implementation switches the theme" $json '{"appearance":{"user_style":"dev.custom.discord//Discord Black","show_servertree_channel_banners":true,"zoom":1.25},"workflow":{"keepActiveItemsInList":false,"x":[1,2]},"other":{"name":"Tom & Jerry"}}'

    $json = & $implementation -StyleId $black -Json '{"other":1}'
    Check "$implementation creates missing sections" $json '{"other":1,"appearance":{"user_style":"dev.custom.discord//Discord Black","show_servertree_channel_banners":true},"workflow":{"keepActiveItemsInList":false}}'

    $json = & $implementation -StyleId $black -Json '{"appearance":{"show_servertree_channel_banners":false},"workflow":{}}'
    Check "$implementation turns channel banners on" $json '{"appearance":{"show_servertree_channel_banners":true,"user_style":"dev.custom.discord//Discord Black"},"workflow":{"keepActiveItemsInList":false}}'

    $json = & $implementation -StyleId "" -Json '{"appearance":{"user_style":"dev.custom.discord//Discord Dark","show_servertree_channel_banners":true},"workflow":{"keepActiveItemsInList":false}}'
    Check "$implementation uninstall resets the theme" $json '{"appearance":{},"workflow":{"keepActiveItemsInList":true}}'

    $json = & $implementation -StyleId "" -Json '{"appearance":{"user_style":"com.other.theme//Neon"},"workflow":{"keepActiveItemsInList":false}}'
    Check "$implementation uninstall keeps another extension's theme" $json '{"appearance":{"user_style":"com.other.theme//Neon"},"workflow":{"keepActiveItemsInList":true}}'

    $json = & $implementation -StyleId "" -Json '{"appearance":{},"workflow":{}}'
    Check "$implementation uninstall without a selected theme" $json '{"appearance":{},"workflow":{"keepActiveItemsInList":true}}'

    $json = try { & $implementation -StyleId $black -Json '[1,2]' } catch { "THROW: $($_.Exception.Message)" }
    Check "$implementation rejects a non-object document" $json "THROW: general_settings is not a JSON object."

    $json = try { $null = & $implementation -StyleId $black -Json '{"broken":'; "no error" } catch { "THROW" }
    Check "$implementation rejects malformed JSON" $json "THROW"
}

if ("System.Text.Json.Nodes.JsonNode" -as [type]) {
    $tricky = '{"t":"2025-11-28T13:59:00+02:00","big":12345678901234567890,"e":1e-7,"A":1,"a":2,"appearance":{},"workflow":{}}'
    $json = Get-UpdatedSettingsJson -StyleId "dev.custom.discord//Discord Dark" -Json $tricky
    Check "unrelated values survive untouched (PowerShell 7)" $json '{"t":"2025-11-28T13:59:00+02:00","big":12345678901234567890,"e":1e-7,"A":1,"a":2,"appearance":{"user_style":"dev.custom.discord//Discord Dark","show_servertree_channel_banners":true},"workflow":{"keepActiveItemsInList":false}}'
}

# --- Profile selection ---------------------------------------------------------------------------
$savedAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path ([System.IO.Path]::GetTempPath()) "ts6-theme-test"
    Check "no profile yet: Default"         (Select-TargetProfile -Profiles @() -RequestedName "" -AllowInteractive $false) (Join-Path $env:APPDATA "TeamSpeak\Default")
    Check "a single profile"                (Select-TargetProfile -Profiles @("/p/Work") -RequestedName "" -AllowInteractive $false) "/p/Work"
    Check "several profiles: Default wins"  (Select-TargetProfile -Profiles @("/p/Alpha", "/p/Default", "/p/Zed") -RequestedName "" -AllowInteractive $false) "/p/Default"
    Check "several profiles, no Default"    (Select-TargetProfile -Profiles @("/p/Alpha", "/p/Zed") -RequestedName "" -AllowInteractive $false) "/p/Alpha"
    Check "by name, ignoring case"          (Select-TargetProfile -Profiles @("/p/Alpha", "/p/Zed") -RequestedName "zed" -AllowInteractive $false) "/p/Zed"
    $result = try { Select-TargetProfile -Profiles @("/p/Alpha") -RequestedName "Nope" -AllowInteractive $false } catch { "THROW: $($_.Exception.Message)" }
    Check "unknown profile name"            $result "THROW: TeamSpeak profile 'Nope' was not found. Available profiles: Alpha"
} finally {
    $env:APPDATA = $savedAppData
}

Write-Host "passed: $script:passed, failed: $script:failed"
if ($script:failed -gt 0) { exit 1 }
