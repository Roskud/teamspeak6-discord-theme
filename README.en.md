<div align="center">

<img src="assets/banner.jpg" alt="Discord Classic Dark — a theme for TeamSpeak 6" width="920"/>

# Discord Classic Dark — TeamSpeak 6

**A faithful visual & layout adaptation of TeamSpeak 6 in Discord Desktop style**  
4 themes — dark and black, with or without channel banners · 32 vector icons · One-command installer

[![Русский](https://img.shields.io/badge/Язык-Русский-2f3136?style=flat-square)](README.md)
[![English](https://img.shields.io/badge/Language-English-5865F2?style=flat-square)](README.en.md)
![TeamSpeak 6](https://img.shields.io/badge/TeamSpeak-6-1f6feb?style=flat-square)
![Version](https://img.shields.io/badge/version-3.1.0-43b581?style=flat-square)
[![License: MIT](https://img.shields.io/badge/License-MIT-4f545c?style=flat-square)](LICENSE)

</div>

---

## Quick One-Command Install (Windows PowerShell)

Open **PowerShell** and run the command below — the interactive installer downloads the latest version, lets you pick a theme (`[1]` Discord Dark, `[2]` Discord Dark + Banners, `[3]` Discord Black, `[4]` Discord Black + Banners, `[F]` copy files only, `[U]` uninstall), installs the extension into `%APPDATA%\TeamSpeak` (keeping a one-time `settings.db.bak` backup), and optionally restarts TeamSpeak 6:

```powershell
irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1 | iex
```

> [!TIP]
> **Non-interactive install** (for example, the black theme with channel banners and auto-restart):
> ```powershell
> $s = irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1
> & ([ScriptBlock]::Create($s)) -Theme Black -Banners -AutoRestart
> ```

---

## Four Themes (All Are Installed)

Two palettes, each with or without the channel banner pictures. Switch at any time directly inside TeamSpeak 6: **Settings → Appearance → Theme**.

| Theme | Palette | Channel rows |
|---|---|---|
| **Discord Dark** | Classic dark gray | Flat, no pictures |
| **Discord Dark + Banners** | Classic dark gray | With channel banners |
| **Discord Black** | Black | Flat, no pictures |
| **Discord Black + Banners** | Black | With channel banners |

All themes are built from the same styles, so layout, icons and behaviour are the same.

### Discord Dark

The classic Discord dark gray: `#202225` / `#2f3136` / `#36393f` — the familiar look, one to one.

<img src="assets/preview-dark.png" alt="Discord Dark" width="920"/>

### Discord Black

Pitch black, "like in a cave": backgrounds from `#000000` to `#0d0d0f`, dimmed text, hairlines between the panels. For dark rooms and OLED screens — as little light from the UI as possible.

<img src="assets/preview-black.png" alt="Discord Black" width="920"/>

### With channel banners (`+ Banners`)

When the channels of a server have banner pictures, the `+ Banners` themes show them right in the channel rows, darkened on the left so that the name stays readable. Without `+ Banners` the rows are flat.

<img src="assets/banners.png" alt="Discord Dark + Banners and Discord Black + Banners" width="560"/>

### Palettes

<img src="assets/palettes.png" alt="Discord Dark and Discord Black palettes" width="920"/>

> [!NOTE]
> The pictures in this README are mock-ups of the window, drawn from the theme's own palettes and icons (`src/mockup`), not client screenshots: some details may differ in the live TeamSpeak 6 client.

---

## Features & UI Overhaul

- **Discord Desktop colour scheme** — in Discord Dark: `#202225` guild rail, `#2f3136` channel tree, `#36393f` main view & chat, `#292b2f` user dock, `#40444b` message box. In Discord Black the same roles are `#000000`, `#09090b`, `#0d0d0f`, `#050506` and `#1a1a1e`.
- **Discord-style `72px` guild rail**:
  - **Discord logo Home / Quick Switcher button** (turns `#5865F2` on hover and when active).
  - Circular `48×48` server avatars (smooth `16px` squircle on hover/selection and the classic white left **pill indicator**).
  - **`[×]` disconnect badge** — appears on hover in the corner of the active server and disconnects with a single left click.
  - Green **`+` Add Server** and **Compass (Discover Communities)** buttons — the **`+`** button keeps working while you are connected to a voice server.
  - Bookmarks, contacts and chats stay at hand in the same rail.
  - The active server is not duplicated in the bookmark list (the installer sets `keepActiveItemsInList = false`).
- **Relocated bottom user dock (`52px`)**:
  - While a server is open, the profile panel with avatar, status (`Online / Away / Do Not Disturb`), nickname and the **Mic, Headphones and Settings buttons** sits right under the channel column — just like Discord.
  - On the Home screen and in Settings the dock returns to the left panel and never covers the interface.
- **Clean channel tree**:
  - Channel rows of your choice: flat, or with the channel banner pictures (the `+ Banners` themes); tidy categories and spacers (`[cspacer]` centered, `[rspacer]` right-aligned).
  - Green speaking ring (`#43b581`) around the round `24×24` participant avatar.
- **Flat channel chat and pop-ups**:
  - Discord-style messages with `40×40` avatars, mention highlights, a compact message box, restyled context menus, settings, video calls (including fullscreen) and the Quick Switcher.
- **32 custom vector SVG icons**:
  - TeamSpeak's 3D icons are replaced with monochrome Discord-style ones (mic, headphones, cog, voice/locked channels, emoji, attach, send and more).
  - The icons are baked into the `.css` as `data:image/svg+xml` — the theme works offline, with no external CDN.

<img src="assets/icons.png" alt="The theme's set of 32 icons" width="920"/>

---

## Installation (All Methods)

### 1. One command in PowerShell (online)

```powershell
irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1 | iex
```

### 2. Locally from the repository

```powershell
git clone https://github.com/Roskud/teamspeak6-discord-theme.git
cd teamspeak6-discord-theme
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

`install.ps1` parameters:

| Parameter | Description |
|---|---|
| `-Theme <Dark\|Black>` | Install and activate the chosen theme (no interactive menu) |
| `-Banners` | Together with `-Theme`: activate the `+ Banners` variant with channel pictures |
| `-FilesOnly` | Only copy the extension files; keep the active theme |
| `-Uninstall` | Remove the `dev.custom.discord` extension and restore the default TeamSpeak style |
| `-ProfileName "<Name>"` | Pick a profile in `%APPDATA%\TeamSpeak` (when there are several) |
| `-AutoRestart` | Close TeamSpeak 6 cleanly (flushing the SQLite WAL), install the theme and start it again |
| `-NoRestart` | Neither close nor launch TeamSpeak 6 |
| `-SourceDir "<Path>"` | Take the extension files from the given `extension` folder |
| `-RepoArchiveUrl "<URL>"` | Use an alternative branch ZIP archive URL |

> [!NOTE]
> Commands written for version 2.0 keep working: `-Preset 1`, `3`, `5` install **Discord Dark**, `-Preset 2`, `4`, `6` install **Discord Dark + Banners** (the Rail and Wide layouts were merged into the standard one), `-Preset 7` equals `-FilesOnly`, `-Preset 8` equals `-Uninstall`.

What `install.ps1` does:
1. Takes the `extension/` files from the local folder or downloads the current ones from GitHub.
2. Closes TeamSpeak 6 gracefully (`CloseMainWindow` + SQLite WAL checkpoint) so no profile data is lost.
3. Copies all themes into `%APPDATA%\TeamSpeak\<Profile>\extensions\dev.custom.discord`.
4. Creates the `settings.db.bak` backup (once), activates the chosen theme, lets the client show channel banners (the `+ Banners` themes need it; the flat themes hide them) and stops the active server from being duplicated in the bookmarks (`keepActiveItemsInList = false`). No other TeamSpeak setting is changed.

### 3. Manual installation

1. Download the repository: **Code → Download ZIP** and unpack it (or `git clone`).
2. Close **TeamSpeak 6** completely (including the system tray icon).
3. Copy the contents of the `extension/` folder (`package.json`, the four `discord*.css` files, `preview.svg`, `preview-black.svg`) into the extensions folder of your profile. On Windows that is:
   ```text
   %APPDATA%\TeamSpeak\Default\extensions\dev.custom.discord
   ```
   *(Full path: `C:\Users\<USERNAME>\AppData\Roaming\TeamSpeak\Default\extensions\dev.custom.discord\package.json`)*
4. Start **TeamSpeak 6**.
5. Open **Settings → Appearance → Theme** and pick one of the `Discord ...` themes.
6. *(Recommended)* In the client settings turn off duplicating the active server in the bookmarks and, for the `+ Banners` themes, turn on channel banners.

The `install.ps1` installer does not run on Linux and macOS, but the manual method is the same: create `extensions/dev.custom.discord` inside the TeamSpeak profile folder.

---

## Discord-like Noise Suppression

The theme only changes the look: it is CSS and pictures and does not touch the audio, so a Krisp equivalent cannot be built into it. You can get the same result this way:

1. **TeamSpeak's own processing** — turn on noise suppression and echo cancellation in **Settings → Audio → Audio Processing**.
2. **A virtual microphone with AI noise suppression** — if the built-in one is not enough. Such a program cleans the sound system-wide and adds a separate microphone; pick it as the input device in TeamSpeak. For example [Krisp](https://krisp.ai) (the technology Discord uses), [NVIDIA Broadcast](https://www.nvidia.com/broadcast) (RTX cards), AMD Noise Suppression (in the AMD Software driver) or [SteelSeries Sonar](https://steelseries.com/gg/sonar).

---

## Upgrading from 2.0

- The `Rail` and `Wide` layouts were merged into the standard one: **Discord Dark** and **Discord Dark + Banners** remain.
- A black palette was added: **Discord Black** and **Discord Black + Banners**.
- If you were using `Discord Rail`, `Discord Wide` or their `+ Banners` variants, pick another theme in **Settings → Appearance → Theme** after updating (or simply run the installer — it activates the theme for you).
- The previous layouts remain in the repository history (version 2.0.0).

---

## Rebuilding from Source (for Developers)

The files in `extension/` are generated — edit the sources in `src/` and rebuild (Python 3 only, no dependencies):

```powershell
python scripts/build.py          # build extension/
python scripts/build.py --check  # verify that extension/ matches the sources
pwsh tests/test_installer.ps1    # check the installer logic (no TeamSpeak needed; powershell 5.1 works too)
```

| Path | Contents |
|---|---|
| `src/css/*.css` | Shared styles, concatenated in file-name order |
| `src/css/variants/*.css` | Parts a theme opts into (`variants` in the manifest): channel rows with banners or flat |
| `src/palettes/dark.css`, `black.css` | Palettes: the same set of `--dc-*` tokens with different values |
| `src/icons/*.svg` | Icons, embedded into the CSS as `data:` URIs |
| `src/preview.svg` | Template of the theme-list preview |
| `src/manifest.json` | Extension metadata, version and the list of themes |
| `src/mockup/` | Window mock-up behind the pictures in this README |

The styles contain no bare colours, only `var(--dc-...)` tokens; the build substitutes the palette values, so the generated CSS does not depend on custom properties and has the same structure in every palette. The build also checks that the palettes define the same tokens, that no token or icon is unused, that braces are balanced and that the theme list in `install.ps1` matches `src/manifest.json`.

To add a third palette, drop `src/palettes/<name>.css`, add the theme to `src/manifest.json` and to `install.ps1` (the `$Themes` table and the `-Theme` value list).

The pictures in `assets/` are drawn from the same palettes and icons. After changing a palette, an icon or the mock-up, re-render them (needs Node.js, Playwright and the Inter font):

```powershell
node scripts/render_assets.js
```

---

## Uninstalling

Run the installer and choose `[U] Uninstall`, or run in PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall -AutoRestart
```

Only the `dev.custom.discord` folder is removed; in `settings.db` the theme selection is reset to the default (if one of this extension's themes was selected), the channel banner setting goes back to its default and the normal bookmark behaviour is restored (`keepActiveItemsInList = true`). The `settings.db.bak` backup is kept.

---

## License

Distributed under the [MIT](LICENSE) license.

This project is not affiliated with or endorsed by Discord Inc. or TeamSpeak Systems; the Discord and TeamSpeak names and logos belong to their respective owners.
