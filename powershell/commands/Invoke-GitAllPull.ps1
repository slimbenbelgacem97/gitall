function Invoke-GitAllPull {
    param(
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )
    return Invoke-GitAllOperation -Operation 'pull' -Repositories $Repositories -Parallel $Parallel
}
