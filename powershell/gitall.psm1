Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'commands') -Filter '*.ps1' -File |
    Sort-Object Name |
    ForEach-Object { . $_.FullName }

function gitall {
    <#
    .SYNOPSIS
    Runs Git operations across immediate child repositories.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '')]
    param(
        [Parameter(Position = 0)]
        [string]$Action = 'help',

        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$Remaining,

        [Alias('s')]
        [switch]$Select,

        [Alias('h')]
        [switch]$Help
    )

    if ($Action -in @('-h', '--help')) {
        Show-GitAllHelp -Topic 'help'
        return 0
    }

    $normalizedAction = $Action.ToLowerInvariant()
    $validActions = @('list', 'ls', 'pull', 'fetch', 'checkout', 'create', 'help')
    if ($normalizedAction -notin $validActions) {
        Write-Host "Error: Unknown command '$Action'. Run 'gitall --help' to see available commands." -ForegroundColor Red
        return 2
    }

    if ($normalizedAction -eq 'help') {
        $topic = if ($Remaining.Count -gt 0) { $Remaining[0] } else { 'help' }
        Show-GitAllHelp -Topic $topic
        return 0
    }

    $branch = $null
    $directRepos = @()
    if ($normalizedAction -in @('checkout', 'create')) {
        if ($Remaining.Count -gt 0) {
            $branch = $Remaining[0]
            $Remaining = @($Remaining | Select-Object -Skip 1)
        }
    }

    foreach ($arg in @($Remaining)) {
        if ($arg -eq '--help') {
            Show-GitAllHelp -Topic $normalizedAction
            return 0
        }
        if ($arg -eq '--select') {
            $Select = $true
        } elseif ($arg -notin @('-h', '-s')) {
            $directRepos += $arg
        }
    }

    if ($Help) {
        Show-GitAllHelp -Topic $normalizedAction
        return 0
    }

    if ($normalizedAction -in @('checkout', 'create')) {
        if ([string]::IsNullOrWhiteSpace($branch) -or $branch -in @('-h', '--help', 'help')) {
            Show-GitAllHelp -Topic $normalizedAction
            return 0
        }
    }

    $repos = @(Get-ChildItem -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName '.git') })
    if ($repos.Count -eq 0) {
        Write-Host 'No Git repositories found in the current directory.' -ForegroundColor Yellow
        return 1
    }

    if ($directRepos.Count -gt 0) {
        $repos = @($repos | Where-Object { $directRepos -contains $_.Name })
        if ($repos.Count -eq 0) {
            Write-Host 'No matching repositories found.' -ForegroundColor Yellow
            return 1
        }
    }

    if ($Select) {
        if (Get-Command fzf -ErrorAction SilentlyContinue) {
            $chosen = @($repos.Name | & fzf --multi --prompt='Select repos (TAB to mark, ENTER to run) > ')
            $repos = @($repos | Where-Object { $chosen -contains $_.Name })
        } else {
            Write-Host "`nAvailable repositories:" -ForegroundColor Yellow
            for ($i = 0; $i -lt $repos.Count; $i++) {
                Write-Host "  [$($i + 1)] $($repos[$i].Name)"
            }
            $inputIdx = Read-Host "`nEnter repo numbers separated by commas (e.g. 1,3)"
            $indices = $inputIdx -split ',' | ForEach-Object { $_.Trim() -as [int] } | Where-Object { $_ -ge 1 -and $_ -le $repos.Count }
            $repos = @($indices | ForEach-Object { $repos[$_ - 1] })
        }
        if ($repos.Count -eq 0) {
            Write-Host 'No repositories selected.' -ForegroundColor Yellow
            return 1
        }
    }

    if ($normalizedAction -in @('list', 'ls')) {
        return Invoke-GitAllList -Repositories $repos
    }

    switch ($normalizedAction) {
        'pull' { return Invoke-GitAllPull -Repositories $repos }
        'fetch' { return Invoke-GitAllFetch -Repositories $repos }
        'checkout' { return Invoke-GitAllCheckout -Branch $branch -Repositories $repos }
        'create' { return Invoke-GitAllCreate -Branch $branch -Repositories $repos }
    }
}

Register-ArgumentCompleter -CommandName gitall -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)

    $null = $commandName, $parameterName, $fakeBoundParameters
    $elements = @($commandAst.CommandElements)
    $words = @($elements | ForEach-Object { $_.Extent.Text.Trim("'`"") })

    if ($elements.Count -le 2) {
        @('list', 'ls', 'pull', 'fetch', 'checkout', 'create', 'help') |
            Where-Object { $_ -like "$wordToComplete*" } |
            ForEach-Object { [Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_) }
        return
    }

    $action = $words[1].ToLowerInvariant()
    $repos = @(Get-ChildItem -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName '.git') })

    if ($action -eq 'checkout' -and $elements.Count -eq 3) {
        $branches = foreach ($repo in $repos) {
            git -C $repo.FullName branch --format='%(refname:short)' 2>$null
        }
        $branches | Sort-Object -Unique | Where-Object { $_ -like "$wordToComplete*" } |
            ForEach-Object { [Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_) }
        return
    }

    @('-s', '-Select', '-h', '--help') + @($repos.Name) |
        Where-Object { $_ -like "$wordToComplete*" } |
        ForEach-Object { [Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_) }
}

Export-ModuleMember -Function gitall
