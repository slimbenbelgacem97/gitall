function Invoke-GitAllCheckout {
    param(
        [string]$Branch,
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )
    return Invoke-GitAllOperation -Operation 'checkout' -Branch $Branch -Repositories $Repositories -Parallel $Parallel
}
