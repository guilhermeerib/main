# PowerShell script to install developer apps via winget

$apps = @(
    "Git.Git"
    "GitHub.GitHubDesktop"
    "Microsoft.VisualStudioCode"
    "astral-sh.uv"
    "Docker.DockerDesktop"
    "Postman.Postman"
    "Microsoft.WindowsTerminal"
    "Google.Chrome"
    "Brave.Brave"
    "Warp.Warp"
    "DBeaver.DBeaver.Community"
)

foreach ($app in $apps) {
    Write-Host "Installing $app..." -ForegroundColor Cyan
    winget install --id $app --accept-source-agreements --accept-package-agreements -e --silent
    Write-Host ""
}

# Add Git to PATH
$gitPath = "C:\Program Files\Git\cmd"
if (Test-Path $gitPath) {
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    if ($currentPath -notlike "*$gitPath*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$gitPath", "Machine")
        Write-Host "Git added to system PATH." -ForegroundColor Green
    } else {
        Write-Host "Git is already in system PATH." -ForegroundColor Yellow
    }
} else {
    Write-Host "Git installation path not found at $gitPath. Please add it manually." -ForegroundColor Red
}

Write-Host "All apps installed." -ForegroundColor Green
