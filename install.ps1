<#
.SYNOPSIS
    Discord Classic Dark theme installer for TeamSpeak 6 (v3.1).

.DESCRIPTION
    Installs the dev.custom.discord theme extension into TeamSpeak 6 and
    optionally activates one of its themes in settings.db:
      Discord Dark   - classic Discord dark gray
      Discord Black  - the same layout on a pitch-black background
    Each of them comes with flat channel rows or, as "+ Banners", with the
    channel banner pictures of the server.
    Without -Theme, -FilesOnly, -Uninstall or -Preset an interactive menu is shown.

.PARAMETER Preset
    Deprecated. Accepted so that commands written for v2.0 keep working:
      1, 3, 5 = Discord Dark             2, 4, 6 = Discord Dark + Banners
      (the Rail and Wide layouts of v2.0 were merged into the standard one)
      7       = same as -FilesOnly       8       = same as -Uninstall

.PARAMETER Theme
    Theme to activate: Dark or Black.

.PARAMETER Banners
    Together with -Theme: activate the "+ Banners" variant, which shows the
    channel banner pictures.

.PARAMETER FilesOnly
    Copy the extension files only and keep the currently active theme.

.PARAMETER Uninstall
    Remove the installed extension and restore the default TeamSpeak style.

.PARAMETER ProfileName
    TeamSpeak profile folder name inside %APPDATA%\TeamSpeak (default: Default).

.PARAMETER SourceDir
    Local path to the extension\ folder (auto-detected when run from a cloned repo).

.PARAMETER RepoArchiveUrl
    GitHub repository branch ZIP archive URL used by remote irm | iex installs.

.PARAMETER AutoRestart
    Gracefully close TeamSpeak 6 (flushing SQLite WAL) and relaunch after setup.

.PARAMETER NoRestart
    Do not close or relaunch a running TeamSpeak 6 process.

.EXAMPLE
    .\install.ps1
    .\install.ps1 -Theme Black -AutoRestart
    .\install.ps1 -Theme Dark -Banners -AutoRestart
    .\install.ps1 -Uninstall -AutoRestart
#>

[CmdletBinding()]
param(
    [ValidateRange(0, 8)]
    [int]$Preset = 0,
    [string]$Theme = "",
    [switch]$Banners,
    [switch]$FilesOnly,
    [switch]$Uninstall,
    [string]$ProfileName = "",
    [string]$SourceDir = "",
    [string]$RepoArchiveUrl = "",
    [switch]$AutoRestart,
    [switch]$NoRestart
)

# GitHub repository used for remote installation (irm ... | iex):
$DefaultRepoSlug = "Roskud/teamspeak6-discord-theme"
$ExtId = "dev.custom.discord"
$ThemeVersion = "3.1.0"

# Keep in sync with src/manifest.json ("python scripts/build.py --check" verifies it).
$Palettes = @("Dark", "Black")
$Themes = [ordered]@{
    "Dark"         = @{ Name = "Discord Dark";            File = "discord.css";               Tag = "Classic Discord dark gray, flat channel rows" }
    "DarkBanners"  = @{ Name = "Discord Dark + Banners";  File = "discord-banners.css";       Tag = "Classic dark gray, channels with banner pictures" }
    "Black"        = @{ Name = "Discord Black";           File = "discord-black.css";         Tag = "Pitch black like in a cave, flat channel rows" }
    "BlackBanners" = @{ Name = "Discord Black + Banners"; File = "discord-black-banners.css"; Tag = "Pitch black, channels with banner pictures" }
}

function Write-Color {
    param(
        [string]$Text,
        [ConsoleColor]$Color = [ConsoleColor]::Gray,
        [switch]$NoNewline
    )
    Write-Host $Text -ForegroundColor $Color -NoNewline:$NoNewline
}

function Show-Banner {
    try { Clear-Host } catch {}
    Write-Color "====================================================================`n" "Cyan"
    Write-Color "   Discord Classic Dark for TeamSpeak 6 - Theme Installer (v$ThemeVersion)`n" "White"
    Write-Color "====================================================================`n`n" "Cyan"
}

function Assert-Windows {
    if ([string]::IsNullOrWhiteSpace($env:APPDATA)) {
        throw "This installer supports Windows only (APPDATA is not set). On other systems copy the 'extension' folder into your TeamSpeak profile by hand - see the README."
    }
}

