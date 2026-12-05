function Get-GitAllParallelDefault {
    $configPath = Join-Path $HOME '.gitallconfig'
    if (-not (Test-Path -LiteralPath $configPath)) {
        return $false
    }

    $parallel = $false
    foreach ($line in Get-Content -LiteralPath $configPath) {
        if ($line -match '^\s*parallel\s*=\s*(true|false)\s*$') {
            $parallel = $Matches[1] -eq 'true'
        } elseif ($line -match '^\s*parallel\s*=') {
            throw "Invalid parallel setting in '$configPath'. Use true or false."
        }
    }
    return $parallel
}

function Invoke-GitAllConfig {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param([string[]]$Arguments)

    $configPath = Join-Path $HOME '.gitallconfig'
    if ($Arguments.Count -eq 0) {
        $parallel = Get-GitAllParallelDefault
        Write-Host "parallel=$($parallel.ToString().ToLowerInvariant())"
        return 0
    }

    if ($Arguments.Count -ne 2 -or $Arguments[0] -ne 'parallel') {
        Write-Host 'Usage: gitall config [parallel true|false]' -ForegroundColor Red
        return 2
    }
    if ($Arguments[1] -notin @('true', 'false')) {
        Write-Host "Error: parallel must be 'true' or 'false'." -ForegroundColor Red
        return 2
    }

    $lines = @()
    if (Test-Path -LiteralPath $configPath) {
        $lines = @(Get-Content -LiteralPath $configPath | Where-Object { $_ -notmatch '^\s*parallel\s*=' })
    }
    $lines += "parallel=$($Arguments[1])"
    [System.IO.File]::WriteAllLines($configPath, [string[]]$lines, [System.Text.Encoding]::ASCII)
    Write-Host "Set parallel=$($Arguments[1]) in $configPath"
    return 0
}

function Invoke-GitAllCaptured {
    param(
        [string]$RepositoryPath,
        [string]$Operation,
        [string]$Branch
    )

    switch ($Operation) {
        'pull' { $output = @(& git -C $RepositoryPath pull 2>&1) }
        'fetch' { $output = @(& git -C $RepositoryPath fetch --all --prune 2>&1) }
        'checkout' { $output = @(& git -C $RepositoryPath checkout $Branch 2>&1) }
        'create' { $output = @(& git -C $RepositoryPath checkout -b $Branch 2>&1) }
    }
    $exitCode = $LASTEXITCODE
    $text = ($output | ForEach-Object {
        if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" }
    }) -join [Environment]::NewLine
    return [pscustomobject]@{
        Output = $text
        ExitCode = $exitCode
    }
}

function Invoke-GitAllOperation {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseUsingScopeModifierInNewRunspaces', '')]
    param(
        [string]$Operation,
        [string]$Branch,
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )

    $mode = if ($Parallel) { 'PARALLEL' } else { 'SEQUENTIAL' }
    Write-Host "Running in $mode mode across $($Repositories.Count) repositories..."

    if (-not $Parallel) {
        $failed = $false
        for ($index = 0; $index -lt $Repositories.Count; $index++) {
            $repo = $Repositories[$index]
            $timer = [Diagnostics.Stopwatch]::StartNew()
            $result = Invoke-GitAllCaptured -RepositoryPath $repo.FullName -Operation $Operation -Branch $Branch
            $timer.Stop()

            if ($result.Output) {
                Write-Host "=== $($repo.Name) ==="
                Write-Host $result.Output
            }
            $status = if ($result.ExitCode -eq 0) { 'SUCCESS' } else { 'FAILED' }
            Write-Host ('[{0}/{1}] {2} {3} ({4:N2}s, exit {5})' -f ($index + 1), $Repositories.Count, $status, $repo.Name, $timer.Elapsed.TotalSeconds, $result.ExitCode)
            if ($result.ExitCode -ne 0) { $failed = $true }
        }
        if ($failed) { return 1 }
        return 0
    }

    $jobs = @()
    $repositoryByJobId = @{}
    $startedAtByJobId = @{}
    foreach ($repo in $Repositories) {
        $job = Start-Job -ArgumentList $repo.FullName, $Operation, $Branch -ScriptBlock {
            param($RepositoryPath, $GitOperation, $GitBranch)
            switch ($GitOperation) {
                'pull' { $output = @(& git -C $RepositoryPath pull 2>&1) }
                'fetch' { $output = @(& git -C $RepositoryPath fetch --all --prune 2>&1) }
                'checkout' { $output = @(& git -C $RepositoryPath checkout $GitBranch 2>&1) }
                'create' { $output = @(& git -C $RepositoryPath checkout -b $GitBranch 2>&1) }
            }
            $exitCode = $LASTEXITCODE
            $text = ($output | ForEach-Object {
                if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" }
            }) -join [Environment]::NewLine
            [pscustomobject]@{
                Output = $text
                ExitCode = $exitCode
            }
        }
        $jobs += $job
        $repositoryByJobId[$job.Id] = $repo
        $startedAtByJobId[$job.Id] = [Diagnostics.Stopwatch]::StartNew()
    }

    $completed = 0
    $failed = $false
    $processedJobIds = @{}
    while ($completed -lt $jobs.Count) {
        $foundCompletion = $false
        foreach ($job in $jobs) {
            if ($processedJobIds.ContainsKey($job.Id)) {
                continue
            }
            if ($job.State -notin @('Completed', 'Failed', 'Stopped')) {
                continue
            }

            $result = @(Receive-Job -Job $job -ErrorAction SilentlyContinue) | Select-Object -Last 1
            $timer = $startedAtByJobId[$job.Id]
            $timer.Stop()
            $repo = $repositoryByJobId[$job.Id]
            if ($null -ne $result -and $result.Output) {
                Write-Host "=== $($repo.Name) ==="
                Write-Host $result.Output
            }
            $exitCode = if ($null -ne $result) { $result.ExitCode } else { 1 }
            $status = if ($exitCode -eq 0) { 'SUCCESS' } else { 'FAILED' }
            Write-Host ('[{0}/{1}] {2} {3} ({4:N2}s, exit {5})' -f ($completed + 1), $jobs.Count, $status, $repo.Name, $timer.Elapsed.TotalSeconds, $exitCode)
            if ($exitCode -ne 0) { $failed = $true }

            $processedJobIds[$job.Id] = $true
            Remove-Job -Job $job -Force
            $completed++
            $foundCompletion = $true
        }
        if (-not $foundCompletion) {
            Start-Sleep -Milliseconds 100
        }
    }

    if ($failed) { return 1 }
    return 0
}
