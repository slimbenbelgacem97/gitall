[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$moduleTarget = Join-Path $env:USERPROFILE 'Documents\PowerShell\Modules\gitall'
New-Item -ItemType Directory -Force -Path $moduleTarget | Out-Null
Copy-Item -Path "$PSScriptRoot\powershell\gitall.psd1", "$PSScriptRoot\powershell\gitall.psm1" -Destination $moduleTarget -Force
Copy-Item -Path "$PSScriptRoot\powershell\commands" -Destination $moduleTarget -Recurse -Force

if ($PSVersionTable.PSEdition -ne 'Core') {
    $legacyTarget = Join-Path $env:USERPROFILE 'Documents\WindowsPowerShell\Modules\gitall'
    New-Item -ItemType Directory -Force -Path $legacyTarget | Out-Null
    Copy-Item -Path "$PSScriptRoot\powershell\gitall.psd1", "$PSScriptRoot\powershell\gitall.psm1" -Destination $legacyTarget -Force
    Copy-Item -Path "$PSScriptRoot\powershell\commands" -Destination $legacyTarget -Recurse -Force
}

Write-Host "gitall installed to $moduleTarget"
Write-Host 'Add this line to your $PROFILE:'
Write-Host '  Import-Module gitall'
