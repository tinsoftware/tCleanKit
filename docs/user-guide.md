# tCleanKit User Guide

*Tiếng Việt: [huong-dan-su-dung.md](huong-dan-su-dung.md)*

**tCleanKit** cleans junk from your computer **safely and transparently**: temporary files, system and browser caches, Zalo and
other app caches, **AI junk** (partial model downloads, orphaned Ollama blobs, pip / conda / PyTorch / Hugging Face caches),
developer caches (npm, Gradle, Go, Cargo, Docker…) and Windows Server housekeeping (RDS, IIS, SQL Server, WSUS). Every item
tells you **what it deletes, where, how risky it is, and how to clean it by hand**. Anything uncertain goes to **quarantine** so
you can **undo**.

Runs on Windows 10/11, Windows Server 2016 and later, Linux and macOS. Includes a command-line edition (`tCleanKit-cli`) and an
MCP server for AI assistants.

Product page: https://tinsoftware.net/app/tcleankit · Support: tinsoftware89@gmail.com

> ✅ **Safety promise:** no scare tactics ("3,000 problems found"), no registry cleaning, no disabling Windows services, never
> touches your documents / photos / messages. tCleanKit only cleans **what you select**, lets you preview **every file**, and
> logs every run. See section 10.

## Contents

1. [Install & first run](#1-install--first-run)
2. [Main window](#2-main-window)
3. [Clean up](#3-clean-up)
4. [Details – pick each item](#4-details--pick-each-item)
5. [AI & Developer](#5-ai--developer)
6. [Apps & Zalo](#6-apps--zalo)
7. [Outdated software](#7-outdated-software)
8. [History & quarantine](#8-history--quarantine)
9. [Settings](#9-settings)
10. [Safety levels & what is never touched](#10-safety-levels--what-is-never-touched)
11. [Scheduled cleaning & servers](#11-scheduled-cleaning--servers)
12. [AI assistant (MCP)](#12-ai-assistant-mcp)
13. [Command line](#13-command-line)
14. [Troubleshooting](#14-troubleshooting)
15. [FAQ](#15-faq)
16. [Pro license](#16-pro-license)

## 1. Install & first run

- **Windows:** unzip and run `tCleanKit.exe`. No installer. Cleaning your own files needs **no admin rights**; some system items
  (Windows Update, WinSxS, Prefetch, Windows temp) need **Run as administrator** – they are marked "needs admin" and skipped
  otherwise.
- **Linux:** unzip and run `tCleanKit`. System logs / apt packages need `sudo` (run the command-line edition with `sudo`).
- **macOS:** unzip and open `tCleanKit.app`.

On first run the **Clean up** tab shows a **big computer screen** with an orange **SCAN** button. Press it (or **F5**) – scanning
only **looks**, it deletes nothing.

## 2. Main window

- **Header** (top right): Language · Text size · Guide (F1) · About · Settings. When an update is available, an **Update** button
  appears first.
- **Tabs:** Clean up · Details · AI & Developer · Apps · Software · History & quarantine · Settings.
- **Status bar:** what is happening, result of the last scan / clean.

Shortcuts: **F5** scan · **Ctrl+Enter** clean selected · **Esc** stop scan · **Ctrl+F** filter · **F1** guide for the current tab ·
**Ctrl+,** settings.

## 3. Clean up

The first tab is a **big computer screen** – the main job takes **one button**:

1. **SCAN** (orange, with a yellow-black hazard ring). The screen gets dustier, progress runs around the button, the current
   item shows underneath. Press again (or **Esc**) to stop.
2. When the scan finishes the **screen is messy**: scraps of paper, TMP files, cache boxes, AI model cubes, dust bunnies – the
   more junk, the bigger the mess. A panel shows the **total you can reclaim** and the largest groups. The button turns into
   **CLEAN** (green). Use **See details** to pick items first (section 4).
3. **CLEAN** → a confirmation shows how much will be **deleted**, how much goes to **quarantine**, which **system cleanup
   commands** run, and which apps are open (their items are skipped). Confirm and a **robot vacuum** sweeps the screen, sucking
   each piece of junk into the bin; the area behind it shines again.
4. **Spotless screen** – confetti and sparkles, **space freed**, file count, amount in quarantine. Buttons **Undo** (restore the
   quarantined files) and **Scan again**.

The strip at the top shows **free space per drive** (red above 90% used) and the current **clean mode**.

> 💡 The animation is just presentation – the numbers are real, measured on disk. On a slow PC, or if you prefer a static view,
> turn it off in Settings › General › **Clean-up animation**.

## 4. Details – pick each item

The list of **cleaning rules** in groups: **System · Browsers · Apps & Zalo · AI junk · Developer · Server**. Only rules for the
running OS are shown.

- **Level**: **Safe** (green) · **Review** (orange) · **Expert** (red) – see section 10.
- **Size / Files**: after a scan. "unknown" = the item runs a system cleanup command (DISM, journalctl…) that measures itself.
- **Note**: "needs admin", "close Chrome first"…
- **Checkbox**: select to clean. Ticking a group row selects / clears the whole group. By default only **Safe** items are
  selected; **Default selection** restores that, **Select none** starts from scratch. Your choice is remembered, also for
  scheduled cleaning.
- **Right panel**: **what** the item deletes, the **real paths** on this PC (**Open folder**), file masks, minimum age, apps to
  close first, and **How to clean by hand** – you can always do it yourself without tCleanKit.
- **Filter** (Ctrl+F): type an app name (`zalo`, `chrome`, `docker`).

| Item | Level | Note |
|---|---|---|
| User temporary files (`%TEMP%`) | Safe | only files older than 1 day; open files are skipped |
| Browser caches | Safe | cache only – **not** passwords, cookies, history, bookmarks |
| Windows Update cache | Review | needs admin; Windows downloads again when needed |
| Component store (WinSxS) | Review | runs `DISM /StartComponentCleanup` – the Microsoft-recommended way; **never delete WinSxS by hand** |
| Windows.old | Expert | you can no longer roll back to the previous Windows |
| Recycle Bin | Review | emptying is permanent |

## 5. AI & Developer

**AI model stores** – tCleanKit finds **Ollama**, **Hugging Face**, **LM Studio** and folders you add (ComfyUI, Stable Diffusion
WebUI…). Top list: each store, size, model files. Bottom list: each model file ≥ 50 MB.

- **Find duplicate models**: compares sizes, then hashes the first and last 4 MB to find **identical copies in different
  places** (e.g. the same GGUF in Hugging Face and LM Studio). Files that are already hard links of each other don't count.
- **Merge duplicates** (Pro): verifies the **full SHA-256**, then replaces the extra copies with **hard links** – the disk keeps
  one copy, every app still sees the file in its place. Same drive only. Any error rolls back.
- tCleanKit **never deletes a model** you use. Remove unused models in the app itself (e.g. `ollama rm <name>`).

**AI junk** safe to clean (AI junk group in Details): **orphaned** Ollama blobs (no model points to them) and partial downloads,
Hugging Face `.incomplete` files, pip / uv / conda caches. PyTorch Hub checkpoints and downloaded Whisper models are **Review**.

**AI & developer caches** – second page: npm, Yarn, pnpm, Gradle, NuGet, Go, Cargo, JetBrains, Docker (dangling images, build
cache), Xcode DerivedData, **grown WSL / Docker Desktop virtual disks** (report only – how to compact them is in the Details
panel). **Pick & clean in Details** jumps to the rule list.

## 6. Apps & Zalo

**Zalo PC** often takes tens of GB because it keeps every photo, video and file received. Press **Scan Zalo**:

- Top: **Zalo data** (`%APPDATA%\ZaloPC`), cache (`%LOCALAPPDATA%\ZaloPC`), **Zalo Received Files** – size, files, whether it is
  on the original drive or **moved**.
- Bottom: **each account** signed in on this PC (by folder id). **Set a label…** gives it a friendly name (e.g. "Work Zalo") –
  stored **only on this PC**, shown in green (personal data).
- **Clean Zalo cache**: opens Details filtered to Zalo – cache (Safe) and **photos / videos / files older than 90 days** (Review →
  quarantine). Messages are **never touched**.
- **Move to another drive…** (Windows): pick a row, pick a folder on another drive (e.g. `D:\ZaloData`). tCleanKit checks Zalo is
  closed and there is space, then **copies → verifies file count & size → creates a directory junction at the old place →
  deletes the old copy**. Zalo keeps working, nothing is lost, drive C gets lighter. **Move back** reverses it.

> ⚠️ Quit Zalo completely (including the tray icon) before moving. Zalo paths may change between Zalo versions – if tCleanKit
> can't find Zalo, please send feedback to tinsoftware.

**Other apps** – Telegram Desktop, Discord, Microsoft Teams (classic), Spotify, Steam, VS Code, Adobe Media Cache, CapCut,
Microsoft Office. **Caches only** – accounts, messages and projects are untouched. Items of **running** apps are skipped.

## 7. Outdated software

Old software often has **security holes**. **Check for updates** asks the official package manager – **winget** (Windows),
**apt** (Ubuntu / Debian), **Homebrew** (macOS) – and lists software with newer versions. Tick and **Update ticked**. Installers come
from the publisher; the package manager verifies hashes.

## 8. History & quarantine

Every run (manual, scheduled, command line, AI assistant) is recorded: time, source, cleaned, freed right away, in quarantine,
files, skipped. The lower pane shows the run's **CSV log** (each file: action, size, rule).

- **Quarantine**: files are **moved** to `…/quarantine/<run id>/` instead of deleted. Kept **7 days** (Settings) then purged.
- **Undo**: restores every quarantined file of the run to **its original place** (never overwrites a newer file).
- **Purge**: deletes the run's quarantined files for good. **Purge expired**: purges every run older than the retention.
- **Deleted** files (Safe items) and **system cleanup commands** (DISM, journalctl, docker prune) cannot be undone.

## 9. Settings

- **General:** language, text size, clean-up animation, tinsoftware app promo, tCleanKit updates (auto check / auto install,
  proxy), **cleaning rules** (auto-download new rules – paths for new apps without updating tCleanKit), Pro license.
- **Cleaning & safety:** **clean mode** – *By safety level* (recommended: Safe deleted, Review / Expert quarantined) · *Always
  quarantine* · *To the Recycle Bin* · *Delete*; quarantine days; **exclusions** (never scanned / cleaned); extra AI model folders;
  data folder.
- **Schedule** (Pro): section 11. **AI assistant (MCP):** section 12.
- **Linked apps:** find & open other tinsoftware apps (tFolderAudit, tNetKit, tVideoAuto) – identical in every tKit app.

## 10. Safety levels & what is never touched

| Level | Meaning | Default action |
|---|---|---|
| **Safe** | Caches, temp files – apps recreate them. | Delete |
| **Review** | Small loss of convenience: re-downloads (Windows Update cache, downloaded models), thumbnails, Recycle Bin. | Quarantine 7 days |
| **Expert** | Only if you understand it: Windows.old, Prefetch, LM Studio models, Exchange logs. | Quarantine 7 days |

tCleanKit **never**:

- cleans the **registry** ("registry fixing" doesn't make PCs faster and can break Windows – Microsoft does not support it);
- disables services, uninstalls apps, deletes restore points, touches drivers;
- touches **documents, photos, messages, passwords, cookies, history, bookmarks**;
- deletes open files, files newer than the rule's minimum age, **excluded** paths, or follows **links** (symlinks / junctions) out
  of a rule's folder;
- sends scan results to tinsoftware – everything runs and stays **on this PC**.

## 11. Scheduled cleaning & servers

**Scheduled cleaning** (Pro) – Settings › Schedule: daily / weekly / monthly, hour, only when idle, only on AC power, only when the
system drive has less than N% free → **Schedule**. The OS runs `tCleanKit-cli --auto` (Windows **Task Scheduler** – folder
`tinsoftware`, Linux **systemd** user timer, macOS **launchd**) – no need to open the app. Scheduled runs **only clean selected
Safe items** and are logged like manual runs.

**Server pack** (Pro, Server group) for Windows Server / RDS: temp files & browser caches of **all users** (Remote Desktop
hosts), IIS logs older than 30 days, old SQL Server ERRORLOGs, WSUS cleanup (`Invoke-WsusServerCleanup`), Exchange transaction log
report (report only – truncate them properly with a full backup). Run as administrator.

## 12. AI assistant (MCP)

tCleanKit has an **MCP server** (Model Context Protocol) so Claude Desktop, VS Code, Cursor… can check disks, scan junk, explain
rules, list AI models, outdated software and history in the chat. The assistant runs `tCleanKit-cli --mcp` itself – no need to
open the app.

**Quick way:** Settings › AI assistant (MCP) › click **ADD TO EVERY AI ASSISTANT ON THIS COMPUTER**. tCleanKit writes the right
config file for Claude Desktop (including the Microsoft Store version), Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI,
VS Code (Copilot), Cline, Codex and LM Studio – only the ones installed. The old file is backed up as `<file>.bak-tck-<time>`
first; other entries are kept; a file broken by a pasted second `{ }` block or an entry pasted into `"preferences"` is repaired.
Each assistant has a status line (*not found on this computer* · *installed, not added* · **added** · *config error*) with
**Add / fix** and **Remove**. Then **quit** the assistant completely (Claude Desktop: right-click the tray icon › Quit) and open it
again.

**By hand:** the same page shows the config snippet (with this computer's path) + **Copy config** for `claude_desktop_config.json`
(Claude Desktop › Settings › Developer › Edit Config), the command `claude mcp add --scope user tcleankit -- "<tCleanKit-cli>" --mcp`
for Claude Code and `.vscode/mcp.json` for VS Code. Command line: `--mcp-clients`, `--mcp-install <name|all>`,
`--mcp-uninstall <name|all>`.

Try asking: *"How much junk is on my PC? Which items are safe to clean?"* · *"How much space do my Ollama models use – any
duplicates?"*

Cleaning through an assistant is always **two steps**: the assistant calls `plan_clean` → gets a plan with a **6-digit
confirmation code** (valid 10 minutes) → only after you agree does it call `clean_confirm` with that code. Turn off **Allow the
assistant to clean & undo** and it can only look. Data only goes to the assistant you use, never to tinsoftware.

## 13. Command line

`tCleanKit-cli` (Windows `tCleanKit-cli.exe`) does everything the app does: scan, clean, undo, Zalo, AI models, outdated software,
schedule, MCP. See the **Command-line guide** (button at the top of the Guide window).

```
tCleanKit-cli --scan
tCleanKit-cli --clean --yes
tCleanKit-cli --history
tCleanKit-cli --undo 20261215-093000
```

## 14. Troubleshooting

- **"needs admin"**: Windows – right-click `tCleanKit.exe` › Run as administrator. Linux – `sudo tCleanKit-cli --clean …`.
- **"close … first"**: the open app holds its files – close it (including the tray icon) and **Scan again**.
- **Drive still full after cleaning**: quarantined files free space only when purged (History & quarantine › Purge). Check AI &
  Developer (models, WSL disks) and Zalo – usually the biggest. To find large files by folder, use **tFolderAudit**.
- **Many files skipped**: files in use, or locked by antivirus – normal, they go next time.
- **Antivirus warning**: the app deletes many files quickly – allow it. Official builds come from tinsoftware's GitHub Releases
  with SHA-256 checksums.

## 15. FAQ

- **Will clearing browser cache sign me out?** No – only *Cache / Code Cache / GPUCache* folders; cookies, passwords, history stay.
- **How often should I clean?** Office PCs: once a month is plenty. Caches grow back; cleaning too often makes apps slower at
  first.
- **Will it make my PC faster?** Mostly it **reclaims space**. A PC gets noticeably faster only when the system drive is **nearly
  full** (under 10–15% free).
- **Does it clean the registry?** No, and you shouldn't use any tool that does – section 10.
- **Does tCleanKit run in the background?** No. Scheduled cleaning is the OS starting the command-line edition, which then exits.

## 16. Pro license

Free forever: scan & clean every junk group manually (except Server), quarantine & undo, Zalo, outdated software, read-only MCP,
command line. **Pro** (30-day trial): scheduled cleaning, server pack (RDS, IIS, SQL Server, WSUS, Exchange), merging duplicate AI
models, letting the AI assistant clean & undo, cleaning reports. The tKit license is shared between tinsoftware apps. Activate in
Settings › General › **Activate Pro** or `tCleanKit-cli --activate <key>`.
