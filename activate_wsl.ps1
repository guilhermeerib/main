# PowerShell script to activate WSL

# Enable WSL feature
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart

# Enable Virtual Machine Platform (required for WSL 2)
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart

# Set WSL 2 as default version
wsl --set-default-version 2

Write-Host "WSL features enabled. Please restart your computer to complete the installation."
