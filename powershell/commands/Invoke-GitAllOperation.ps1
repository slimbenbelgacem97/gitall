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

function Start-GitAllLiveRunspace {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param(
        [System.Management.Automation.Runspaces.RunspacePool]$RunspacePool,
        [string]$RepositoryPath,
        [string]$Operation,
        [string]$Branch,
        [string]$StartSignalPath,
        [string]$ReadyPath,
        [string]$OutputPath,
        [string]$CompletionPath
    )

    $worker = [powershell]::Create()
    $worker.RunspacePool = $RunspacePool
    $script = {
        param($Path, $GitOperation, $GitBranch, $SignalPath, $WorkerReadyPath, $LogPath, $StatusPath)

        [System.IO.File]::WriteAllText($WorkerReadyPath, '')
        while (-not (Test-Path -LiteralPath $SignalPath)) {
            Start-Sleep -Milliseconds 10
        }

        $arguments = switch ($GitOperation) {
            'pull' { @('pull', '--progress') }
            'fetch' { @('fetch', '--all', '--prune', '--progress') }
            'checkout' { @('checkout', $GitBranch) }
            'create' { @('checkout', '-b', $GitBranch) }
        }
        & git -C $Path @arguments 2>&1 | ForEach-Object {
            $text = if ($_ -is [System.Management.Automation.ErrorRecord]) {
                $_.Exception.Message
            } else {
                "$_"
            }
            [System.IO.File]::AppendAllText($LogPath, $text + [Environment]::NewLine)
        }
        $exitCode = $LASTEXITCODE
        [System.IO.File]::WriteAllText($StatusPath, [string]$exitCode)
    }
    $null = $worker.AddScript($script.ToString()).
        AddArgument($RepositoryPath).
        AddArgument($Operation).
        AddArgument($Branch).
        AddArgument($StartSignalPath).
        AddArgument($ReadyPath).
        AddArgument($OutputPath).
        AddArgument($CompletionPath)
    $asyncResult = $worker.BeginInvoke()
    return [pscustomobject]@{
        Pipeline = $worker
        AsyncResult = $asyncResult
    }
}

function Get-GitAllLiveProgress {
    param([string]$Text)

    $percentMatch = [regex]::Match($Text, '(\d{1,3})%')
    if (-not $percentMatch.Success) {
        return [pscustomobject]@{ Percent = $null; Stage = '' }
    }

    return [pscustomobject]@{
        Percent = [int]$percentMatch.Groups[1].Value
        Stage = $Text.Substring(0, $percentMatch.Index).Trim()
    }
}