function Get-RequestedAction {
    # Result: @{ Action = "Menu" | "Install" | "FilesOnly" | "Uninstall"; ThemeKey = <key of $Themes> }
    $requested = @()
    if ($Uninstall) { $requested += "Uninstall" }
    if ($FilesOnly) { $requested += "FilesOnly" }
    $themeKey = ""
    if (-not [string]::IsNullOrEmpty($Theme)) {
        # -Theme carries no [ValidateSet]: an attribute on a parameter that was not passed makes
        # "irm ... | iex" fail before the script starts. Check the value here instead.
        $palette = @($Palettes) | Where-Object { $_ -ieq $Theme.Trim() } | Select-Object -First 1
        if (-not $palette) {
            throw "Unknown theme '$Theme'. Use -Theme $($Palettes -join ' or -Theme ') (add -Banners for channel pictures)."
        }
        $themeKey = $palette
        if ($Banners) { $themeKey = $palette + "Banners" }
        $requested += "Install"
    } elseif ($Banners -and $Preset -eq 0 -and $requested.Count -eq 0) {
        throw "-Banners goes together with -Theme, for example: -Theme Black -Banners."
    }
    if ($requested.Count -gt 1) {
        throw "Use only one of -Theme, -FilesOnly and -Uninstall."
    }
    if ($requested.Count -eq 1) {
        if ($Preset -ne 0) {
            Write-Color "[i] -Preset is deprecated and ignored when -Theme, -FilesOnly or -Uninstall is given.`n" "Yellow"
        }
        return @{ Action = $requested[0]; ThemeKey = $themeKey }
    }

    # Numbering of the v2.0 installer:
    # 1 Dark, 2 Dark + Banners, 3 Rail, 4 Rail + Banners, 5 Wide, 6 Wide + Banners, 7 files only, 8 uninstall.
    if ($Preset -eq 0) { return @{ Action = "Menu"; ThemeKey = "" } }
    if ($Preset -eq 7) { return @{ Action = "FilesOnly"; ThemeKey = "" } }
    if ($Preset -eq 8) { return @{ Action = "Uninstall"; ThemeKey = "" } }
    $legacyKey = "Dark"
    if ($Preset -in @(2, 4, 6)) { $legacyKey = "DarkBanners" }
    if ($Preset -ge 3) {
        Write-Color "[i] -Preset ${Preset}: the Rail and Wide layouts of v2.0 were merged into the standard one; installing '$($Themes[$legacyKey].Name)'.`n" "Yellow"
    }
    return @{ Action = "Install"; ThemeKey = $legacyKey }
}

function Read-MenuChoice {
    param([string]$TargetProfile)

    Show-Banner
    Write-Color "TeamSpeak Profile: " "DarkGray" -NoNewline
    Write-Color "$TargetProfile`n`n" "White"
    Write-Color "Choose what to do:`n`n" "White"

    $keys = @($Themes.Keys)
    for ($i = 0; $i -lt $keys.Count; $i++) {
        $entry = $Themes[$keys[$i]]
        $numColor = if ($i -eq 0) { "Green" } else { "Cyan" }
        Write-Color ("  [{0}] " -f ($i + 1)) $numColor -NoNewline
        Write-Color ("{0,-24}" -f $entry.Name) "White" -NoNewline
        Write-Color " - $($entry.Tag)`n" "DarkGray"
    }
    Write-Color "  [F] " "Cyan" -NoNewline
    Write-Color ("{0,-24}" -f "Files only") "White" -NoNewline
    Write-Color " - Copy the extension without changing the active theme`n" "DarkGray"
    Write-Color "  [U] " "Red" -NoNewline
    Write-Color ("{0,-24}" -f "Uninstall") "White" -NoNewline
    Write-Color " - Remove $ExtId and restore the default style`n" "DarkGray"
    Write-Color "`n  [Q] " "DarkGray" -NoNewline
    Write-Color "Quit`n`n" "DarkGray"

    $defaultName = $Themes[$keys[0]].Name
    while ($true) {
        $choice = Read-Host "Enter option [1-$($keys.Count), F, U or Q] (Enter = 1: $defaultName)"
        if ([string]::IsNullOrWhiteSpace($choice)) {
            return @{ Action = "Install"; ThemeKey = $keys[0] }
        }
        $choice = $choice.Trim().ToUpperInvariant()
        if ($choice -eq "Q") { return $null }
        if ($choice -eq "F") { return @{ Action = "FilesOnly"; ThemeKey = "" } }
        if ($choice -eq "U") { return @{ Action = "Uninstall"; ThemeKey = "" } }
        $parsed = 0
        if ([int]::TryParse($choice, [ref]$parsed) -and $parsed -ge 1 -and $parsed -le $keys.Count) {
            return @{ Action = "Install"; ThemeKey = $keys[$parsed - 1] }
        }
        Write-Color "Invalid selection. Enter a number between 1 and $($keys.Count), F, U or Q.`n" "Red"
    }
}

