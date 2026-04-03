# Copy all files from a Windows directory into a selected WSL distribution

# Prompt for source directory
Write-Host "Enter the Windows directory path to copy files from:" -ForegroundColor Cyan
$sourceDir = Read-Host "Path"

if ([string]::IsNullOrWhiteSpace($sourceDir)) {
    Write-Host "Error: No directory provided. Exiting." -ForegroundColor Red
    exit 1
}

# Normalize and validate source path
$sourceDir = $sourceDir.TrimEnd('\', '/')
if (-not (Test-Path -Path $sourceDir -PathType Container)) {
    Write-Host "Error: Directory '$sourceDir' does not exist." -ForegroundColor Red
    exit 1
}

# List files in the directory
$files = Get-ChildItem -Path $sourceDir -File
if ($files.Count -eq 0) {
    Write-Host "Error: No files found in '$sourceDir'." -ForegroundColor Red
    exit 1
}

Write-Host "`nFiles found in '$sourceDir':" -ForegroundColor Yellow
foreach ($f in $files) {
    Write-Host "  - $($f.Name) ($([math]::Round($f.Length / 1KB, 2)) KB)"
}
Write-Host "  Total: $($files.Count) file(s)`n" -ForegroundColor Yellow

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

# Prompt for distro selection
$selection = Read-Host "Select a distribution number (1-$($distros.Count))"

if (-not ($selection -match '^\d+$') -or [int]$selection -lt 1 -or [int]$selection -gt $distros.Count) {
    Write-Host "Error: Invalid selection. Exiting." -ForegroundColor Red
    exit 1
}

$distro = $distros[[int]$selection - 1]
Write-Host "`nSelected: $distro" -ForegroundColor Green


# List available users in the selected distro
$users = @((wsl -d $distro -- ls /home) -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })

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

# Prompt for WSL destination path
Write-Host "`nEnter the destination path inside WSL (relative to $homePath, e.g. 'projetos/myfiles'):" -ForegroundColor Cyan
$destRelative = Read-Host "Destination"

if ([string]::IsNullOrWhiteSpace($destRelative)) {
    $wslDest = $homePath
} else {
    $destRelative = $destRelative.TrimStart('/')
    $wslDest = "$homePath/$destRelative"
}

Write-Host "`nDestination in WSL: $wslDest" -ForegroundColor Green

# Create destination directory inside WSL
wsl -d $distro -- mkdir -p $wslDest
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to create destination directory '$wslDest'." -ForegroundColor Red
    exit 1
}

# Convert Windows source path to WSL path
$driveLetter = $sourceDir.Substring(0, 1).ToLower()
$wslSourceDir = "/mnt/$driveLetter" + ($sourceDir.Substring(2) -replace '\\', '/')

# Copy all files
Write-Host "`nCopying files from '$sourceDir' to '$wslDest' in $distro...`n" -ForegroundColor Yellow

$successCount = 0
$failCount = 0

foreach ($f in $files) {
    $wslSourceFile = "$wslSourceDir/$($f.Name)"
    $fileName = $f.Name

    Write-Host "  Copying $fileName..." -NoNewline
    wsl -d $distro -- cp "$wslSourceFile" "$wslDest/"

    if ($LASTEXITCODE -ne 0) {
        Write-Host " FAILED" -ForegroundColor Red
        $failCount++
        continue
    }

    Write-Host " OK" -ForegroundColor Green
    $successCount++

    # Extract tar.gz files and chown extracted content
    if ($fileName -match '\.tar\.gz$') {
        # List top-level entries in the archive to know what gets extracted
        $archiveEntries = @(wsl -d $distro -- tar -tzf "$wslDest/$fileName" | ForEach-Object { ($_ -split '/')[0] } | Sort-Object -Unique)

        Write-Host "    Extracting $fileName..." -NoNewline
        wsl -d $distro -- tar -xzf "$wslDest/$fileName" -C "$wslDest"

        if ($LASTEXITCODE -eq 0) {
            Write-Host " OK" -ForegroundColor Green
            # Remove archive after successful extraction
            wsl -d $distro -- rm "$wslDest/$fileName"

            # Set ownership for each extracted entry
            foreach ($entry in $archiveEntries) {
                if ([string]::IsNullOrWhiteSpace($entry)) { continue }
                Write-Host "    Setting ownership ($selectedUser) on $entry..." -NoNewline
                wsl -d $distro -- chown -R "${selectedUser}:${selectedUser}" "$wslDest/$entry"

                if ($LASTEXITCODE -eq 0) {
                    Write-Host " OK" -ForegroundColor Green
                } else {
                    Write-Host " FAILED" -ForegroundColor Red
                }
            }
        } else {
            Write-Host " FAILED" -ForegroundColor Red
        }
    } else {
        # Non-archive file: chown directly
        Write-Host "    Setting ownership ($selectedUser) on $fileName..." -NoNewline
        wsl -d $distro -- chown -R "${selectedUser}:${selectedUser}" "$wslDest/$fileName"

        if ($LASTEXITCODE -eq 0) {
            Write-Host " OK" -ForegroundColor Green
        } else {
            Write-Host " FAILED" -ForegroundColor Red
        }
    }
}

# Summary
Write-Host "`n--- Summary ---" -ForegroundColor Cyan
Write-Host "  Source:      $sourceDir"
Write-Host "  Destination: $wslDest ($distro)"
Write-Host "  Copied:      $successCount file(s)" -ForegroundColor Green
if ($failCount -gt 0) {
    Write-Host "  Failed:      $failCount file(s)" -ForegroundColor Red
}
Write-Host ""