function Write-GitAllLiveRow {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param(
        [object[]]$States,
        [int]$NameWidth,
        [int]$Frame
    )

    $spinners = @('|', '/', '-', '\')
    foreach ($state in $States) {
        $percentText = ' --'
        $bar = '----------'
        if ($null -ne $state.Percent) {
            $percentText = '{0,3}' -f $state.Percent
            $filled = [Math]::Min(10, [Math]::Floor($state.Percent / 10))
            $bar = ('#' * $filled).PadRight(10, '-')
        }

        $status = $state.Status
        if ($status -eq 'RUNNING') {
            if ($state.Operation -in @('fetch', 'pull')) {
                $status = if ($state.Stage) {
                    "$($state.Stage) $($spinners[$Frame])"
                } elseif ($state.Operation -eq 'fetch') {
                    "FETCHING $($spinners[$Frame])"
                } else {
                    "PULLING $($spinners[$Frame])"
                }
            } else {
                $status = "RUNNING $($spinners[$Frame])"
            }
        }
        $duration = if ($state.Timer.IsRunning) {
            $state.Timer.Elapsed.TotalSeconds
        } else {
            $state.Duration
        }
        $durationText = if ($null -ne $state.ExitCode) {
            '({0:N1}s, exit {1})' -f $duration, $state.ExitCode
        } else {
            '({0:N1}s)' -f $duration
        }
        $line = '{0} [{1}] {2}% {3} {4}' -f `
            $state.Repository.Name.PadRight($NameWidth), $bar, $percentText, $status, $durationText
        [Console]::Write("`r$([char]27)[2K$line$([Environment]::NewLine)")
    }
}

function Invoke-GitAllLiveProgress {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param(
        [string]$Operation,
        [string]$Branch,
        [System.IO.DirectoryInfo[]]$Repositories,
        [bool]$Parallel
    )

    $tempDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tempDirectory
    $states = @()
    for ($index = 0; $index -lt $Repositories.Count; $index++) {
        $outputPath = Join-Path $tempDirectory "$index.output"
        $completionPath = Join-Path $tempDirectory "$index.exit"
        $null = New-Item -ItemType File -Path $outputPath
        $states += [pscustomobject]@{
            Repository = $Repositories[$index]
            Operation = $Operation
            StartSignalPath = Join-Path $tempDirectory "$index.start"
            ReadyPath = Join-Path $tempDirectory "$index.ready"
            OutputPath = $outputPath
            CompletionPath = $completionPath
            OutputLength = 0
            Pipeline = $null
            AsyncResult = $null
            Timer = [Diagnostics.Stopwatch]::new()
            Duration = 0.0
            Output = [System.Collections.Generic.List[string]]::new()
            Percent = $null
            Stage = ''
            Status = 'WAITING'
            ExitCode = $null
        }
    }

    $nameWidth = ($Repositories | ForEach-Object { $_.Name.Length } | Measure-Object -Maximum).Maximum
    $completed = 0
    $failed = $false
    $nextSequentialIndex = 0
    $frame = 0
    $cursorHidden = $false
    $runspacePool = $null

    try {
        [Console]::Write("$([char]27)[?25l")
        $cursorHidden = $true
        for ($index = 0; $index -lt $states.Count; $index++) {
            if ($Parallel -or $index -eq 0) {
                $states[$index].Status = 'RUNNING'
            }
        }
        Write-GitAllLiveRow -States $states -NameWidth $nameWidth -Frame $frame

        $runspacePool = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspacePool(1, $Repositories.Count)
        $runspacePool.Open()
        if ($Parallel) {
            foreach ($state in $states) {
                $run = Start-GitAllLiveRunspace -RunspacePool $runspacePool -RepositoryPath $state.Repository.FullName `
                    -Operation $Operation -Branch $Branch -StartSignalPath $state.StartSignalPath `
                    -ReadyPath $state.ReadyPath `
                    -OutputPath $state.OutputPath -CompletionPath $state.CompletionPath
                $state.Pipeline = $run.Pipeline
                $state.AsyncResult = $run.AsyncResult
            }

            $allReady = $false
            while (-not $allReady) {
                $allReady = $true
                foreach ($state in $states) {
                    if (-not (Test-Path -LiteralPath $state.ReadyPath)) {
                        $allReady = $false
                        if ($state.AsyncResult.IsCompleted) {
                            throw "Failed to start the progress worker for '$($state.Repository.Name)'."
                        }
                    }
                }
                if (-not $allReady) {
                    $frame = ($frame + 1) % 4
                    [Console]::Write("$([char]27)[$($states.Count)A")
                    Write-GitAllLiveRow -States $states -NameWidth $nameWidth -Frame $frame
                    Start-Sleep -Milliseconds 50
                }
            }
            foreach ($state in $states) {
                $state.Timer.Start()
                [System.IO.File]::WriteAllText($state.StartSignalPath, '')
            }
        } else {
            $state = $states[0]
            $run = Start-GitAllLiveRunspace -RunspacePool $runspacePool -RepositoryPath $state.Repository.FullName `
                -Operation $Operation -Branch $Branch -StartSignalPath $state.StartSignalPath `
                -ReadyPath $state.ReadyPath `
                -OutputPath $state.OutputPath -CompletionPath $state.CompletionPath
            $state.Pipeline = $run.Pipeline
            $state.AsyncResult = $run.AsyncResult
            while (-not (Test-Path -LiteralPath $state.ReadyPath)) {
                if ($state.AsyncResult.IsCompleted) {
                    throw "Failed to start the progress worker for '$($state.Repository.Name)'."
                }
                $frame = ($frame + 1) % 4
                [Console]::Write("$([char]27)[$($states.Count)A")
                Write-GitAllLiveRow -States $states -NameWidth $nameWidth -Frame $frame
                Start-Sleep -Milliseconds 50
            }
            $state.Timer.Start()
            [System.IO.File]::WriteAllText($state.StartSignalPath, '')
            $nextSequentialIndex = 1
        }

        while ($completed -lt $states.Count) {
            for ($index = 0; $index -lt $states.Count; $index++) {
                $state = $states[$index]
                if ($null -eq $state.Pipeline -or $null -ne $state.ExitCode) {
                    continue
                }

                $text = [System.IO.File]::ReadAllText($state.OutputPath)
                if ($text.Length -gt $state.OutputLength) {
                    $newText = $text.Substring($state.OutputLength)
                    $state.OutputLength = $text.Length
                    foreach ($line in ($newText -split "`r?`n")) {
                        if ($line.Length -gt 0) {
                            $state.Output.Add($line)
                        }
                        if ($Operation -in @('fetch', 'pull')) {
                            $progress = Get-GitAllLiveProgress -Text $line
                            if ($null -ne $progress.Percent) {
                                $state.Percent = $progress.Percent
                                $state.Stage = $progress.Stage
                            }
                        }
                    }
                }

                if (Test-Path -LiteralPath $state.CompletionPath) {
                    $state.ExitCode = [int][System.IO.File]::ReadAllText($state.CompletionPath)
                    $state.Timer.Stop()
                    $state.Duration = $state.Timer.Elapsed.TotalSeconds
                    $state.Status = if ($state.ExitCode -eq 0) { 'SUCCESS' } else { 'FAILED' }
                    if ($state.ExitCode -eq 0) { $state.Percent = 100 }
                    if ($state.ExitCode -ne 0) { $failed = $true }
                    $completed++

                } elseif ($state.AsyncResult.IsCompleted) {
                    $null = $state.Pipeline.EndInvoke($state.AsyncResult)
                    $state.Pipeline.Dispose()
                    $state.Pipeline = $null
                    $state.Timer.Stop()
                    $state.Duration = $state.Timer.Elapsed.TotalSeconds
                    $state.ExitCode = 1
                    $state.Status = 'FAILED'
                    $failed = $true
                    $completed++
                }

                if ($null -ne $state.ExitCode -and -not $Parallel -and $nextSequentialIndex -lt $states.Count) {
                    $next = $states[$nextSequentialIndex]
                    $next.Status = 'RUNNING'
                    $run = Start-GitAllLiveRunspace -RunspacePool $runspacePool -RepositoryPath $next.Repository.FullName `
                        -Operation $Operation -Branch $Branch -StartSignalPath $next.StartSignalPath `
                        -ReadyPath $next.ReadyPath `
                        -OutputPath $next.OutputPath -CompletionPath $next.CompletionPath
                    $next.Pipeline = $run.Pipeline
                    $next.AsyncResult = $run.AsyncResult
                    while (-not (Test-Path -LiteralPath $next.ReadyPath)) {
                        if ($next.AsyncResult.IsCompleted) {
                            throw "Failed to start the progress worker for '$($next.Repository.Name)'."
                        }
                        $frame = ($frame + 1) % 4
                        [Console]::Write("$([char]27)[$($states.Count)A")
                        Write-GitAllLiveRow -States $states -NameWidth $nameWidth -Frame $frame
                        Start-Sleep -Milliseconds 50
                    }
                    $next.Timer.Start()
                    [System.IO.File]::WriteAllText($next.StartSignalPath, '')
                    $nextSequentialIndex++
                }
            }

            $frame = ($frame + 1) % 4
            [Console]::Write("$([char]27)[$($states.Count)A")
            Write-GitAllLiveRow -States $states -NameWidth $nameWidth -Frame $frame
            if ($completed -lt $states.Count) {
                Start-Sleep -Milliseconds 100
            }
        }

        [Console]::Write("$([char]27)[?25h")
        $cursorHidden = $false
        foreach ($state in $states) {
            if ($state.Output.Count -gt 0) {
                Write-Host "=== $($state.Repository.Name) ==="
                Write-Host ($state.Output -join [Environment]::NewLine)
            }
        }
    } finally {
        if ($cursorHidden) {
            [Console]::Write("$([char]27)[?25h")
        }
        foreach ($state in $states) {
            if ($null -ne $state.Pipeline) {
                if ($state.AsyncResult.IsCompleted) {
                    $null = $state.Pipeline.EndInvoke($state.AsyncResult)
                } else {
                    $state.Pipeline.Stop()
                }
                $state.Pipeline.Dispose()
            }
        }
        if ($null -ne $runspacePool) {
            $runspacePool.Close()
            $runspacePool.Dispose()
        }
        Remove-Item -LiteralPath $tempDirectory -Recurse -Force
    }

    if ($failed) { return 1 }
    return 0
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

    if (-not [Console]::IsOutputRedirected) {
        return Invoke-GitAllLiveProgress -Operation $Operation -Branch $Branch `
            -Repositories $Repositories -Parallel $Parallel
    }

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
