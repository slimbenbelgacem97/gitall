function Invoke-GitAllFetch {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param([System.IO.DirectoryInfo[]]$Repositories)
    $failed = $false
    foreach ($repo in $Repositories) {
        Write-Host "`n=== $($repo.Name) ===" -ForegroundColor Cyan
        git -C $repo.FullName fetch --all --prune
        if ($LASTEXITCODE -ne 0) { $failed = $true }
    }
    if ($failed) { return 1 }
    return 0
}