function Find-TeamSpeakProfiles {
    $tsRoot = Join-Path $env:APPDATA "TeamSpeak"
    $found = @()
    if (Test-Path $tsRoot) {
        $dirs = Get-ChildItem -Path $tsRoot -Directory -ErrorAction SilentlyContinue
        foreach ($d in $dirs) {
            if ((Test-Path (Join-Path $d.FullName "settings.db")) -or (Test-Path (Join-Path $d.FullName "extensions"))) {
                $found += $d.FullName
            }
        }
    }
    return ,$found
}

function Select-TargetProfile {
    param(
        [string[]]$Profiles,
        [string]$RequestedName,
        [bool]$AllowInteractive
    )
    if (-not $Profiles -or $Profiles.Count -eq 0) {
        if (-not [string]::IsNullOrWhiteSpace($RequestedName)) {
            throw "TeamSpeak profile '$RequestedName' was not found under $(Join-Path $env:APPDATA 'TeamSpeak')."
        }
        return (Join-Path $env:APPDATA "TeamSpeak\Default")
    }

    if (-not [string]::IsNullOrWhiteSpace($RequestedName)) {
        $match = $Profiles | Where-Object { (Split-Path $_ -Leaf) -ieq $RequestedName } | Select-Object -First 1
        if (-not $match) {
            $avail = ($Profiles | ForEach-Object { Split-Path $_ -Leaf }) -join ", "
            throw "TeamSpeak profile '$RequestedName' was not found. Available profiles: $avail"
        }
        return $match
    }

    if ($Profiles.Count -eq 1) {
        return $Profiles[0]
    }

    # Several profiles: prefer "Default", otherwise the first one.
    $defaultIndex = 0
    for ($i = 0; $i -lt $Profiles.Count; $i++) {
        if ((Split-Path $Profiles[$i] -Leaf) -ieq "Default") { $defaultIndex = $i; break }
    }
    if (-not $AllowInteractive) {
        return $Profiles[$defaultIndex]
    }

    Write-Color "Multiple TeamSpeak profiles detected:`n" "White"
    for ($i = 0; $i -lt $Profiles.Count; $i++) {
        $leaf = Split-Path $Profiles[$i] -Leaf
        Write-Color ("  [{0}] " -f ($i + 1)) "Cyan" -NoNewline
        Write-Color "$leaf " "White" -NoNewline
        Write-Color "($($Profiles[$i]))`n" "DarkGray"
    }
    $ans = Read-Host "Select profile [1-$($Profiles.Count)] (Enter = $($defaultIndex + 1))"
    if ([string]::IsNullOrWhiteSpace($ans)) {
        return $Profiles[$defaultIndex]
    }
    $idx = 0
    if ([int]::TryParse($ans.Trim(), [ref]$idx) -and $idx -ge 1 -and $idx -le $Profiles.Count) {
        return $Profiles[$idx - 1]
    }
    throw "Invalid profile selection: $ans"
}

