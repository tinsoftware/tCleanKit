# Manual cleanup handbook – tCleanKit

*Tiếng Việt: [Cẩm nang tự dọn](tra-cuu.md)*

A pocket guide for technicians and users who want to **clean by hand**, without tCleanKit. Each item: **where → what can go →
the right way → what not to do**. Commands are the official ones from the OS / project.

> Summarised from public documentation by Microsoft, Apple and open-source projects. Always **close the app** before clearing
> its cache, and **back up** before cleaning servers.

## 1. Windows

### 1.1 Official tools

- **Settings › System › Storage › Temporary files** or **Storage Sense** – temp files, Recycle Bin, Windows Update and Delivery
  Optimization caches.
- **Disk Cleanup** (`cleanmgr`) – *Clean up system files* shows Windows Update and previous Windows installations.
- **WinSxS** component store: only `Dism.exe /Online /Cleanup-Image /StartComponentCleanup` (admin). `/ResetBase` makes
  installed updates permanent. **Never delete** `C:\Windows\WinSxS` by hand.
- Preview: `Dism.exe /Online /Cleanup-Image /AnalyzeComponentStore`.
- **Compact OS**: `compact /CompactOS:query` (status) · `compact /CompactOS:always` (on, usually frees ~2 GB) ·
  `compact /CompactOS:never` (off). **Compress rarely written folders** (games, programs):
  `compact /c /s /a /i /exe:xpress8k "<folder>\*"`, undo: `compact /u /s /a /i /exe "<folder>\*"`. Explorer › Properties ›
  *Size on disk* shows the real space used.
- **Move app data to another drive**: prefer the app's own way (e.g. the `OLLAMA_MODELS`, `HF_HOME`, `GRADLE_USER_HOME`
  environment variables); otherwise quit the app, copy the folder to the other drive, rename the old one,
  `mklink /J "<old place>" "<new place>"`, check the app works, then delete the old copy.

### 1.2 Folders that grow

| Folder | What | Safe to delete? |
|---|---|---|
| `%TEMP%` | user temp files | Yes – open files fail, skip them |
| `C:\Windows\Temp` | system temp | Yes (admin) |
| `C:\Windows\SoftwareDistribution\Download` | downloaded updates | Yes – stop `wuauserv` first |
| `C:\ProgramData\Microsoft\Windows\DeliveryOptimization\Cache` | peer update cache | Yes – prefer Storage Sense |
| `%LOCALAPPDATA%\CrashDumps`, `C:\Windows\Minidump`, `MEMORY.DMP` | crash dumps | Yes – unless you are sending them for analysis |
| `C:\Windows.old` | previous Windows | Via Settings / Disk Cleanup – no more rollback |
| `C:\Windows\Prefetch` | launch optimisation data | Don't – Windows manages it |
| `C:\Windows\Installer` | MSI packages for repair / uninstall | **No** – breaks uninstall and patching |
| `hiberfil.sys` | hibernation | `powercfg /h off` if you don't use Hibernate / Fast Startup |
| `pagefile.sys` | virtual memory | **No**; let Windows manage it |

### 1.3 Don't

- "Registry cleaning", "service tuning", disabling Windows Update – no speed gain, real risk.
- Deleting `C:\Windows\Installer`, `WinSxS` or leftover `Program Files` folders you are unsure about.

## 2. Browsers

- Chrome / Edge / Brave: `chrome://settings/clearBrowserData` → tick only **Cached images and files** to stay signed in. Folders:
  `…\User Data\<Profile>\Cache`, `Code Cache`, `GPUCache`.
- Firefox: *Settings › Privacy › Cookies and Site Data › Clear Data* → only *Cached Web Content*. Folder: `…\Profiles\<profile>\cache2`.
- **Never delete** `Login Data`, `Cookies`, `History`, `Bookmarks`, `Local State`.

## 3. Zalo PC

- Data: `%APPDATA%\ZaloPC`, cache `%LOCALAPPDATA%\ZaloPC`, received files `Documents\Zalo Received Files`.
- In Zalo: **Settings › Data** clears cache and changes the received-files folder.
- Move to another drive: quit Zalo → copy the folder to `D:\…` → rename the old folder → `mklink /J "%APPDATA%\ZaloPC"
  "D:\ZaloData\ZaloPC"` → open Zalo and check → delete the old copy.

## 4. AI & developer

| Tool | The right way |
|---|---|
| Ollama | `ollama list`, `ollama rm <model>` – never delete inside `~/.ollama/models/blobs` by hand |
| Hugging Face | `huggingface-cli scan-cache`, `huggingface-cli delete-cache` (or `hf cache …`) |
| pip / uv | `pip cache purge` · `uv cache clean` |
| conda | `conda clean --all` |
| npm / Yarn / pnpm | `npm cache clean --force` · `yarn cache clean` · `pnpm store prune` |
| Gradle | delete `~/.gradle/caches` when not building |
| Go · Cargo | `go clean -cache` · delete `~/.cargo/registry/cache` |
| NuGet | `dotnet nuget locals all --clear` |
| Docker | `docker system df` first · `docker builder prune` · `docker image prune` (`-a` = every unused image) |
| WSL | `wsl --shutdown`, then compact: `Optimize-VHD -Path …\ext4.vhdx -Mode Full` or `diskpart` › `compact vdisk` |
| Xcode | delete `~/Library/Developer/Xcode/DerivedData` |

## 5. Linux

- `sudo journalctl --vacuum-time=14d` (or `--vacuum-size=200M`).
- `sudo apt-get clean` · `sudo apt-get autoremove --purge`.
- `~/.cache/thumbnails` – thumbnails. `~/.local/share/Trash` – Trash.
- Snap keeps old revisions: `sudo snap set system refresh.retain=2`.

## 6. macOS

- **System Settings › General › Storage** – official recommendations.
- `~/Library/Caches/<app>` – deletable with the app closed. `~/Library/Logs` – app logs.
- Never delete `/System` or `/private/var/vm`.

## 7. Windows Server / RDS

- Old user profiles: **System Properties › User Profiles** or the GPO *Delete user profiles older than N days* – never delete
  `C:\Users\<name>` by hand.
- IIS logs: `C:\inetpub\logs\LogFiles` – remove files older than your retention with a scheduled PowerShell task.
- SQL Server: `EXEC sp_cycle_errorlog`; set the number of kept logs in SSMS.
- WSUS: `Invoke-WsusServerCleanup -CleanupObsoleteUpdates -CleanupUnneededContentFiles -DeclineSupersededUpdates`.
- Exchange: transaction logs are truncated **only by a full, Exchange-aware backup** – never delete them by hand.

## 8. In tCleanKit

Every rule in **Custom clean** has a **How to clean by hand** panel matching these items. `tCleanKit-cli --explain <id>` prints the
same at the command line.
