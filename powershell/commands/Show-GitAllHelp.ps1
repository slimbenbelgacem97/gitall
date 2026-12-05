function Show-GitAllHelp {
    param([string]$Topic)

    switch ($Topic.ToLower()) {
        { $_ -in @('list', 'ls') } {
            Write-Host "`ngitall list (or ls) - List Git repositories in the current project folder" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall list [-s | -Select] [repo ...]"
            Write-Host "  gitall ls [-s | -Select] [repo ...]"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall list"
            Write-Host "  gitall ls -s"
            Write-Host "  gitall list Api Web`n"
        }
        'pull' {
            Write-Host "`ngitall pull - Pull latest changes across repositories" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall pull [-s | -Select] [-p | --parallel | --seq | --sequential] [repo ...]"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall pull"
            Write-Host "  gitall pull Api Web"
            Write-Host "  gitall pull -s"
            Write-Host "  gitall pull --parallel`n"
        }
        'fetch' {
            Write-Host "`ngitall fetch - Fetch remotes and prune deleted branches" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall fetch [-s | -Select] [-p | --parallel | --seq | --sequential] [repo ...]"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall fetch"
            Write-Host "  gitall fetch Api Web"
            Write-Host "  gitall fetch -s`n"
        }
        'checkout' {
            Write-Host "`ngitall checkout - Switch repositories to an existing branch" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall checkout <branch> [-s | -Select] [-p | --parallel | --seq | --sequential] [repo ...]"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall checkout main"
            Write-Host "  gitall checkout develop Workflow Api"
            Write-Host "  gitall checkout develop -s`n"
        }
        'create' {
            Write-Host "`ngitall create - Create and switch to a new branch" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall create <branch> [-s | -Select] [-p | --parallel | --seq | --sequential] [repo ...]"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall create feature/auth"
            Write-Host "  gitall create hotfix/api Api Web"
            Write-Host "  gitall create feature/auth -s`n"
        }
        'config' {
            Write-Host "`ngitall config - View or update global configuration in ~/.gitallconfig" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall config"
            Write-Host "  gitall config parallel true|false`n"
        }
        default {
            Write-Host "`ngitall - Run Git commands across repositories in the current project folder" -ForegroundColor Yellow
            Write-Host "`nUsage:" -ForegroundColor Cyan
            Write-Host "  gitall <command> [arguments] [repo ...] [-s | -Select] [-p | --parallel | --seq | --sequential] [-h | --help]"
            Write-Host "`nCommands:" -ForegroundColor Cyan
            Write-Host "  list, ls                  List repos with branch and status"
            Write-Host "  pull                      Pull latest changes"
            Write-Host "  fetch                     Fetch remotes and prune deleted branches"
            Write-Host "  checkout <branch>         Switch to an existing branch"
            Write-Host "  create <branch>           Create and switch to a branch"
            Write-Host "  config                    View or update global configuration"
            Write-Host "  help [command]             Show help"
            Write-Host "`nExamples:" -ForegroundColor Cyan
            Write-Host "  gitall list -s"
            Write-Host "  gitall pull Api Web"
            Write-Host "  gitall checkout main -s"
            Write-Host "  gitall create feature/auth Api"
            Write-Host "  gitall pull --parallel"
            Write-Host "  gitall pull --sequential"
            Write-Host "  gitall config parallel true"
            Write-Host "  gitall checkout --help`n"
        }
    }
}