function Find-TeamSpeakExe {
    $candidates = @()
    $running = Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($running) {
        try {
            if (-not [string]::IsNullOrWhiteSpace($running.Path)) {
                $candidates += $running.Path
            }
        } catch {}
    }

    $installRoots = @(
        @{ Root = $env:LOCALAPPDATA;        Child = "Programs\TeamSpeak\TeamSpeak.exe" },
        @{ Root = $env:ProgramFiles;        Child = "TeamSpeak\TeamSpeak.exe" },
        @{ Root = ${env:ProgramFiles(x86)}; Child = "TeamSpeak\TeamSpeak.exe" }
    )
    foreach ($entry in $installRoots) {
        if (-not [string]::IsNullOrWhiteSpace($entry.Root)) {
            $candidates += (Join-Path $entry.Root $entry.Child)
        }
    }

    $appPaths = @(
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\TeamSpeak.exe",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\TeamSpeak.exe"
    )
    foreach ($reg in $appPaths) {
        if (Test-Path $reg) {
            $val = (Get-ItemProperty $reg -ErrorAction SilentlyContinue).'(default)'
            if ($val) { $candidates += $val }
        }
    }

    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

function Initialize-WinSqlite {
    if ("TSWinSqlite" -as [type]) { return $true }
    if ([string]::IsNullOrWhiteSpace($env:SystemRoot)) { return $false }
    $winsqlite = Join-Path $env:SystemRoot "System32\winsqlite3.dll"
    if (-not (Test-Path $winsqlite)) { return $false }

    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;

// winsqlite3.dll exports are __stdcall; the calling convention only matters in 32-bit PowerShell.
public static class TSWinSqlite {
    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    private static extern int sqlite3_open_v2(byte[] filename, out IntPtr ppDb, int flags, IntPtr zVfs);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_close_v2(IntPtr db);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    private static extern int sqlite3_exec(IntPtr db, byte[] sql, IntPtr cb, IntPtr arg, out IntPtr errMsg);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern void sqlite3_free(IntPtr ptr);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    private static extern int sqlite3_prepare_v2(IntPtr db, byte[] zSql, int nByte, out IntPtr ppStmt, out IntPtr pzTail);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_bind_text(IntPtr pStmt, int idx, byte[] val, int n, IntPtr freeFn);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_step(IntPtr pStmt);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_finalize(IntPtr pStmt);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_changes(IntPtr db);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern IntPtr sqlite3_column_text(IntPtr pStmt, int iCol);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern int sqlite3_column_bytes(IntPtr pStmt, int iCol);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.StdCall)]
    public static extern IntPtr sqlite3_errmsg(IntPtr db);

    private static byte[] ToUtf8Z(string s) {
        byte[] b = Encoding.UTF8.GetBytes(s);
        byte[] res = new byte[b.Length + 1];
        Buffer.BlockCopy(b, 0, res, 0, b.Length);
        return res;
    }

    private static string ReadUtf8Z(IntPtr ptr) {
        if (ptr == IntPtr.Zero) return null;
        int len = 0;
        while (Marshal.ReadByte(ptr, len) != 0) len++;
        if (len == 0) return "";
        byte[] buf = new byte[len];
        Marshal.Copy(ptr, buf, 0, len);
        return Encoding.UTF8.GetString(buf);
    }

    private static string GetError(IntPtr db) {
        if (db == IntPtr.Zero) return "unknown sqlite error";
        return ReadUtf8Z(sqlite3_errmsg(db)) ?? "sqlite error";
    }

    private static IntPtr OpenUtf8(string dbPath, int flags) {
        IntPtr db = IntPtr.Zero;
        int rc = sqlite3_open_v2(ToUtf8Z(dbPath), out db, flags, IntPtr.Zero);
        if (rc != 0) {
            string err = GetError(db);
            if (db != IntPtr.Zero) sqlite3_close_v2(db);
            throw new Exception("sqlite3_open_v2 failed (" + rc + "): " + err);
        }
        return db;
    }

    public static void CheckpointTruncate(string dbPath) {
        IntPtr db = IntPtr.Zero;
        try {
            db = OpenUtf8(dbPath, 2);
            IntPtr errPtr;
            int rc = sqlite3_exec(db, ToUtf8Z("PRAGMA busy_timeout=3000; PRAGMA wal_checkpoint(TRUNCATE);"), IntPtr.Zero, IntPtr.Zero, out errPtr);
            if (errPtr != IntPtr.Zero) sqlite3_free(errPtr);
            if (rc != 0) throw new Exception("wal_checkpoint failed (" + rc + "): " + GetError(db));
        } finally {
            if (db != IntPtr.Zero) sqlite3_close_v2(db);
        }
    }

    public static string ReadGeneralSettings(string dbPath) {
        IntPtr db = IntPtr.Zero;
        IntPtr stmt = IntPtr.Zero;
        try {
            db = OpenUtf8(dbPath, 1);
            IntPtr tail;
            byte[] sql = ToUtf8Z("SELECT value FROM json_blobs WHERE key='general_settings' LIMIT 1;");
            int rc = sqlite3_prepare_v2(db, sql, -1, out stmt, out tail);
            if (rc != 0) throw new Exception("sqlite3_prepare_v2 failed (" + rc + "): " + GetError(db));
            rc = sqlite3_step(stmt);
            if (rc == 101) return null;
            if (rc != 100) throw new Exception("sqlite3_step failed (" + rc + "): " + GetError(db));
            IntPtr ptr = sqlite3_column_text(stmt, 0);
            int len = sqlite3_column_bytes(stmt, 0);
            if (ptr == IntPtr.Zero || len <= 0) return null;
            byte[] buf = new byte[len];
            Marshal.Copy(ptr, buf, 0, len);
            return Encoding.UTF8.GetString(buf);
        } finally {
            if (stmt != IntPtr.Zero) sqlite3_finalize(stmt);
            if (db != IntPtr.Zero) sqlite3_close_v2(db);
        }
    }

    public static void WriteGeneralSettings(string dbPath, string jsonText) {
        IntPtr db = IntPtr.Zero;
        IntPtr stmt = IntPtr.Zero;
        try {
            db = OpenUtf8(dbPath, 2);
            IntPtr errPtr;
            int rcTimeout = sqlite3_exec(db, ToUtf8Z("PRAGMA busy_timeout=3000;"), IntPtr.Zero, IntPtr.Zero, out errPtr);
            if (errPtr != IntPtr.Zero) sqlite3_free(errPtr);
            if (rcTimeout != 0) throw new Exception("busy_timeout failed (" + rcTimeout + "): " + GetError(db));

            IntPtr tail;
            byte[] sql = ToUtf8Z("UPDATE json_blobs SET value = ?1, timestamp = COALESCE(timestamp + 1, 0) WHERE key = 'general_settings';");
            int rc = sqlite3_prepare_v2(db, sql, -1, out stmt, out tail);
            if (rc != 0) throw new Exception("sqlite3_prepare_v2 failed (" + rc + "): " + GetError(db));
            byte[] utf8 = Encoding.UTF8.GetBytes(jsonText);
            rc = sqlite3_bind_text(stmt, 1, utf8, utf8.Length, new IntPtr(-1));
            if (rc != 0) throw new Exception("sqlite3_bind_text failed (" + rc + "): " + GetError(db));
            rc = sqlite3_step(stmt);
            if (rc != 101) throw new Exception("sqlite3_step failed (" + rc + "): " + GetError(db));
            if (sqlite3_changes(db) < 1) throw new Exception("general_settings row not found in settings.db");
            int rcCkpt = sqlite3_exec(db, ToUtf8Z("PRAGMA wal_checkpoint(TRUNCATE);"), IntPtr.Zero, IntPtr.Zero, out errPtr);
            if (errPtr != IntPtr.Zero) sqlite3_free(errPtr);
            if (rcCkpt != 0) throw new Exception("wal_checkpoint failed (" + rcCkpt + "): " + GetError(db));
        } finally {
            if (stmt != IntPtr.Zero) sqlite3_finalize(stmt);
            if (db != IntPtr.Zero) sqlite3_close_v2(db);
        }
    }
}
"@
    return $true
}

