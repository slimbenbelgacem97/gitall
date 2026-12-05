function Invoke-GitAllFetch {
    param(
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )
    return Invoke-GitAllOperation -Operation 'fetch' -Repositories $Repositories -Parallel $Parallel
}
