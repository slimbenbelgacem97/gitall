# gitall

`gitall` runs Git operations across immediate child repositories from the current project folder. It provides matching PowerShell and Bash interfaces, with no third-party runtime dependencies.

## Features

- List repositories, branches, and working-tree status
- Pull or fetch every repository (or selected repositories)
- Checkout an existing branch or create a branch
- Select repositories interactively with `fzf` or a numbered prompt
- Target repositories directly by folder name
- Bash and PowerShell tab completion
- Identical command names and flags across platforms

## Output preview

```text
Repositories in project (2 shown):
Repository               Branch                   Status
Api                      main                     Clean
Workflow                 feature/auth             Modified (3)

=== Api ===
git -C Api pull output...
```

## Install

### Windows PowerShell

```powershell
.\install.ps1
Import-Module gitall
```

PowerShell 5.1 and 7+ are supported.

### Linux and macOS

```bash
./install.sh
export PATH="$HOME/.local/bin:$PATH"
source "$HOME/.local/share/bash-completion/completions/gitall"
```

Add the `source` line to `~/.bashrc` or `~/.zshrc` for persistent Bash completion.

## Commands

All commands scan Git repositories immediately below the current directory.

### `gitall list` / `gitall ls`

```text
gitall list
gitall ls -s

gitall list Api Web
```

`-s`/`-Select`/`--select` opens the repository picker.

### `gitall pull`

```text
gitall pull
gitall pull Api Web
gitall pull -s
```

Pulls the current branch in each selected repository.

### `gitall fetch`

```text
gitall fetch
gitall fetch Api Web
gitall fetch --select
```

Runs `git fetch --all --prune` in each repository.

### `gitall checkout <branch>`

```text
gitall checkout main
gitall checkout develop Workflow Api
gitall checkout develop -s
```

### `gitall create <branch>`

```text
gitall create feature/auth
gitall create hotfix/api Api Web
gitall create feature/auth --select
```

### Help

```text
gitall --help
gitall checkout --help
gitall pull -h
```

## Interactive selection

When `-s`, `-Select`, or `--select` is present, `gitall` uses `fzf --multi` if `fzf` is installed. Otherwise it prints a numbered list and accepts comma-separated values such as `1,3`.

## Tab completion

PowerShell completion is registered automatically when the module is loaded. It suggests subcommands, checkout branches, repository names, and flags.

For Bash, source `bash/gitall-completion.bash`, or run `install.sh` and source the installed completion file.

## Project structure

Command-specific implementations are kept in separate files:

- `bash/commands/` contains `help`, `list`, `pull`, `fetch`, `checkout`, and `create` implementations.
- `powershell/commands/` contains the matching PowerShell command implementations.