function Set-JsonProp {
    param(
        [psobject]$Target,
        [string]$Name,
        $Value
    )
    $prop = $Target.PSObject.Properties[$Name]
    if ($prop) {
        $prop.Value = $Value        # keeps the property where it is in the document
    } else {
        $Target | Add-Member -MemberType NoteProperty -Name $Name -Value $Value
    }
}

function Get-JsonSubObject {
    param(
        [psobject]$Parent,
        [string]$Name
    )
    $prop = $Parent.PSObject.Properties[$Name]
    if (-not $prop -or $null -eq $prop.Value -or ($prop.Value -isnot [pscustomobject])) {
        $sub = [pscustomobject]@{}
        $Parent | Add-Member -MemberType NoteProperty -Name $Name -Value $sub -Force
        return $sub
    }
    return $prop.Value
}

function ConvertTo-PlainJsonEscapes {
    # Windows PowerShell writes < > & ' as \u003c \u003e \u0026 \u0027. Turn them back into plain
    # characters, but leave alone a "\u003c" that is itself preceded by an escaped backslash.
    param([string]$Json)
    $evaluator = [System.Text.RegularExpressions.MatchEvaluator] {
        param($match)
        $match.Groups[1].Value + [string][char][Convert]::ToInt32($match.Groups[2].Value, 16)
    }
    return [regex]::Replace($Json, '(?<!\\)((?:\\\\)*)\\u00(3c|3e|26|27)', $evaluator, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
}

function Get-UpdatedSettingsJson {
    # Returns the general_settings document with the theme switched to $StyleId.
    # An empty $StyleId undoes what the installer changed (uninstall).
    param(
        [string]$Json,
        [string]$StyleId
    )
    $ownStylePrefix = "$ExtId//"

    if ("System.Text.Json.Nodes.JsonNode" -as [type]) {
        # PowerShell 7+: edit the document tree directly. ConvertFrom-Json would rewrite date
        # strings and large numbers that have nothing to do with the theme.
        $node = [System.Text.Json.Nodes.JsonNode]::Parse($Json)
        if ($node -isnot [System.Text.Json.Nodes.JsonObject]) {
            throw "general_settings is not a JSON object."
        }
        foreach ($section in @("appearance", "workflow")) {
            if ($node[$section] -isnot [System.Text.Json.Nodes.JsonObject]) {
                $node[$section] = [System.Text.Json.Nodes.JsonObject]::new()
            }
        }
        if ([string]::IsNullOrEmpty($StyleId)) {
            $current = $node["appearance"]["user_style"]
            if ($null -ne $current -and "$current".StartsWith($ownStylePrefix)) {
                [void]$node["appearance"].Remove("user_style")
            }
            [void]$node["appearance"].Remove("show_servertree_channel_banners")
            $node["workflow"]["keepActiveItemsInList"] = $true
        } else {
            $node["appearance"]["user_style"] = $StyleId
            # Let the client hand out channel banners: the "+ Banners" themes show them, the
            # flat themes hide them, so switching between the themes needs no reinstall.
            $node["appearance"]["show_servertree_channel_banners"] = $true
            # Keep the connected server from showing up twice (rail + bookmarks).
            $node["workflow"]["keepActiveItemsInList"] = $false
        }
        $options = [System.Text.Json.JsonSerializerOptions]::new()
        $options.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
        return $node.ToJsonString($options)
    }

    # Windows PowerShell 5.1
    $obj = $Json | ConvertFrom-Json
    if ($obj -isnot [pscustomobject]) {
        throw "general_settings is not a JSON object."
    }
    $appearance = Get-JsonSubObject -Parent $obj -Name "appearance"
    $workflow = Get-JsonSubObject -Parent $obj -Name "workflow"
    if ([string]::IsNullOrEmpty($StyleId)) {
        $style = $appearance.PSObject.Properties['user_style']
        if ($style -and ($style.Value -is [string]) -and $style.Value.StartsWith($ownStylePrefix)) {
            $appearance.PSObject.Properties.Remove('user_style')
        }
        if ($appearance.PSObject.Properties['show_servertree_channel_banners']) {
            $appearance.PSObject.Properties.Remove('show_servertree_channel_banners')
        }
        Set-JsonProp -Target $workflow -Name "keepActiveItemsInList" -Value $true
    } else {
        Set-JsonProp -Target $appearance -Name "user_style" -Value $StyleId
        # Let the client hand out channel banners: the "+ Banners" themes show them, the
        # flat themes hide them, so switching between the themes needs no reinstall.
        Set-JsonProp -Target $appearance -Name "show_servertree_channel_banners" -Value $true
        # Keep the connected server from showing up twice (rail + bookmarks).
        Set-JsonProp -Target $workflow -Name "keepActiveItemsInList" -Value $false
    }
    $text = $obj | ConvertTo-Json -Depth 100 -Compress
    return (ConvertTo-PlainJsonEscapes -Json $text)
}

function Update-SettingsDb {
    param(
        [string]$SettingsDbPath,
        [string]$StyleId
    )
    if (-not (Test-Path $SettingsDbPath)) { return $false }
    if (-not (Initialize-WinSqlite)) { return $false }

    [TSWinSqlite]::CheckpointTruncate($SettingsDbPath)
    $raw = [TSWinSqlite]::ReadGeneralSettings($SettingsDbPath)
    if ([string]::IsNullOrWhiteSpace($raw)) { return $false }

    $newJson = Get-UpdatedSettingsJson -Json $raw -StyleId $StyleId

    $bakPath = "$SettingsDbPath.bak"
    if (-not (Test-Path $bakPath)) {
        Copy-Item -Path $SettingsDbPath -Destination $bakPath
    }

    [TSWinSqlite]::WriteGeneralSettings($SettingsDbPath, $newJson)
    return $true
}

function Resolve-ExtensionSource {
    param(
        [string]$ExplicitSource,
        [string]$ArchiveUrl,
        [string]$TempRoot
    )

    if (-not [string]::IsNullOrWhiteSpace($ExplicitSource)) {
        if (-not (Test-Path (Join-Path $ExplicitSource "package.json"))) {
            throw "-SourceDir '$ExplicitSource' does not contain package.json. Point it at the 'extension' folder of the theme."
        }
        return $ExplicitSource
    }

    if ($PSScriptRoot) {
        $localExt = Join-Path $PSScriptRoot "extension"
        if (Test-Path (Join-Path $localExt "package.json")) {
            return $localExt
        }
    }

    if (-not $ArchiveUrl) {
        $ArchiveUrl = "https://github.com/$DefaultRepoSlug/archive/refs/heads/main.zip"
    }

    Write-Color "-> Downloading theme package from GitHub...`n" "Cyan"
    New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
    $zipPath = Join-Path $TempRoot "repo.zip"
    $extractPath = Join-Path $TempRoot "extracted"

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {}

    # The progress bar makes Invoke-WebRequest many times slower in Windows PowerShell.
    $previousProgress = $ProgressPreference
    $ProgressPreference = "SilentlyContinue"
    try {
        if ($PSVersionTable.PSVersion.Major -lt 6) {
            Invoke-WebRequest -Uri $ArchiveUrl -OutFile $zipPath -UseBasicParsing
        } else {
            Invoke-WebRequest -Uri $ArchiveUrl -OutFile $zipPath
        }
        Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force
    } finally {
        $ProgressPreference = $previousProgress
    }

    $pkg = Get-ChildItem -Path $extractPath -Filter "package.json" -Recurse | Where-Object {
        $_.DirectoryName -match 'extension$'
    } | Select-Object -First 1

    if (-not $pkg) {
        throw "Could not find extension/package.json inside downloaded archive."
    }
    return $pkg.DirectoryName
}

function Stop-TeamSpeakSafely {
    param([int]$TimeoutSeconds = 6)

    $procs = @(Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue)
    if ($procs.Count -eq 0) { return }

    foreach ($p in $procs) {
        try {
            if ($p.MainWindowHandle -ne [IntPtr]::Zero) {
                [void]$p.CloseMainWindow()
            }
        } catch {}
    }

    $deadline = (Get-Date).AddSeconds(3)
    while ((Get-Date) -lt $deadline) {
        if (-not (Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue)) { return }
        Start-Sleep -Milliseconds 250
    }

    Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $hardDeadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $hardDeadline) {
        if (-not (Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue)) { return }
        Start-Sleep -Milliseconds 250
    }
    throw "Timed out waiting for TeamSpeak.exe to close cleanly."
}

