# Windows Recuperation Scripts

Utility scripts for **Windows 11** developers to streamline the process of backing up before a format, reinstalling essential tools after a fresh install, and restoring WSL environments.

> Personal toolkit — but full of useful tricks for any dev who formats Windows regularly.

---

## Prerequisites

- **Windows 11** with PowerShell 5.1+
- **winget** (comes pre-installed on Windows 11)
- **WSL** (for backup/restore scripts)

---

## Recommended Order of Execution

### Before formatting Windows

1. **Backup WSL** — `backup_wsl_in_windows.ps1` (or `backup_wsl_internal.sh` from inside WSL)

### After fresh Windows 11 install

1. **Enable script execution** — `activate_comands_windows.ps1`
2. **Install dev apps** — `install_dev_apps.ps1`
3. **Enable WSL** — `activate_wsl.ps1` → **restart PC**
4. Install your preferred Linux distro from the Microsoft Store
5. **Restore backup into WSL** — `copy_files_to_wsl.ps1`

---

## Scripts

### `activate_comands_windows.ps1`

Sets the PowerShell execution policy to `RemoteSigned` for the current user, allowing local scripts to run. **Run this first on a fresh Windows install.**

```powershell
# Run in PowerShell
.\activate_comands_windows.ps1
```

> **Tip:** Without this, Windows blocks all `.ps1` scripts by default.

---

### `install_dev_apps.ps1`

Installs a curated list of developer applications via **winget**:

| App | winget ID |
|-----|-----------|
| Git | `Git.Git` |
| GitHub Desktop | `GitHub.GitHubDesktop` |
| VS Code | `Microsoft.VisualStudioCode` |
| uv (Python) | `astral-sh.uv` |
| Docker Desktop | `Docker.DockerDesktop` |
| Postman | `Postman.Postman` |
| Windows Terminal | `Microsoft.WindowsTerminal` |
| Google Chrome | `Google.Chrome` |
| Brave Browser | `Brave.Brave` |
| Warp Terminal | `Warp.Warp` |
| DBeaver | `DBeaver.DBeaver.Community` |

Also automatically adds Git to the system `PATH` if not already present.

```powershell
# Run in PowerShell as Administrator (needed for PATH changes)
.\install_dev_apps.ps1
```

> **Tip:** Edit the `$apps` array to add/remove apps for your own setup.

---

### `activate_wsl.ps1`

Enables **WSL 2** on Windows by activating the required features (`Microsoft-Windows-Subsystem-Linux` and `VirtualMachinePlatform`) and sets WSL 2 as default.

```powershell
# Run in PowerShell as Administrator
.\activate_wsl.ps1
# RESTART your PC after running this
```

After restart, install a distro:

```powershell
wsl --install -d Ubuntu
```

---

### `backup_wsl_in_windows.ps1`

Interactive PowerShell script that backs up WSL data **from Windows side**. Features:

- **Selects WSL distro and user** interactively
- **Three backup modes for projects:**
  - Full backup (all files, excludes `node_modules`, `.git`, `vendor`, `dist`, `build`)
  - Only `.env` files (great for saving secrets without huge archives)
  - Skip projects
- **Optional `.ssh` backup** — your SSH keys
- **Optional `.git-credentials` backup**
- **Flexible destination** — supports both Windows (`C:\...`) and WSL (`/mnt/c/...`) paths

```powershell
.\backup_wsl_in_windows.ps1
```

> **Tip:** Save the backup to a USB drive or cloud-synced folder before formatting.

---

### `backup_wsl_internal.sh`

Simpler backup script meant to be run **from inside WSL** directly. Backs up `/home/projetos` and `/home/.ssh` to `/mnt/d/backup_windows`.

```bash
# Run inside WSL
chmod +x backup_wsl_internal.sh
./backup_wsl_internal.sh
```

> **Tip:** Use this as a quick alternative if you prefer working from the Linux terminal.

---

### `copy_files_to_wsl.ps1`

Restores backup files from Windows into a WSL distribution. Features:

- **Lists files** in the source directory with sizes
- **Selects WSL distro and user** interactively
- **Auto-extracts `.tar.gz`** files after copying
- **Fixes file ownership** (`chown`) for all copied/extracted files
- **Removes archives** after successful extraction

```powershell
.\copy_files_to_wsl.ps1
```

Typical usage — point it to the directory where your backup `.tar.gz` files are:

```
Enter the Windows directory path: C:\Users\you\bkp_dev
Select distribution: Ubuntu
Destination in WSL: /home/youruser
```

> **Tip:** This script handles the common WSL permission issue where files copied from Windows are owned by `root`.

---

## Quick Cheatsheet

```
┌─────────────────────────────────────────────────┐
│             BEFORE FORMAT                       │
│                                                 │
│  backup_wsl_in_windows.ps1                      │
│    └─> saves projetos, .ssh, .git-credentials   │
│        to a safe location (USB/cloud)           │
└─────────────────────────────────────────────────┘
                     ↓  FORMAT  ↓
┌─────────────────────────────────────────────────┐
│             AFTER FRESH INSTALL                 │
│                                                 │
│  1. activate_comands_windows.ps1                │
│  2. install_dev_apps.ps1                        │
│  3. activate_wsl.ps1 → restart                  │
│  4. Install Linux distro from Store             │
│  5. copy_files_to_wsl.ps1                       │
│     └─> restores projetos, .ssh, credentials    │
└─────────────────────────────────────────────────┘
```

---

## License

Personal project — feel free to fork and adapt to your own workflow.
