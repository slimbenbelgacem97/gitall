function Invoke-GitAllList {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param([System.IO.DirectoryInfo[]]$Repositories)

    Write-Host "`nRepositories in '$((Get-Item .).Name)' ($($Repositories.Count) shown):" -ForegroundColor Yellow
    $table = foreach ($repo in $Repositories) {
        $currentBranch = git -C $repo.FullName rev-parse --abbrev-ref HEAD 2>$null
        $changes = @(git -C $repo.FullName status --porcelain 2>$null)
        $state = if ($changes.Count -gt 0) { "Modified ($($changes.Count))" } else { 'Clean' }
        [PSCustomObject]@{ Repository = $repo.Name; Branch = $currentBranch; Status = $state }
    }
    $table | Format-Table -AutoSize
    return 0
}
