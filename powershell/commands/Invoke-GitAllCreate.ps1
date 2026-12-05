function Invoke-GitAllCreate {
    param(
        [string]$Branch,
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )
    return Invoke-GitAllOperation -Operation 'create' -Branch $Branch -Repositories $Repositories -Parallel $Parallel
}
