# 🚀 gitall

<p align="center">
  <strong>Run Git operations across multiple repositories with a single command.</strong>
  <br />
  Manage all your child repositories from one place — simple, fast, and consistent.
  <br /><br />
  <a href="https://github.com/slimbenbelgacem97/gitall/actions/workflows/ci.yml">
    <img src="https://github.com/slimbenbelgacem97/gitall/actions/workflows/ci.yml/badge.svg" alt="CI" />
  </a>
  <img src="https://img.shields.io/badge/PowerShell-Supported-blue?logo=powershell" alt="PowerShell" />
  <img src="https://img.shields.io/badge/Bash-Supported-4EAA25?logo=gnubash" alt="Bash" />
  <img src="https://img.shields.io/badge/Dependencies-None-brightgreen" alt="No third-party runtime dependencies" />
</p>

---

## ✨ Overview

**`gitall`** runs Git operations across immediate child repositories from the folder where you run it.

It provides matching **PowerShell** and **Bash** interfaces, with no third-party runtime dependencies.

Imagine having a workspace containing multiple Git repositories:

```text
my-project/
├── Api/       ← Git repository
└── Web/       ← Git repository
```

Simply navigate to `my-project` and run:

```bash
gitall list
```

That's it! 🎉

`gitall` automatically finds folders containing a `.git` directory or file.

> **Note:** `gitall` does not clone repositories, search recursively, or include the current folder itself.

## 🌟 Features

| Feature | Description |
|---|---|
| 📋 Repository listing | List repositories, branches, and working-tree status |
| 🔄 Pull & Fetch | Update every repository or selected repositories |
| 🌿 Branch management | Checkout existing branches or create new ones |
| ⚡ Parallel execution | Run repository operations concurrently or sequentially |
| 📊 Live progress reporting | Show per-repository progress bars, status, duration, and exit code |
| ⚙️ Global configuration | Set parallel execution as the default in `~/.gitallconfig` |
| 🎯 Interactive selection | Select repositories using `fzf` or a numbered prompt |
| 📁 Direct targeting | Target repositories directly by folder name |
| ⌨️ Tab completion | Bash and PowerShell tab completion |
| 🔗 Cross-platform | Identical command names and flags across platforms |

## 🖥️ Output Preview

Get an overview of your repositories at a glance:

```text
Repositories in project (2 shown):
Repository               Branch                   Status
Api                      main                     Clean
Workflow                 feature/auth             Modified (3)

=== Api ===
git -C Api pull output...
```

---

# 📦 Installation

## Requirements

- **Git** — Required to execute Git operations.
- **fzf** — Optional. Without it, interactive selection uses a numbered prompt.

### 1. Install Git and Get gitall