function Invoke-InstallerMain {
    Assert-Windows
    $request = Get-RequestedAction
    $interactiveMode = ($request.Action -eq "Menu")

    $profiles = Find-TeamSpeakProfiles
    $targetProfile = Select-TargetProfile -Profiles $profiles -RequestedName $ProfileName -AllowInteractive:$interactiveMode
    $extTargetDir = Join-Path $targetProfile "extensions\$ExtId"
    $settingsDb = Join-Path $targetProfile "settings.db"

    if ($interactiveMode) {
        $request = Read-MenuChoice -TargetProfile $targetProfile
        if (-not $request) {
            Write-Color "`nCancelled by user.`n" "Yellow"
            return
        }
        Write-Host ""
    }

    $action = $request.Action
    $selected = $null
    $label = "Uninstall theme"
    if ($action -eq "Install") {
        $selected = $Themes[$request.ThemeKey]
        $label = $selected.Name
    } elseif ($action -eq "FilesOnly") {
        $label = "Install files only"
    }
    Write-Color "Selected: " "White" -NoNewline
    Write-Color "$label`n" "Cyan"

    $tsExePath = Find-TeamSpeakExe
    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("ts6-discord-install-" + [guid]::NewGuid().ToString("N"))

    try {
        $srcDir = $null
        if ($action -ne "Uninstall") {
            $srcDir = Resolve-ExtensionSource -ExplicitSource $SourceDir -ArchiveUrl $RepoArchiveUrl -TempRoot $tempRoot
            if ($selected -and -not (Test-Path (Join-Path $srcDir $selected.File))) {
                throw "The theme package in '$srcDir' does not contain $($selected.File)."
            }
        }

        $tsRunning = @(Get-Process -Name "TeamSpeak" -ErrorAction SilentlyContinue)
        $shouldRestart = $false
        if ($tsRunning.Count -gt 0 -and -not $NoRestart) {
            if ($AutoRestart) {
                $shouldRestart = $true
            } elseif ($interactiveMode) {
                $ans = Read-Host "TeamSpeak 6 is currently running. Close cleanly, install, and restart? [Y/n]"
                if ([string]::IsNullOrWhiteSpace($ans) -or $ans.Trim().ToLower().StartsWith("y")) {
                    $shouldRestart = $true
                }
            }
        }

        if ($shouldRestart) {
            Write-Color "-> Closing TeamSpeak 6 cleanly...`n" "DarkGray"
            Stop-TeamSpeakSafely
        } elseif ($tsRunning.Count -gt 0 -and $action -ne "FilesOnly") {
            Write-Color "   [!] TeamSpeak 6 is still running - restart it manually (or pass -AutoRestart) after updating settings.db.`n" "Yellow"
        }

        if ($action -eq "Uninstall") {
            if (Test-Path $extTargetDir) {
                Remove-Item -Path $extTargetDir -Recurse -Force
                Write-Color "[OK] Removed extension directory: $extTargetDir`n" "Green"
            } else {
                Write-Color "[i] Extension was not installed.`n" "Yellow"
            }
            if (Test-Path $settingsDb) {
                try {
                    if (Update-SettingsDb -SettingsDbPath $settingsDb -StyleId "") {
                        Write-Color "[OK] Restored default theme settings in settings.db`n" "Green"
                    }
                } catch {
                    Write-Color "   [!] Could not update settings.db automatically: $($_.Exception.Message)`n" "Yellow"
                }
            }
        } else {
            New-Item -ItemType Directory -Path (Split-Path $extTargetDir -Parent) -Force | Out-Null
            if (Test-Path $extTargetDir) {
                Remove-Item -Path $extTargetDir -Recurse -Force
            }
            Copy-Item -Path $srcDir -Destination $extTargetDir -Recurse -Force
            Write-Color "[OK] Installed the theme files to: $extTargetDir`n" "Green"

            if ($action -eq "Install") {
                $styleName = $selected.Name
                $styleId = "$ExtId//$styleName"
                $dbOk = $false
                try {
                    $dbOk = Update-SettingsDb -SettingsDbPath $settingsDb -StyleId $styleId
                } catch {
                    Write-Color "   [!] Could not update settings.db automatically: $($_.Exception.Message)`n" "Yellow"
                }
                if ($dbOk) {
                    Write-Color "[OK] Activated '$styleName' in settings.db (backup: settings.db.bak)`n" "Green"
                } else {
                    Write-Color "[i] Open TeamSpeak 6 -> Settings -> Appearance -> Theme and select '$styleName'`n" "Yellow"
                }
            }
        }

        if ($shouldRestart) {
            if ($tsExePath -and (Test-Path $tsExePath)) {
                Write-Color "-> Launching TeamSpeak 6...`n" "Cyan"
                Start-Process -FilePath $tsExePath
            } else {
                Write-Color "[i] TeamSpeak.exe not found - please launch TeamSpeak 6 manually.`n" "Yellow"
            }
        } elseif ($tsRunning.Count -eq 0 -and -not $NoRestart) {
            if ($tsExePath -and (Test-Path $tsExePath)) {
                $shouldLaunchNow = $false
                if ($AutoRestart) {
                    $shouldLaunchNow = $true
                } elseif ($interactiveMode) {
                    $launch = Read-Host "Launch TeamSpeak 6 now? [Y/n]"
                    if ([string]::IsNullOrWhiteSpace($launch) -or $launch.Trim().ToLower().StartsWith("y")) {
                        $shouldLaunchNow = $true
                    }
                }
                if ($shouldLaunchNow) {
                    Start-Process -FilePath $tsExePath
                }
            }
        }

        Write-Color "`nDone! " "Green"
        if ($action -eq "Uninstall") {
            Write-Color "Discord Classic Dark theme has been uninstalled.`n" "Gray"
        } else {
            Write-Color "Switch between the $($Themes.Count) themes anytime in TeamSpeak 6: Settings -> Appearance -> Theme.`n" "Gray"
        }
    } finally {
        if (Test-Path $tempRoot) {
            Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

$__prevEap = $ErrorActionPreference
$__prevOutEnc = [Console]::OutputEncoding
$__prevInEnc = [Console]::InputEncoding
try {
    $ErrorActionPreference = "Stop"
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    Invoke-InstallerMain
} finally {
    $ErrorActionPreference = $__prevEap
    try { [Console]::OutputEncoding = $__prevOutEnc } catch {}
    try { [Console]::InputEncoding = $__prevInEnc } catch {}
}
