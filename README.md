# gitall

[![CI](https://github.com/slimbenbelgacem97/gitall/actions/workflows/ci.yml/badge.svg)](https://github.com/slimbenbelgacem97/gitall/actions/workflows/ci.yml)

`gitall` runs Git operations across immediate child repositories from the folder where you run it. It provides matching PowerShell and Bash interfaces, with no third-party runtime dependencies.

For example, if your workspace looks like this, run `gitall` from `my-project`:

```text
my-project/
  Api/       <- Git repository
  Web/       <- Git repository
```

From inside `my-project`, run `gitall list`. It finds folders containing a `.git` directory or file. It does not clone repositories, search recursively, or include the current folder itself.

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

You need Git installed because `gitall` runs Git commands for you. `fzf` is optional; without it, interactive selection uses a numbered prompt.

### 1. Install Git and get gitall

If Git is not installed, download it from [git-scm.com](https://git-scm.com/downloads) and follow the installer. Open PowerShell on Windows or Terminal on macOS/Linux, then check that Git is available:

```text
git --version
```

You should see a version number. If the command is not recognized, install Git and reopen the terminal.

To keep the source folder in your home directory, run:

```text
cd $HOME
git clone https://github.com/slimbenbelgacem97/gitall.git
cd gitall
```

If you already downloaded or cloned `gitall`, skip the clone command and use `cd` to move into its folder. Run the install commands below from inside that folder.

### Windows PowerShell

```powershell
.\install.ps1
Import-Module gitall
gitall --help
```

The installer adds `Import-Module gitall` to your PowerShell profile, so it loads automatically in future sessions. The `Import-Module` command loads it immediately in the current session; `gitall --help` confirms it is ready. PowerShell 5.1 and 7+ are supported.

If PowerShell says that running scripts is disabled, allow scripts for this terminal window only, then retry the installer:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\install.ps1
```

### Linux and macOS

```bash
bash install.sh
export PATH="$HOME/.local/bin:$PATH"
source "$HOME/.local/share/bash-completion/completions/gitall"
gitall --help
```

The `export` and `source` commands make `gitall` and its completion available in the current terminal. To make this permanent, add those two lines to your shell startup file: `~/.bashrc` for Bash on Linux, `~/.bash_profile` for Bash on macOS, or `~/.zshrc` for Zsh. Open a new terminal afterward.

### 2. Run gitall on your repositories

The install location does not determine which repositories `gitall` manages; it scans the folder you run it from. In a new terminal, go to the folder that contains the repositories you want to manage. For example:

```powershell
Set-Location "C:\work\my-project"
gitall list
```

Replace the example path with your own folder. `gitall list` should show the Git repositories directly inside it. If it says no repositories were found, check that you are in the parent folder of your repositories.

## First use

After `gitall list` shows the repositories you expect, you can update remote-tracking information without changing your checked-out files:

```text
gitall fetch
```

To pull the current branch in every discovered repository, run:

```text
gitall pull
```

You can limit an operation to named repositories or choose them interactively:

```text
gitall pull Api
gitall pull -s
```

`pull` can change files in each repository, so check the list first and make sure you are ready to update them. For all available commands and options, run `gitall --help`.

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

Switches each selected repository to an existing branch. Replace `<branch>` with the branch name; the branch must be available in each repository.

```text
gitall checkout main
gitall checkout develop Workflow Api
gitall checkout develop -s
```

### `gitall create <branch>`

Creates a new branch and switches to it in each selected repository. The branch name must not already exist in those repositories.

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
