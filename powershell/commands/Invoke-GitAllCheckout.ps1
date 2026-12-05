function Invoke-GitAllCheckout {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param(
        [string]$Branch,
        [System.IO.DirectoryInfo[]]$Repositories
    )
    $failed = $false
    foreach ($repo in $Repositories) {
        Write-Host "`n=== $($repo.Name) ===" -ForegroundColor Cyan
        git -C $repo.FullName checkout $Branch
        if ($LASTEXITCODE -ne 0) { $failed = $true }
    }
    if ($failed) { return 1 }
    return 0
}
