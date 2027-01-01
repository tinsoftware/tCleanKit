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
> logs every run. See section 11.

## Contents

1. [Install & first run](#1-install--first-run)
2. [Main window](#2-main-window)
3. [Clean up](#3-clean-up)
4. [Custom clean – pick each item](#4-custom-clean--pick-each-item)
5. [Storage](#5-storage)
6. [AI & Developer](#6-ai--developer)
7. [App data & Zalo](#7-app-data--zalo)
8. [Software](#8-software)
9. [History & quarantine](#9-history--quarantine)
10. [Settings](#10-settings)
11. [Safety levels & what is never touched](#11-safety-levels--what-is-never-touched)
12. [Scheduled cleaning & servers](#12-scheduled-cleaning--servers)
13. [AI assistant (MCP)](#13-ai-assistant-mcp)
14. [Command line](#14-command-line)
15. [Troubleshooting](#15-troubleshooting)
16. [FAQ](#16-faq)
17. [Pro license](#17-pro-license)

## 1. Install & first run

- **Windows:** unzip and run `tCleanKit.exe`. No installer. Cleaning your own files needs **no admin rights**; some system items
  (Windows Update, WinSxS, Prefetch, Windows temp) need **admin rights** – they are marked "needs admin" and skipped
  otherwise. When needed, press the orange **Run as administrator** button in the header: tCleanKit reopens itself through the
  Windows UAC prompt, on the tab you were viewing. tCleanKit **never** elevates **on its own** – only when you press it. When
  elevated, the button turns green **Administrator**.
- **Linux:** unzip and run `tCleanKit`. System logs / apt packages need `sudo` (run the command-line edition with `sudo`).
- **macOS:** unzip and open `tCleanKit.app`.

On first run the **Clean up** tab shows a **big computer screen** with an orange **SCAN** button. Press it (or **F5**) – scanning
only **looks**, it deletes nothing.

## 2. Main window

- **Header:** click the **tCleanKit logo / name** (top left) to open **About**. Top right, from left: **version button** ·
  *Run as administrator* (Windows, when not elevated) · Language · Text size · Guide (F1) · About · Settings.
- **Version button** (always shown, same in every tKit app) – the text is the version in use, the color is the update status:
  - **green** ✓ – you have the latest version; click to open About;
  - **orange** – **Version … available** (click to see what's new and update), **Downloading …** or **Restart to update** (downloaded);
  - **red** – **outdated**: a newer version came out 30+ days ago or you are 2+ versions behind; click to update;
  - **dark** – not checked yet (just installed, offline, auto check off); click to check now.

  In a narrow window the button shrinks to icon + version number. tCleanKit never installs before you click (unless *Auto update* is on in Settings).
- **Tabs:** Clean up · Custom clean · Storage · AI & Developer · App data · Software · History & quarantine · Settings.
- **Status bar:** what is happening, result of the last scan / clean.

Shortcuts: **F5** scan · **Ctrl+Enter** clean selected · **Esc** stop scan · **Ctrl+F** filter · **F1** guide for the current tab ·
**Ctrl+,** settings.

## 3. Clean up

The first tab is a **big computer screen** – the main job takes **one button**:

1. **SCAN** (orange, with a yellow-black hazard ring). The screen gets dustier, progress runs around the button, the current
   item shows underneath. Press again (or **Esc**) to stop.
2. When the scan finishes the **screen is messy**: scraps of paper, TMP files, cache boxes, AI model cubes, dust bunnies – the
   more junk, the bigger the mess. A panel shows the **total you can reclaim** and the largest groups. The button turns into
   **CLEAN** (green). Use **Pick items** to pick items first (section 4), **Scan again** to rescan.
3. **CLEAN** → a confirmation shows how much will be **deleted**, how much goes to **quarantine**, which **system cleanup
   commands** run, and which apps are open (their items are skipped). Confirm and a **robot vacuum** sweeps the screen, sucking
   each piece of junk into the bin; the area behind it shines again.
4. **Spotless screen** – confetti and sparkles, **space freed**, file count, amount in quarantine, and **what was cleaned per group**
   (e.g. System 2.3 GB · Browsers 820 MB). The result **per item** is shown in Custom clean (Size says *cleaned …*, Notes lists items
   skipped because the app was open / files were in use) until the next scan. Buttons **Undo** (restore the
   quarantined files) and **Scan again**.

The strip at the top shows **a drive picture per drive**: percent used, a usage bar and free space (the drive light is green ·
orange when nearly full · red above 90% used). Hover a drive for a large percentage and used / free / total. **Click a drive**: *View drive usage*
(which folders and files take up space) or *Disk health – S.M.A.R.T.* – both open in **tFolderAudit** (the tKit app for storage &
drives; if it isn't installed you're offered to install it). On the right is the current **clean mode**.

On both sides of the big screen are the **other tKit apps** from tinsoftware (hexagons): **tFolderAudit**, **tNetKit** on the
left; **tBox**, **tVideoAuto** on the right. Click one: if the app is on this PC (green dot) it **opens**, otherwise its
**introduction page** opens; tBox opens the tool box in your browser. In a narrow window the hexagons hide.

The main button (**SCAN** · **STOP** · **CLEAN NOW**) is a hexagon in tinsoftware style; while scanning, the progress ring runs
around the hexagon's edge.

**The icons on the sample screen are shortcuts** (hover to see the name, click to open):

- Left column (desktop): **Storage** · **Recycle Bin** (Custom clean filtered to the Recycle Bin) · **App data** · **Software**.
- Taskbar: start button → **Custom clean** · browser → **browser cache** · chat → **Zalo** · terminal → **AI & Developer** ·
  history → **History & quarantine**.

The big screen's taskbar has three items (like the notification area):

- **Up …** – **up time** since the last start (same as Task Manager › Performance › CPU › *Up time*). Turns **yellow** when the
  computer has been up for **7 days** or more, or an update is **waiting for a restart** (read from Windows Update /
  `/var/run/reboot-required`). Click → confirm → **Restart** (like the system's Restart – apps with unsaved documents still ask).
  tCleanKit never restarts on its own.
  > 💡 Windows 10 / 11 has **Fast Startup** on by default: *Shut down* actually hibernates the system core, so up time does not
  > reset – a PC "switched off every night" can still show 20 days. For a real refresh (free RAM, finish updates) use **Restart**.
- **RAM …%** – memory in use; **yellow** from 85 %. Click → **Software › Running** (section 8).
- **Clipboard icon** – hover: the type / size it holds (*Text 1.2 KB · from Excel*, *Image 1920×1080*, *3 files*) – **the content is
  never shown**; **yellow** when the clipboard is **held by another app** (the Excel / Word error *"couldn't copy … in use by another
  application"*). Click → the **Clipboard** dialog:
  - **Current content** – hidden as `••••`; it is only read when you click **Show content**, hides again after 10 seconds, never saved
    or sent. Content copied by a password manager (marked sensitive) is never shown.
  - **Diagnosis** – shows **which app is holding the clipboard** and the right fix: remote-control software (UltraViewer,
    TeamViewer, AnyDesk – turn off clipboard sync), Remote Desktop (**Restart rdpclip**), Vietnamese input methods (Unikey / EVKey –
    encoding conversion via the clipboard), clipboard managers, Office copying a large range. **End task…** only when you click,
    with confirmation.
  - **Clipboard history (Win+V)** – on / off, sync across devices (view only); **Clear clipboard history…** (like Settings ›
    System › Clipboard › Clear – pinned items are kept), **Open Settings › Clipboard**.
  - **Clear clipboard…** – asks first; cannot be undone (the clipboard is not a file, so it cannot be quarantined).

  tCleanKit does **not monitor the clipboard in the background** and keeps no history – the taskbar item only asks for the data
  type, it does not open the clipboard. Linux / macOS: view type / size and clear (Linux needs `wl-clipboard` or `xclip` / `xsel`).

> 💡 The animation is just presentation – the numbers are real, measured on disk. On a slow PC, or if you prefer a static view,
> turn it off in Settings › General › **Clean-up animation**.

## 4. Custom clean – pick each item

The list of **cleaning rules** in groups: **System · Browsers · Communication apps · Media · Games · Other apps · AI junk · Developer · Server**. Only rules for the
running OS are shown.

- **Level**: **Safe** (green) · **Review** (orange) · **Expert** (red) – see section 11.
- **Size / Files**: after a scan. "unknown" = the item runs a system cleanup command (DISM, journalctl…) that measures itself.
- **Note**: "needs admin", "close Chrome first"…
- **Sorting**: click a **column header** to sort by it (items are sorted within each group; by Size, groups follow their
  totals too), click again to reverse. Every table in tCleanKit sorts the same way.
- **Tree view**: one bold row per group (with its item count); click the arrow, double-click or press ← → to **expand or
  collapse**; the two arrow buttons on the toolbar **expand all / collapse all**.
- **Checkbox**: select to clean. Ticking a group row selects / clears the whole group (also when it is collapsed). By default only **Safe** items are
  selected; **Default selection** restores that, **Select none** starts from scratch. Your choice is remembered, also for
  scheduled cleaning.
- **Right panel**: **what** the item deletes, the **real paths** on this PC (**Open folder**), file masks, minimum age, apps to
  close first, and **How to clean by hand** – you can always do it yourself without tCleanKit. After a scan, **Clean this
  item** cleans only the item shown (asks first; other selected items are left alone). The **Recycle Bin** item also has **View items in
  tFolderAudit** – lists every file in the Recycle Bin (name, date deleted, original location) and restores or deletes only the
  items you pick (tCleanKit only empties the whole bin).
- **Filter** (Ctrl+F): type an app name (`zalo`, `chrome`, `docker`).

| Item | Level | Note |
|---|---|---|
| User temporary files (`%TEMP%`) | Safe | only files older than 1 day; open files are skipped |
| Browser caches | Safe | cache only – **not** passwords, cookies, history, bookmarks |
| Windows Update cache | Review | needs admin; Windows downloads again when needed |
| Component store (WinSxS) | Review | runs `DISM /StartComponentCleanup` – the Microsoft-recommended way; **never delete WinSxS by hand** |
| Windows.old | Expert | you can no longer roll back to the previous Windows |
| Recycle Bin | Review | emptying is permanent |
| Unfinished downloads (Downloads folder) | Safe | `.crdownload`, `.part`… older than 2 days |
| Old installers in Downloads | Review | `.msi`, `setup*.exe`, `.dmg`, `.deb`, `.iso`… older than 30 days – **not pre-selected**, goes to quarantine |

## 5. Storage

This tab **deletes no data** – it frees drive C by **moving** or **compressing** data, or **compacting virtual disks**; plus **Update
readiness**, **Space forecast** (view only) and **USB & memory cards** (deletes only hidden files the OS creates).

**Move to another drive** – large app data: **Ollama**, **LM Studio** and **Hugging Face** model stores, **iPhone / iPad
backups** (iTunes, Apple Devices), **Telegram Desktop** (`tdata`), **Android SDK** and Android virtual devices (AVD), **Gradle**,
**NuGet**, **npm** / **pip** caches. Press **Scan** to see how much each takes and where.

- Select a row → **Move to another drive…** → choose a folder on another drive (e.g. `D:\AppData`). tCleanKit puts the data in
  `D:\AppData\<app name>\<folder name>`.
- Steps: check the app is closed and the destination is **a different drive**, not removable / network, with enough space →
  **copy → verify file count & size → leave a directory link in the old place → delete the old copy**. If any step fails,
  everything is put back. Windows uses a **junction** (`mklink /J`), Linux / macOS a **symlink**. The app still sees the old path,
  so it keeps working.
- **Move back** reverses it (copy back, verify, remove the link). Every move is logged in `moves.tsv` in the data folder.
- Column **App's official way**: many apps have their own way to change the storage location (e.g. the `OLLAMA_MODELS`,
  `HF_HOME`, `GRADLE_USER_HOME` environment variables, the *Android SDK Location* setting). If you are comfortable with it, prefer
  that; a directory link is the generic way that works for any app.
- Zalo has its own page: **App data › Zalo** (section 7).

> ⚠️ Quit the app completely (including the tray icon) before moving. Don't pick a USB or network drive – the app breaks when
> it is unplugged. Folders that contain links (junctions) are not moved.

**Compress** (Windows 10/11, NTFS) – Windows built-in transparent compression: files open as usual, content is unchanged,
reading costs a little CPU.

- **Compact OS** – Windows' `compact /CompactOS:always`: compresses system files, usually frees about 2 GB. Needs administrator
  rights, takes 10–30 minutes. **Off** (`/CompactOS:never`) undoes it.
- **Compress folder** – same mechanism as `compact /c /exe:<algorithm>`: pick a suggested folder (Steam / Epic games, apps
  installed for you only, Android SDK, Program Files) or **Add folder…**, choose an algorithm (**XPRESS 8K** recommended ·
  XPRESS 4K fastest · XPRESS 16K · **LZX** strongest, good for rarely used folders) and press **COMPRESS FOLDER**. Column
  **On disk** shows the real space used after compression.
- Best for folders that are **rarely written** (games, programs, SDKs). Already-compressed files (photos, videos, zips, GGUF
  models), files under 8 KB and files of running programs are skipped. Files an app rewrites later become uncompressed – compress
  again when needed.
- **Uncompress** puts the folder back as it was. The Windows folder is not compressed by hand – use Compact OS.

**Compact virtual disks** (Windows) – the `.vhdx` virtual disks of **WSL 2** (each distribution: Ubuntu, Debian…) and **Docker
Desktop** only grow: deleting images / files inside does not make the `.vhdx` file smaller. Press **Scan** to see each virtual
disk, its path and size.

- Select a row → **COMPACT**: tCleanKit follows Microsoft's procedure – `wsl --shutdown` (stops all distributions), then
  `diskpart` › `select vdisk` › `attach vdisk readonly` › `compact vdisk` › `detach vdisk`. **No data is deleted.**
- Needs **administrator rights** (press **Run as administrator** in the header) and **Docker Desktop must be quit** first. Takes
  a few minutes to tens of minutes; do not reopen WSL / Docker until it finishes.
- To reclaim more: run `sudo fstrim -a` inside the distribution first; for Docker run `docker system prune` first (or Docker
  Desktop › Settings › Resources › *Disk image size*).

**Update readiness** – before a major OS update (Windows 11 24H2, 25H2…; a new Ubuntu release; a new macOS). Press **Check**:

- **Free space on the system drive** – Windows should have 20 GB or more (*Not ready* below that, *Should fix* below 30 GB); Linux 5 GB
  on `/` and 300 MB on a separate `/boot` (remove old kernels with `sudo apt autoremove`); macOS 25 GB.
- **Pending restart** – if an update is waiting for a restart, restart first.
- **Windows.old**, **Windows Update cache**, **Delivery Optimization**, **temp folder** – size of each (read-only, at most ~5 seconds
  per item, "≥" when not fully measured). Windows.old lets you go back to the previous version – delete it only if you won't.
- **SCAN ITEMS THAT FREE SPACE** goes to the Clean up tab and scans only the related items – you still review, then press Clean.
  Official tools: Disk Cleanup, Settings › System › Storage; command line `tCleanKit-cli --upgrade-ready`.

**Space forecast** – tCleanKit records each drive's free space **once a day** (when the app opens or the schedule runs) in
`space-history.tsv` in the data folder (kept 400 days). The table shows free space, the change per day (trend of the last 30 days) and
**estimated full in** N days – it needs at least 5 days of data. When the system drive may be full within 30 days or has under 10 %
free, the status bar says so when the app opens. It is a trend estimate, not a promise – installing a big game changes it at once.

**USB & memory cards** – before handing a USB drive / memory card to someone or plugging it into a TV or camera: pick the drive
(plugged-in removable drives are found automatically) or **Choose folder…** → **Scan** → **CLEAN**. Only hidden files the OS creates are
matched: `.DS_Store`, `._*` (≤ 4 MB), `Thumbs.db`, `ehthumbs.db` and the `.Trashes`, `.Spotlight-V100`, `.fseventsd`, `.TemporaryItems`,
`.DocumentRevisions-V100` folders at the drive root. Your files, `desktop.ini`, `System Volume Information` and `$RECYCLE.BIN` are
**never touched**; links are not followed. Cleaning goes through tCleanKit's clean-up core (Safe level, logged). Then **Safely eject**.
Command line: `tCleanKit-cli --usb-junk [<drive>] [--clean --yes]`.

## 6. AI & Developer

**AI model stores** – tCleanKit finds **Ollama**, **Hugging Face**, **LM Studio** and folders you add (ComfyUI, Stable Diffusion
WebUI…). Top list: each store, size, model files. Bottom list: each model file ≥ 50 MB.

- **Find duplicate models**: compares sizes, then hashes the first and last 4 MB to find **identical copies in different
  places** (e.g. the same GGUF in Hugging Face and LM Studio). Files that are already hard links of each other don't count.
- **Merge duplicates** (Pro): verifies the **full SHA-256**, then replaces the extra copies with **hard links** – the disk keeps
  one copy, every app still sees the file in its place. Same drive only. Any error rolls back.
- tCleanKit **never deletes a model** you use. Remove unused models in the app itself (e.g. `ollama rm <name>`).
- The last button on the bar (open-external icon): find **any duplicate files** (datasets, images, videos, installers…) in the
  selected store – or your user folder – with **tFolderAudit** (by content; review each group before acting).

**AI junk** safe to clean (AI junk group in Custom clean): **orphaned** Ollama blobs (no model points to them) and partial downloads,
Hugging Face `.incomplete` files, pip / uv / conda caches. PyTorch Hub checkpoints and downloaded Whisper models are **Review**.

**AI & developer caches** – second page: npm, Yarn, pnpm, Gradle, NuGet, Go, Cargo, JetBrains, Docker (dangling images, build
cache), Xcode DerivedData, **grown WSL / Docker Desktop virtual disks** (report only – compact them in **Storage › Compact virtual
disks**, section 5). **Pick & clean in Custom clean** jumps to the rule list.

**Unused projects** – third page: press **SCAN FOLDER…** and pick the folder with your source code (e.g. `Documents`, `D:\Projects`).
tCleanKit finds each project's **rebuildable folders** – `node_modules`, `.next`, `.venv`, `__pycache__`, `target` (Rust / Maven),
`build` / `.gradle`, `obj` / `bin` (.NET), `Pods`, `vendor`, `.terraform`… – **only when the project file sits next to them**
(`package.json`, `Cargo.toml`, `pom.xml`, `*.csproj`, `pyvenv.cfg`…), so same-named folders outside a project are never matched.
**Last modified** is the newest file in the project (not counting those folders); projects untouched for over 90 days say *unused*
and are pre-ticked. **Clean selected** moves those folders to **quarantine** (undo in History & quarantine) – **source code is never
touched**; when you work on the project again, run its usual install / build command (`npm install`, `pip install -r
requirements.txt`, `cargo build`…). The scan is read-only and never follows links; `.git`, AppData, `~/Library` and shared caches
(on the second page) are skipped. The rule set is shared with the web version (*Scan a folder*).

**Runtimes & SDKs** – fourth page: developer machines pile up **.NET SDK**, **Node.js** (nvm / nvm-windows), **Python** (pyenv /
pyenv-win), **JDK** (Program Files, `/usr/lib/jvm`, SDKMAN!, IntelliJ), **Android NDK** and **Rust** (rustup) versions. Press **SCAN**: each
version, its size and status – *in use* (default / `JAVA_HOME` / newest SDK), *newest of this line*, **can remove** (a newer version of
the same line is installed, e.g. Node 18.19 next to 18.20). **Remove with official tool** runs the tool's own command –
`dotnet-core-uninstall remove <version> --sdk`, `nvm uninstall`, `pyenv uninstall`, `rustup toolchain uninstall`, `sdkmanager --uninstall
"ndk;<version>"`, `sdk uninstall java` – after asking; the version in use is never removed. If the tool isn't installed, **Copy command**
and run it yourself, or follow the note (Settings › Apps, the package manager, IntelliJ). tCleanKit **never deletes SDK folders itself**.
Projects that need a removed version must reinstall it. Command line: `tCleanKit-cli --sdks [--suggested]`.

## 7. App data & Zalo

The tab has 3 pages: **App storage** · **Zalo** · **App junk**.

**App storage** – tCleanKit **finds** the apps taking the most space (measured on first visit, read-only, nothing is deleted):

- **Popular apps** by kind: **Communication** (Zalo, Telegram, Discord, Teams, Slack, Zoom, Viber, WhatsApp, Messenger…),
  **Media** (Spotify, CapCut, Adobe, OBS, iPhone backups), **Games** (Steam, Epic Games, Riot Games, Battle.net, EA app, Ubisoft,
  GOG, Xbox, Garena, Roblox, Minecraft), **Browsers** (Chrome, Edge, Firefox, Cốc Cốc, Brave, Opera), **Antivirus** (Microsoft
  Defender, Kaspersky, Avast / AVG, ESET, Bitdefender, Norton, McAfee, Malwarebytes, Bkav), **Cloud & office** (OneDrive, Google
  Drive, Dropbox, Outlook), **Developer & AI** (Docker, JetBrains, VS Code, Android SDK, Ollama, LM Studio).
- **Auto-detected**: other large data folders (300 MB and up) in AppData / ProgramData (Linux: `~/.config`, `~/.local/share`,
  `~/.cache`; macOS: `~/Library`) – Microsoft Store package names are shortened. Folders of uninstalled apps may show up here
  too (leftovers).
- **Possibly orphaned** (Windows): an auto-detected folder that **matches no** name / publisher / install folder of any installed
  program (Software › Installed) **and** has no file modified in the last 60 days – usually data left over after an uninstall.
  It is only a **hint**: portable apps / command-line tools are not in the program list and may be flagged by mistake. Press the
  folder icon to look first; if sure, select the row → **Clean this app's junk** → the folder goes to **quarantine** (undo in History &
  quarantine). tCleanKit never cleans anything on its own; Microsoft Store packages and shared Windows / driver folders are never
  flagged.
- **How to reduce** column: the app's **own proper way** (e.g. Telegram › Manage storage, Steam uninstall games / move library,
  OneDrive *Files On-Demand*, Outlook keep less mail offline). Antivirus: virus definitions are **not deleted** – use **one**
  antivirus only.
- **Clean this app's junk**: opens Custom clean filtered to the selected app. **Move to another drive…**: opens Storage with the item
  selected (if the app is in the catalog). The last button (open-external icon): **view in tFolderAudit** which of the app's folders
  and files take up space. A **+** after the size: some folders need admin rights to measure fully.

**Zalo PC** often takes tens of GB because it keeps every photo, video and file received. Press **Scan Zalo**:

- Top: **Zalo data** (`%APPDATA%\ZaloPC`, `%APPDATA%\ZaloData`), cache (`%LOCALAPPDATA%\ZaloPC`), **Zalo Received Files** – size,
  files, **which drive**. The summary line shows size per drive (e.g. *C: 584 MB · E: 11.4 GB*).
- Newer Zalo versions let you move data inside Zalo: **Settings › Manage data › Storage location › Change**, and the folder for
  **saving downloaded files**. tCleanKit finds these on its own (reads Zalo's config files, looks for `ZaloData` / `Zalo Received Files`
  folders on fixed drives) and lists them as **Zalo storage location (other drive)** / **Download folder**; the Zalo cache / photo –
  video rules scan them too. Not found (e.g. a download folder with another name)? Click the **add folder** button (folder with +)
  – folders you add are shown in green and saved on this PC only; the folder-with-− button removes one from the list (nothing is
  deleted from disk).
- Bottom: **each account** signed in on this PC (folders named by the numeric account ID, found everywhere including other drives,
  up to 2 levels deep; an account with data on several drives is merged into one row): size, files, **last used** (from the newest
  file in the account's data – more accurate than the folder date), *today / N days ago / unused for a long time* (from 90 days), and
  **data location**. Long-unused accounts still take space: delete in Zalo (Manage data, or sign out and choose to delete data) –
  tCleanKit does not delete messages. The **tag** button (Set nickname) gives it a friendly name (e.g. "Work Zalo") –
  stored **only on this PC**, shown in green (personal data).
- **Clean Zalo cache**: opens Custom clean filtered to Zalo – cache (Safe) and **photos / videos / files older than 90 days** (Review →
  quarantine). Messages are **never touched**.
- **Move to another drive…** (Windows): pick a row, pick a folder on another drive (e.g. `D:\ZaloData`). tCleanKit checks Zalo is
  closed and there is space, then **copies → verifies file count & size → creates a directory junction at the old place →
  deletes the old copy**. Zalo keeps working, nothing is lost, drive C gets lighter. The **Move back** button (back arrow) reverses it.
  If your Zalo version has **Storage location › Change**, prefer that official way.

> ⚠️ Quit Zalo completely (including the tray icon) before moving. Zalo paths may change between Zalo versions – if tCleanKit
> can't find Zalo, please send feedback to tinsoftware.

**App junk** – grouped: **Communication apps** (Zalo, Telegram Desktop, Discord, Microsoft Teams classic), **Media**
(Spotify, Adobe Media Cache, CapCut), **Games** (Steam web cache, Epic Games Launcher, Steam game shader cache, DirectX / NVIDIA /
AMD shader cache) and **Other apps** (Microsoft Office). **Caches only** – accounts, messages, projects and installed games are
untouched. Items of **running** apps are skipped. VS Code is in the Developer group.

## 8. Software

The tab has 8 pages: **Installed** · **Preinstalled apps** · **Startup apps** · **Running** · **Browser extensions** ·
**Changed browser settings** · **Malware** · **Updates**.

**Installed** – the software on this PC (read on first visit, read-only) with the **installed size** of each program and the
**Total installed size**. Installed size is what the program takes on disk as **declared by its installer** (Windows:
*EstimatedSize* – the same number Windows shows in Settings › Apps; Linux: the package's *Installed-Size*); if nothing is
declared tCleanKit **measures the install folder**. User data is not included (see App data › App storage). Sorted by size by
default – click the **Software** / **Install date** column header to sort by name / newest. Linux: only **apps** (packages with a menu
icon) are shown; tick **System packages too** to include libraries.

**Uninstall…** (Windows): pick a program → confirm → tCleanKit runs **its official uninstaller** (exactly like Uninstall in Windows
Settings; MSI installs use `msiexec /X`). Follow the on-screen steps – Windows may ask for admin rights. tCleanKit waits until the
program has really disappeared from the list (✕ to stop waiting), then looks for **leftovers**:

- the remaining **install folder**; folders **named after the program** or **publisher › program** in Program Files, AppData
  (Roaming, Local, LocalLow), ProgramData; leftover **Start menu shortcuts**;
- folders named after **another installed program** are skipped and folder links are never followed;
- leftover **registry keys** are only **reported** – tCleanKit does not clean the registry (section 11).

Check the **Leftovers** list (untick anything you still need) → **Clean leftovers**: files go to **quarantine**, undo from History &
quarantine. Linux / macOS: **Uninstall…** shows the OS command (e.g. `sudo apt remove …`, `flatpak uninstall …`) for you to run;
afterwards press **Scan** – tCleanKit looks for leftovers in `~/.config`, `~/.local/share`, `~/.cache` (macOS: `~/Library`).

**Preinstalled apps** (Windows 10 / 11) – Microsoft Store apps that ship with Windows or were added by the PC maker (Clipchamp,
News, Weather, Solitaire, Xbox, Copilot, McAfee trials, Dell / HP / Lenovo tools…). tCleanKit lists them with `Get-AppxPackage`
(read-only, runs the first time you open the tab) and gives **advice for each one**:

| Advice | Meaning | Examples |
|---|---|---|
| **Removable** | No side effects if you don't use it. | Clipchamp, News, Weather, Solitaire, Tips, Get Help, Feedback Hub, Teams (personal), promo apps, antivirus trials |
| **Review** | Removable, but read the advice first – you may be using it. | Xbox, Game Bar, Copilot, new Outlook, Phone Link, Widgets, Media Player, PC maker tools |
| **Keep** | Cannot be removed here – Windows or other features need it. | Microsoft Store, App Installer (winget), Windows Security, image / video codecs, Xbox sign-in, audio / graphics control panels |

By default only **Removable** and **Review** are shown; tick **Show all** to also see **Keep** items and apps **not in the
catalog** (look up the package name before removing). Click a row – the status bar shows the full advice.

**Remove for this account…** runs Windows' `Remove-AppxPackage` – **for the signed-in account only**: other accounts and the
Windows image are unchanged, no services are disabled, the registry is not edited. The app's own local data is removed with it.
To get it back: select the row → **Open in Store** → Install. To be honest: removing preinstalled apps usually frees only **a few
hundred MB** – the real benefit is a tidier Start menu, fewer notifications and background processes. Big Windows updates sometimes
reinstall a few of them.

**Startup apps** – apps that start when the PC boots / you sign in (the more, the slower the start), with **On / Off** state and
where they are registered (Run keys, Startup folders; Linux: `~/.config/autostart`; macOS: LaunchAgents). **View only** – turn them
on / off in **Settings › Apps › Startup** (button **Open Settings › Startup**) or Task Manager; tCleanKit doesn't edit the registry.
Usually safe to turn off: updaters, chat apps, Steam / Epic; keep: antivirus, audio / touchpad drivers, OneDrive if you need sync.

**Running** – running apps, **grouped like Task Manager** (Chrome's 19 processes = 1 row): memory (an estimate close to Task
Manager's *private memory*), CPU, number of processes, **advice** (browser → *Memory Saver*, messaging apps → quit from the
notification area, cloud sync → pause instead of ending, AI models → `ollama stop`, WSL / Docker → `wsl --shutdown`…; apps that
**run at startup** are marked – turn them off on the Startup apps page). The top line shows RAM, CPU and the number of apps.

- By default only your account's apps are shown; tick **Include system processes** to also see Windows components / services
  (view only).
- **End task…** – only when you select a row and click, with confirmation: tCleanKit sends a close request as if you clicked X
  (Linux / macOS: SIGTERM) so the app can ask to save. If it does not exit (asking to save, or only minimized to the notification
  area) you are asked whether to **Force end** – forcing loses unsaved data. Never available for system / other accounts' processes.
- **Open Task Manager** (macOS: Activity Monitor; Linux: the desktop's system monitor).
- tCleanKit does **not "clean RAM"**: "free RAM" buttons only push apps' data out to disk – the number looks good for a few
  seconds, then the computer is slower because it has to load it back. The real way: close apps you do not use, reduce startup
  apps; if RAM is often above 85 %, the computer needs **more RAM** (e.g. 8 → 16 GB).

**Updates** – old software often has **security holes**. **Check for updates** asks the official package manager – **winget** (Windows),
**apt** (Ubuntu / Debian), **Homebrew** (macOS) – and lists software with newer versions. Tick and **Update ticked**. Installers come
from the publisher; the package manager verifies hashes.

**Browser extensions** – extensions of Chrome, Edge, Brave, Cốc Cốc, Opera, Vivaldi and Firefox in every profile: name, browser, profile,
on / off, permissions, version, size. **Worth reviewing** says: *not from the store* (not from Chrome Web Store / Edge Add-ons /
addons.mozilla.org), *installed by policy* (force-installed by a policy – on a personal computer often a sign of adware), *access to all sites*,
*sensitive permissions* (proxy, debugger, managing other extensions…), *unpacked (developer)*. It's only a hint – many good extensions (ad
blockers, password managers) need access to all sites too. **Extensions are always removed in the browser**: **Open the browser's extensions
page** opens the selected extension's page; **View in store** opens its store page. tCleanKit **never removes** installed extensions and
**never reads** history / cookies / passwords.
Lower table – **leftover data**: old versions left behind, folders of removed extensions, data (Local Extension Settings, IndexedDB) of removed
extensions. Tick and press **Clean selected leftovers** → **quarantine** (undoable). Close the browser first – data of open browsers is skipped.
Command line: `tCleanKit-cli --extensions [--junk] [--clean-junk --yes]`.

**Changed browser settings** – **view only**, modeled on the checks adware removal tools do: default search engine, homepage, startup pages
(Chrome / Edge / Brave / Cốc Cốc / Opera / Vivaldi, Firefox including `user.js`), **browser policies** (Windows `HKLM` / `HKCU\Software\Policies`,
Linux `/etc/opt/chrome/policies`… – setting the homepage, search engine, proxy, force-installing extensions), browser **shortcuts** on the
desktop / Start menu / taskbar that also open a website, the Windows **proxy**, the **hosts file** (well-known sites such as banks, Google,
Microsoft pointed elsewhere; an ad-blocking list is one info line). Unusual items say **Worth reviewing**; **How to fix** gives the official way
(browser Settings › Reset settings, `chrome://policy`, shortcut Properties, Settings › Network & internet › Proxy, Notepad as administrator for
the hosts file). On a work (domain-joined) computer, policies / proxies are normal. tCleanKit **doesn't change them for you** (no registry edits).
Command line: `tCleanKit-cli --browser-check` (exit code 3 = something worth reviewing).

**Malware** – **tCleanKit is not an antivirus** and has no signatures of its own: this page drives the OS's **built-in** protection –
**Microsoft Defender** (Windows), **ClamAV** if installed (Linux), **XProtect** (macOS, status only).
- Status line: real-time protection, **potentially unwanted app (PUA) blocking**, definition version and age, last quick scan, other antivirus in
  use (Defender is then passive).
- **QUICK SCAN** · **Full scan** (one to several hours) · **Scan folder…** – runs Defender's `MpCmdRun.exe` / `clamscan` (never with `--remove`);
  ✕ stops it. Detected files are handled by **that tool itself** (Defender quarantines them) – tCleanKit deletes nothing.
- **Update definitions** · **Turn on unwanted app blocking (PUA)** (an official Windows Security setting, needs admin, can be turned off) ·
  **Offline scan…** (Defender restarts the PC and scans before Windows starts, ~15 minutes – asks first) · **Open Windows Security**.
- **Detection** table: Defender's detections of the last 90 days (name, severity, action taken, file).
- **Startup items worth reviewing** – view only: items running from temp folders, directly in AppData / ProgramData, the Public folder, random-looking
  names, scripts via wscript / mshta / encoded PowerShell, missing files, unsigned files (scheduled tasks too). Turn them off in Settings › Apps ›
  Startup, or **Scan folder…** on the file's folder.
Command line: `tCleanKit-cli --malware` · `--malware-scan quick|full|<folder>` · `--malware-update`.

## 9. History & quarantine

Three sub-pages: **Runs** · **Find & restore** · **Find deleted files**.

**Runs:** every run (manual, scheduled, command line, AI assistant) is recorded: time, source, cleaned, freed right away, in quarantine,
files, skipped. The lower pane shows the run's **CSV log** (each file: action, size, rule).

- **Quarantine**: files are **moved** to `…/quarantine/<run id>/` instead of deleted. Kept **7 days** (Settings) then purged.
  Files on **another drive** (e.g. `node_modules` on D:) are quarantined **on that drive** – hidden folder `D:\.tck-quarantine\<run id>` –
  moved instantly, never copied onto the system drive. If that folder can't be created (read-only drive, RAM disk) they are copied to the
  main quarantine when there is room; otherwise the file is **left as is** (the log says `no-space`). Quarantined space is freed when purged. The store folder is
  readable only by your account; if its drive is unplugged (USB, network drive) that clean-up is kept until the drive is back.
- **Undo**: restores every quarantined file of the run to **its original place** (never overwrites a newer file).
- **Purge**: deletes the run's quarantined files for good. **Purge expired**: purges every run older than the retention.
- **Deleted** files (Safe items) and **system cleanup commands** (DISM, journalctl, docker prune) cannot be undone.
- The quarantine list is written **file by file as each one moves** – an app crash mid-cleanup can still be undone. Files that could
  not be restored (a newer file with the same name, a removed drive…) stay in quarantine – press **Undo** again once resolved. A cleanup
  **interrupted midway** shows up in the list as *interrupted midway* the next time the app opens – undo it as usual.
- **Export report…**: a report of the **selected run** or **all runs** – **HTML** (opens in a browser, can be printed to PDF: totals,
  each run, each item by group) or **CSV** (opens in Excel). **Organization name on reports…** prints your company / department at the top.
  **Clean report** (Pro) removes the tCleanKit name and logo – as in every tKit app; the free edition still exports, with tCleanKit branding.

**Find & restore:** type a file / folder name (empty = all) → **Find** across every run. The *Status* column says whether a file can come back:
*Quarantined – restorable* · *In the Recycle Bin* (press **Open Recycle Bin**) · *Deleted* (Safe items – apps recreate them) · *Restored / purged*.
Tick files, then **Restore** (to where they were) or **Restore to folder…**. Nothing is ever overwritten: if a file with the same name exists,
the restored one is named `name (restored).ext`. Restoring every file of a run marks the run *undone*.
To be able to get caches / temporary files back too: Settings › Cleaning & safety › **Keep Safe items in quarantine for 1 day too** (space is freed after 1 day).
Command line: `tCleanKit-cli --restore <name> [--to <folder>] --yes`.

**Find deleted files** (deleted outside tCleanKit – Shift+Delete, emptied Recycle Bin…): tCleanKit **does not scan drives to recover files**; it
walks you through the official ways and opens the right tool. The top line shows the **drive type**: on an SSD with TRIM, deleted files are
usually erased for real within seconds / minutes – recovering from the drive almost never works (for any software); HDDs / USB sticks / memory
cards have a chance if not overwritten. **Stop copying / installing onto that drive.**
1. **Recycle Bin** (Recycle Bins of all users / servers: tFolderAudit).
2. **Cloud recycle bin** – OneDrive, Google Drive (about 30 days).
3. **Previous versions** – Windows: File History, restore points / shadow copies: **Previous versions of a folder…** opens the Properties of the
   folder that held the file (*Previous Versions* tab) · macOS: Time Machine · Linux: Timeshift / Btrfs snapshots / backups.
4. **Windows File Recovery** (`winfr`, Microsoft's free tool from Microsoft Store): pick the drive, a **target folder on another drive** (required),
   a filter (`*.docx`, `\Users\Name\Documents\`), *Thorough scan* (`/extensive` – formatted drives, FAT / exFAT USB sticks / memory cards, files
   deleted long ago). tCleanKit shows the command, asks again, then runs it in an administrator command window – you see the progress and type
   `y` when winfr asks. Linux: the OS's recovery tools (PhotoRec / TestDisk).

## 10. Settings

- **General:** language, text size (change them here or with the header buttons – **applied right away**, no need to restart the app; a running scan / clean-up, background jobs and the page you are on stay as they are), clean-up animation, tinsoftware app promo.
  **Right-click menu:** adds a **t C l e a n K i t ▸** submenu when you right-click a drive / folder (Windows: Explorer – on Windows 11
  under *Show more options*; Linux: Nautilus, Dolphin, Nemo). Written for the current account, no administrator rights, untick to remove it
  completely; each command can be turned off. **No command deletes anything** – each just opens tCleanKit at the right place; you still
  review and press Clean:
  - Drives: **Scan this drive for junk** (only rules whose folders are on that drive – drive D: usually has just Downloads, moved data…) ·
    **Find unused projects here** · **Empty Recycle Bin…** · **Which apps are using space** · **Move app data to another drive…** ·
    **Compress Windows (Compact OS)…**.
  - Folders / folder background: **Find unused projects here** · **Compress this folder (NTFS)…** · **Open tCleanKit**.
  - If tCleanKit is already open the command goes to **that window** (no second window); during a scan / clean-up it asks you to wait.
    Command line (IT roll-out): `tCleanKit-cli --explorer-menu on|off|status [--off <code,…>]`.
- **Cleaning & safety:** **clean mode** – *By safety level* (recommended: Safe deleted, Review / Expert quarantined) · *Always
  quarantine* · *To the Recycle Bin* · *Delete*; quarantine days; **Keep Safe items in quarantine for 1 day too** (restorable for 24 hours, then purged); **exclusions** (never scanned / cleaned); extra AI model folders;
  data folder.
- **Organization policy** (companies, schools): IT deploys a `policy.json` via GPO / Intune / device management – Windows
  `%ProgramData%\tinsoftware\tCleanKit\policy.json`, Linux `/etc/tcleankit/policy.json`, macOS `/Library/Application Support/tinsoftware/tCleanKit/policy.json`
  (or the `TCK_POLICY` variable, or next to the program). Keys: `org` (organization name), `allowRules` / `denyRules` (rule ids or groups
  such as `browser` – deny beats allow), `cleanMode` (`risk` · `quarantine` · `recycle` · `delete`), `quarantineDays` (1–90), `excludes`
  (added to the exclusions), `lockSettings` (locks clean mode / quarantine days), `reportDir` (shared folder, e.g. `\\server\share\tck` – each
  PC writes `<host>.csv`, one line per clean-up). Applies to the app, command line, schedule and MCP; this page shows a summary. An invalid
  file is **not applied** at all and the error is shown. The user's own settings stay in `settings.json` – removing the policy restores them.
  Sample file: `tCleanKit-cli --policy template`.
- **Schedule** (Pro): section 12. **AI assistant (MCP):** section 13.
- **Linked apps:** find & open other tinsoftware apps (tFolderAudit, tNetKit, tVideoAuto, tMediaKit) – identical in every tKit app.
  **Install / reinstall…** downloads the official release (SHA-256 checked) and installs it **into exactly the folder you choose** – no
  extra subfolder; the suggestion sits next to tKit apps you already have (e.g. `E:\SOFTWARE\tNetKit` when tCleanKit is in
  `E:\SOFTWARE\tCleanKit`) or `…\tinsoftware\<Name>`. A folder holding other files asks to use a subfolder. Installed apps also get
  **Move…**: copies the whole install folder, verifies every file, then removes the old one and fixes Desktop / Start menu shortcuts
  (that app fixes its own settings the first time it opens in the new place).
  At the bottom: **Browser – tKit tinsoftware extension** – click **CONNECT BROWSERS** so the tKit tinsoftware extension (Chrome, Edge,
  Brave, Cốc Cốc, Firefox) can call tCleanKit on this computer (written for your account only, no admin rights, no network port);
  **Disconnect** removes it. Extension popup buttons: **Quick junk scan** (read-only, about 10 seconds at most, the selected groups –
  except Docker / system commands), **Clean up this computer** (opens tCleanKit on the Clean up tab), **Clean browser cache** (opens
  Custom clean filtered to the Browsers group); the popup also shows the last clean / last scan. **The extension deletes nothing** – you
  pick & click Clean in the tCleanKit window as usual (to quarantine, can be undone). Move… re-writes the path for connected browsers.
  Command line: `tCleanKit-cli --browser-status | --browser-install [chrome,edge,…] | --browser-uninstall [list]`.
- **License & updates** (same in every tKit app): Pro status, **Activate Pro…**, **Buy a license** (offline computer: Activate Pro
  shows "This computer's machine ID" – get a key at tbox.tinsoftware.net/activate from your phone or another computer);
  **updates** – auto check, auto download & restart, **Check for updates**, current version; **Advanced**: clean old versions,
  proxy; **cleaning rules** (auto-download new rules every 7 days in the background – paths for new apps without updating tCleanKit;
  downloaded sets are checked first, and a set with any path pointing at a drive root, the home folder, Documents, Desktop, Windows… is rejected).
  **Install folder:** where tCleanKit lives (portable: settings travel with this folder) · **Open folder** · **Move…** – copies the
  whole install folder to the new place (keeping settings, license, portable data, quarantine), reopens tCleanKit there and removes the
  old folder; shortcuts, the automatic cleanup schedule and added AI assistants (MCP) are updated. Wait for scans / cleanups to finish first.

## 11. Safety levels & what is never touched

| Level | Meaning | Default action |
|---|---|---|
| **Safe** | Caches, temp files – apps recreate them. | Delete |
| **Review** | Small loss of convenience: re-downloads (Windows Update cache, downloaded models), thumbnails, Recycle Bin. | Quarantine 7 days |
| **Expert** | Only if you understand it: Windows.old, Prefetch, LM Studio models, Exchange logs. | Quarantine 7 days |

tCleanKit **never**:

- cleans the **registry** ("registry fixing" doesn't make PCs faster and can break Windows – Microsoft does not support it);
- disables services, deletes restore points, touches drivers; uninstalls software **on its own** – only when **you press
  Uninstall**, and always with the program's / Windows' **official uninstaller** (section 8); leftovers go to quarantine,
  leftover registry keys are only reported; preinstalled apps are removed only when you press Remove, with
  `Remove-AppxPackage` for the current account, and can be reinstalled from Microsoft Store (section 8);
- touches **documents, photos, messages, passwords, cookies, history, bookmarks**;
- deletes open files, files newer than the rule's minimum age (checked **again at clean time**, not only at scan time), **excluded**
  paths (also in Unused projects and leftovers), or follows **links** (symlinks / junctions) out of a rule's folder;
- removes **your existing empty folders** – it only removes folders that became empty because their junk was cleaned;
- **runs as administrator on its own** – it elevates only when you press **Run as administrator** (via the Windows UAC prompt);
- sends scan results to tinsoftware – everything runs and stays **on this PC**.

## 12. Scheduled cleaning & servers

**Scheduled cleaning** (Pro) – Settings › Schedule: daily / weekly / monthly, hour, only when idle, only on AC power, only when the
system drive has less than N% free → **Schedule**. The OS runs `tCleanKit-cli --auto` (Windows **Task Scheduler** – folder
`tinsoftware`, Linux **systemd** user timer, macOS **launchd**) – no need to open the app. Scheduled runs **only clean selected
Safe items** and are logged like manual runs.

**Server pack** (Pro, Server group) for Windows Server / RDS: temp files & browser caches of **all users** (Remote Desktop
hosts), IIS logs older than 30 days, old SQL Server ERRORLOGs, WSUS cleanup (`Invoke-WsusServerCleanup`), Exchange transaction log
report (report only – truncate them properly with a full backup). Run as administrator.

## 13. AI assistant (MCP)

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

## 14. Command line

`tCleanKit-cli` (Windows `tCleanKit-cli.exe`) does everything the app does: scan, clean, undo, Zalo, AI models, outdated software,
schedule, MCP. See the **Command-line guide** (button at the top of the Guide window).

```
tCleanKit-cli --scan
tCleanKit-cli --clean --yes
tCleanKit-cli --history
tCleanKit-cli --undo 20261215-093000
```

## 15. Troubleshooting

- **"needs admin"**: Windows – press **Run as administrator** in the header (or right-click `tCleanKit.exe` › Run as administrator). Linux – `sudo tCleanKit-cli --clean …`.
- **"close … first"**: the open app holds its files – close it (including the tray icon) and **Scan again**.
- **Drive still full after cleaning**: quarantined files free space only when purged (History & quarantine › Purge). Check AI &
  Developer (models, WSL disks) and Zalo – usually the biggest. To find large files by folder, use **tFolderAudit**.
- **Many files skipped**: files in use, or locked by antivirus – normal, they go next time.
- **Antivirus warning**: the app deletes many files quickly – allow it. Official builds come from tinsoftware's GitHub Releases
  with SHA-256 checksums.

## 16. FAQ

- **Will clearing browser cache sign me out?** No – only *Cache / Code Cache / GPUCache* folders; cookies, passwords, history stay.
- **How often should I clean?** Office PCs: once a month is plenty. Caches grow back; cleaning too often makes apps slower at
  first.
- **Will it make my PC faster?** Mostly it **reclaims space**. A PC gets noticeably faster only when the system drive is **nearly
  full** (under 10–15% free).
- **Does it clean the registry?** No, and you shouldn't use any tool that does – section 11.
- **Does tCleanKit run in the background?** No. Scheduled cleaning is the OS starting the command-line edition, which then exits.

## 17. Pro license

Free forever: scan & clean every junk group manually (except Server), quarantine & undo, Zalo, outdated software, read-only MCP,
command line. **Pro** (30-day trial): scheduled cleaning, server pack (RDS, IIS, SQL Server, WSUS, Exchange), merging duplicate AI
models, letting the AI assistant clean & undo, clean reports (no tCleanKit branding – section 9). The tKit license is shared between tinsoftware apps. Activate in
Settings › License & updates › **Activate Pro…** or `tCleanKit-cli --activate <key>`.

- **tCleanKit key** – short key `TCK-XXXX-XXXX-XXXX-XXXX` (online activation, the server counts computers) or long key `TCK1-…` /
  `.lic` file (no Internet needed). Unlocks tCleanKit only; perpetual or annual.
- **tKit Suite key** (`TKS-…` / `TKS1-…`): **one key unlocks Pro in every tKit app** (tFolderAudit, tNetKit, tVideoAuto,
  tCleanKit and future apps). Annual only; seats are counted **per computer** – one computer using several tKit apps takes 1 seat.
  Activate in **one** app and the other tKit apps on the computer pick it up (stored in the shared
  `%APPDATA%\tinsoftware\tkit.lic` · `~/.config/tinsoftware/tkit.lic`). Removing a Suite key removes it from the whole computer.
  Settings › License & updates shows "Pro – tKit Suite · <organization> · N computers · expires …" and an **Applies to** line.
  The 30-day trial and the list of Pro features stay per app.
