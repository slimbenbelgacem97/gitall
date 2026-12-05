[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$documents = [Environment]::GetFolderPath('MyDocuments')
if ([string]::IsNullOrWhiteSpace($documents)) {
    $documents = Join-Path $env:USERPROFILE 'Documents'
}

$moduleTarget = Join-Path $documents 'PowerShell\Modules\gitall'
New-Item -ItemType Directory -Force -Path $moduleTarget | Out-Null
Copy-Item -Path "$PSScriptRoot\powershell\gitall.psd1", "$PSScriptRoot\powershell\gitall.psm1" -Destination $moduleTarget -Force
Copy-Item -Path "$PSScriptRoot\powershell\commands" -Destination $moduleTarget -Recurse -Force

if ($PSVersionTable.PSEdition -ne 'Core') {
    $legacyTarget = Join-Path $documents 'WindowsPowerShell\Modules\gitall'
    New-Item -ItemType Directory -Force -Path $legacyTarget | Out-Null
    Copy-Item -Path "$PSScriptRoot\powershell\gitall.psd1", "$PSScriptRoot\powershell\gitall.psm1" -Destination $legacyTarget -Force
    Copy-Item -Path "$PSScriptRoot\powershell\commands" -Destination $legacyTarget -Recurse -Force
}

$profileDirectory = Split-Path -Parent $PROFILE
New-Item -ItemType Directory -Force -Path $profileDirectory | Out-Null
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE | Out-Null
}

$profileContent = Get-Content -LiteralPath $PROFILE -Raw
if ($profileContent -notmatch '(?im)^\s*Import-Module\s+(?:-Name\s+)?gitall(?:\s|$)') {
    Add-Content -LiteralPath $PROFILE -Value "`nImport-Module gitall"
    Write-Host "Added 'Import-Module gitall' to $PROFILE"
} else {
    Write-Host "PowerShell profile already imports gitall: $PROFILE"
}

Write-Host "gitall installed to $moduleTarget"