If Git is not installed, download it from [git-scm.com](https://git-scm.com/downloads) and follow the installer.

Open PowerShell on Windows or Terminal on macOS/Linux, then verify Git:

```bash
git --version
```

You should see a version number. If the command is not recognized, install Git and reopen the terminal.

Clone the repository into your home directory:

```bash
cd $HOME
git clone https://github.com/slimbenbelgacem97/gitall.git
cd gitall
```

If you already downloaded or cloned `gitall`, skip the clone command and navigate to its folder.

Run the installation commands below from inside that folder.

### 🪟 Windows — PowerShell

```powershell
.\install.ps1
Import-Module gitall
gitall --help
```

The installer adds `Import-Module gitall` to your PowerShell profile, so it loads automatically in future sessions.

- `Import-Module` loads it immediately in the current session.
- `gitall --help` confirms it is ready.

**Supported versions:** PowerShell 5.1 and 7+.

<details>
<summary>⚙️ Troubleshooting: Running scripts is disabled</summary>

If PowerShell says that running scripts is disabled, allow scripts for this terminal window only, then retry the installer:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\install.ps1
```

</details>

### 🐧 Linux & 🍎 macOS

```bash
bash install.sh
export PATH="$HOME/.local/bin:$PATH"
source "$HOME/.local/share/bash-completion/completions/gitall"
gitall --help
```

The `export` and `source` commands make `gitall` and its completion available in the current terminal.

To make this permanent, add those two lines to your shell startup file:

| Shell | Startup file |
|---|---|
| Bash on Linux | `~/.bashrc` |
| Bash on macOS | `~/.bash_profile` |
| Zsh | `~/.zshrc` |

Open a new terminal afterward.

### 2. Run gitall on Your Repositories

The installation location does not determine which repositories `gitall` manages.

It scans the folder you run it from.

Navigate to the folder containing the repositories you want to manage:

```powershell
Set-Location "C:\work\my-project"
gitall list
```

Replace the example path with your own folder.

`gitall list` should show the Git repositories directly inside it.

> **Troubleshooting:** If no repositories are found, check that you are in the parent folder of your repositories.

---

# 🚀 First Use

Once `gitall list` shows the repositories you expect, you're ready to go!

### 🔍 Fetch — Update Remote Information

Update remote-tracking information without changing your checked-out files:

```bash
gitall fetch
```

### 🔄 Pull — Update Your Repositories

Pull the current branch in every discovered repository:

```bash
gitall pull
```

### 🎯 Target Specific Repositories

You can limit an operation to named repositories or choose them interactively:

```bash
gitall pull Api
gitall pull -s
gitall pull --parallel
```

> ⚠️ **Important:** `pull` can change files in each repository. Check the list first and make sure you are ready to update them.

## ⚡ Execution Modes

`pull`, `fetch`, `checkout`, and `create` run sequentially by default. Force parallel or sequential execution for an individual command:

```bash
gitall pull --parallel
gitall fetch -p
gitall checkout main --sequential
gitall create feature/auth --seq Api Web
```

In an interactive terminal, both modes reserve one live progress row per repository. `fetch` and `pull` rows track Git's progress; `checkout` and `create` show an animated activity indicator. Full Git output and errors are printed below the progress rows when operations finish. When output is redirected (such as in CI), `gitall` uses standard non-animated status lines instead. Parallel output is buffered by repository so it cannot interleave. The command returns a failure status if any repository operation fails.

Set parallel execution as the global default, or restore sequential execution:

```bash
gitall config parallel true
gitall config
# parallel=true

gitall config parallel false
```

The global setting is stored in `~/.gitallconfig` and shared by Bash and PowerShell. `--parallel` / `-p` and `--sequential` / `--seq` override it for one command. `gitall list` keeps its table output and does not use the execution mode.

For all available commands and options:

```bash
gitall --help
```

---

# 📚 Commands Reference

All commands scan Git repositories immediately below the current directory.

## 📋 List Repositories

`gitall list` / `gitall ls`

Display repositories and their status.

```bash
gitall list
gitall ls -s

gitall list Api Web
```

**Options:**

- `-s` / `-Select` / `--select` — Opens the repository picker.

## 🔄 Pull Repositories

`gitall pull`

Pulls the current branch in each selected repository.

```bash
gitall pull
gitall pull Api Web
gitall pull -s
```

## 📡 Fetch Repositories

`gitall fetch`

Runs `git fetch --all --prune` in each repository.

```bash
gitall fetch
gitall fetch Api Web
gitall fetch --select
```

## 🌿 Checkout a Branch

`gitall checkout <branch>`

Switches each selected repository to an existing branch.

Replace `<branch>` with the branch name. The branch must be available in each repository.

```bash
gitall checkout main
gitall checkout develop Workflow Api
gitall checkout develop -s
```

## 🌱 Create a Branch

`gitall create <branch>`

Creates a new branch and switches to it in each selected repository.

The branch name must not already exist in those repositories.

```bash
gitall create feature/auth
gitall create hotfix/api Api Web
gitall create feature/auth --select
```

## ❓ Help

Get help for all commands or individual operations:

```bash
gitall --help
gitall checkout --help
gitall pull -h
gitall config
```

---

# 🎯 Interactive Selection

When `-s`, `-Select`, or `--select` is present, `gitall` provides interactive repository selection.

It automatically uses:

- **fzf:** Uses `fzf --multi` if `fzf` is installed.
- **Numbered prompt:** Otherwise, it prints a numbered list and accepts comma-separated values such as `1,3`.

---

# ⌨️ Tab Completion

Enjoy command suggestions directly in your terminal.

### PowerShell

Completion is registered automatically when the module is loaded.

It suggests:

- Subcommands
- Checkout branches
- Repository names
- Flags

### Bash

Source `bash/gitall-completion.bash`, or run `install.sh` and source the installed completion file. Completion includes execution mode flags and the `config` command's `parallel`, `true`, and `false` values.

---

# 📂 Project Structure

Command-specific implementations are kept in separate files:

```text
gitall/
├── bash/
│   └── commands/
│       ├── help
│       ├── list
│       ├── pull
│       ├── fetch
│       ├── checkout
│       └── create
│
└── powershell/
    └── commands/
        ├── Matching PowerShell command implementations
        └── ...
```

- `bash/commands/` contains `help`, `list`, `pull`, `fetch`, `checkout`, and `create` implementations.
- `powershell/commands/` contains the matching PowerShell command implementations.

---

<p align="center">
  <strong>⚡ Less repetition. More productivity. One command for all your repositories.</strong>
  <br /><br />
  Made for developers who work with multiple Git repositories.
  <br />
  <a href="https://github.com/slimbenbelgacem97/gitall">⭐ Explore gitall on GitHub</a>
</p>