# Backup WSL directories

# Prompt for backup destination path
$defaultUser = $env:USERPROFILE -replace '^[A-Za-z]:\\', ''
$defaultBackupPath = "/mnt/c/$($defaultUser -replace '\\', '/')/bkp_dev"
Write-Host "Backup destination path (default: $defaultBackupPath):" -ForegroundColor Cyan
$backupPath = Read-Host "Path"
if ([string]::IsNullOrWhiteSpace($backupPath)) {
    $backupPath = $defaultBackupPath
}

# Convert between Windows and WSL paths
if ($backupPath -match '^[A-Za-z]:\\') {
    $winBackupPath = $backupPath
    $driveLetter = $backupPath.Substring(0, 1).ToLower()
    $wslBackupPath = "/mnt/$driveLetter" + ($backupPath.Substring(2) -replace '\\', '/')
} elseif ($backupPath -match '^/mnt/([a-z])') {
    $wslBackupPath = $backupPath -replace '\\', '/'
    $winDrive = $Matches[1].ToUpper()
    $winBackupPath = "$winDrive`:" + ($backupPath.Substring(6) -replace '/', '\')
} else {
    $wslBackupPath = $backupPath -replace '\\', '/'
    $winBackupPath = $backupPath
}

Write-Host "Backup destination: $backupPath ($wslBackupPath)" -ForegroundColor Green

# List available WSL distros
$distros = wsl --list --quiet | ForEach-Object { ($_ -replace "`0", "").Trim() } | Where-Object { $_ -ne "" }

if (-not $distros -or $distros.Count -eq 0) {
    Write-Host "Error: No WSL distributions found." -ForegroundColor Red
    exit 1
}

Write-Host "Available WSL distributions:" -ForegroundColor Cyan
for ($i = 0; $i -lt $distros.Count; $i++) {
    Write-Host "  [$($i + 1)] $($distros[$i])"
}
Write-Host ""

# Prompt for selection by number
$selection = Read-Host "Select a distribution number (1-$($distros.Count))"

if (-not ($selection -match '^\d+$') -or [int]$selection -lt 1 -or [int]$selection -gt $distros.Count) {
    Write-Host "Error: Invalid selection. Exiting." -ForegroundColor Red
    exit 1
}

$distro = $distros[[int]$selection - 1]
Write-Host "`nSelected: $distro" -ForegroundColor Green
# List available users (home directories) in the selected distro
$users = (wsl -d $distro -- ls /home) -split ' '

if (-not $users -or $users.Count -eq 0) {
    Write-Host "Error: No user directories found in /home." -ForegroundColor Red
    exit 1
}

if ($users.Count -eq 1) {
    $selectedUser = $users[0]
} else {
    Write-Host "`nAvailable users in $distro`:" -ForegroundColor Cyan
    for ($i = 0; $i -lt $users.Count; $i++) {
        Write-Host "  [$($i + 1)] $($users[$i])"
    }
    Write-Host ""

    $userSelection = Read-Host "Select a user number (1-$($users.Count))"

    if (-not ($userSelection -match '^\d+$') -or [int]$userSelection -lt 1 -or [int]$userSelection -gt $users.Count) {
        Write-Host "Error: Invalid selection. Exiting." -ForegroundColor Red
        exit 1
    }

    $selectedUser = $users[[int]$userSelection - 1]
}
$homePath = "/home/$selectedUser"
Write-Host "`nSelected user: $selectedUser ($homePath)" -ForegroundColor Green

Write-Host "`nStarting backup using distro: $distro" -ForegroundColor Green

# Create backup directory if it doesn't exist
wsl -d $distro -- mkdir -p $wslBackupPath

# Backup mode selection
Write-Host "`nBackup mode for projetos:" -ForegroundColor Cyan
Write-Host "  [1] Full backup (all files)"
Write-Host "  [2] Only .env files"
Write-Host "  [3] Skip projetos backup"
Write-Host ""
$backupMode = Read-Host "Select backup mode (1-3)"

if (-not ($backupMode -match '^[123]$')) {
    Write-Host "Error: Invalid selection. Exiting." -ForegroundColor Red
    exit 1
}
    
if ($backupMode -eq "1") {
    # Full backup, excluding build artifacts
    Write-Host "`nBacking up $homePath/projetos (full)..." -ForegroundColor Yellow
    wsl -d $distro -- tar -czf $wslBackupPath/projetos.tar.gz `
        --exclude="node_modules" `
        --exclude=".git" `
        --exclude="vendor" `
        --exclude="dist" `
        --exclude="build" `
        -C $homePath projetos

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Projects backup completed successfully." -ForegroundColor Green
    } else {
        Write-Host "Projects backup failed with exit code $LASTEXITCODE." -ForegroundColor Red
    }
} elseif ($backupMode -eq "2") {
    # Only .env files
    Write-Host "`nBacking up .env files from $homePath/projetos..." -ForegroundColor Yellow
    wsl -d $distro -- bash -c "cd $homePath && find projetos -name '.env' -type f | tar -czf $wslBackupPath/projetos.tar.gz -T -"

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Projects backup completed successfully." -ForegroundColor Green
    } else {
        Write-Host "Projects backup failed with exit code $LASTEXITCODE." -ForegroundColor Red
    }
} else {
    Write-Host "Skipping projetos backup." -ForegroundColor Yellow
}

# Backup .ssh
Write-Host "`nInclude backup of .ssh? (Y/N)" -ForegroundColor Cyan
$includeSSH = Read-Host "Selection"

if ($includeSSH -match '^[Yy]$') {
    Write-Host "`nBacking up $homePath/.ssh..." -ForegroundColor Yellow
    wsl -d $distro -- tar -czf $wslBackupPath/ssh.tar.gz -C $homePath .ssh

    if ($LASTEXITCODE -eq 0) {
        Write-Host "SSH backup completed successfully." -ForegroundColor Green
    } else {
        Write-Host "SSH backup failed with exit code $LASTEXITCODE." -ForegroundColor Red
    }
} else {
    Write-Host "Skipping .ssh backup." -ForegroundColor Yellow
}

# Backup .git-credentials
Write-Host "`nInclude backup of .git-credentials? (Y/N)" -ForegroundColor Cyan
$includeGitCreds = Read-Host "Selection"

if ($includeGitCreds -match '^[Yy]$') {
    Write-Host "`nBacking up $homePath/.git-credentials..." -ForegroundColor Yellow
    wsl -d $distro -- bash -c "if [ -f $homePath/.git-credentials ]; then tar -czvf $wslBackupPath/git-credentials.tar.gz -C $homePath .git-credentials; else echo 'File .git-credentials not found, skipping.'; fi"

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Git credentials backup completed successfully." -ForegroundColor Green
    } else {
        Write-Host "Git credentials backup failed with exit code $LASTEXITCODE." -ForegroundColor Red
    }
} else {
    Write-Host "Skipping .git-credentials backup." -ForegroundColor Yellow
}

Write-Host "`nBackup process finished. Files saved to: $winBackupPath" -ForegroundColor Cyan
